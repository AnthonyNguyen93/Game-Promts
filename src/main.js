import { VIRTUAL_HEIGHT, VIRTUAL_WIDTH } from './config/gameData.js';
import { sfx } from './core/audio.js';
import {
  computePlayerStats,
  createInitialProgress,
  deserializeSave,
  SAVE_STORAGE_KEY,
  serializeProgress,
} from './core/state.js';
import { createDiver, fireHarpoon, updateDiver } from './entities/diver.js';
import { updateEnemies } from './entities/enemies.js';
import { createEffectsState, spawnFloatingText, updateEffects } from './entities/pickups.js';
import { renderMinimap } from './rendering/minimap.js';
import { createCamera, renderGame, updateCamera } from './rendering/renderer.js';
import { HudController } from './ui/hud.js';
import { generateWorld } from './world/worldGen.js';
import { applyWorldSnapshot, exportWorldSnapshot, markExploredAround } from './world/worldQuery.js';

const canvas = document.getElementById('game-canvas');
const ctx = canvas.getContext('2d');
const minimapCanvas = document.getElementById('minimap-canvas');
const minimapCtx = minimapCanvas.getContext('2d');

function initGameState(forceNew = false) {
  const saved = forceNew ? null : deserializeSave(localStorage.getItem(SAVE_STORAGE_KEY));
  const progress = saved ? saved.progress : createInitialProgress(20261125);
  const world = generateWorld(progress.seed);
  if (saved && saved.worldSnapshot) {
    applyWorldSnapshot(world, saved.worldSnapshot);
  }
  const stats = computePlayerStats(progress);
  const diver = createDiver(world.spawnX, world.spawnY, stats);
  const effects = createEffectsState();
  const camera = createCamera();
  camera.x = Math.max(0, diver.x - VIRTUAL_WIDTH / 2);
  camera.y = Math.max(0, diver.y - VIRTUAL_HEIGHT / 2);

  markExploredAround(world, diver.x, diver.y, 160);

  return {
    progress,
    world,
    diver,
    effects,
    camera,
    time: 0,
    aimScreen: { x: VIRTUAL_WIDTH / 2 + 40, y: VIRTUAL_HEIGHT / 2 },
  };
}

let state = initGameState(false);

const keys = new Set();
const input = {
  left: false,
  right: false,
  up: false,
  down: false,
  dash: false,
  interact: false,
  attack: false,
  sonar: false,
};

function saveNow() {
  try {
    const payload = serializeProgress(state.progress, exportWorldSnapshot(state.world));
    localStorage.setItem(SAVE_STORAGE_KEY, payload);
  } catch {
    // Ignore storage quota errors cleanly
  }
}

const hud = new HudController({
  getState: () => state,
  onStartGame: () => {
    sfx.ensureCtx();
    hud.pushToast('Jump off the right pier into the Coral Reef to gather materials!');
  },
  onTriggerSonar: () => {
    input.sonar = true;
  },
  onToggleMute: () => sfx.toggleMute(),
  onBuilt: (msg) => {
    sfx.build();
    hud.pushToast(msg);
    saveNow();
  },
  onResetGame: () => {
    localStorage.removeItem(SAVE_STORAGE_KEY);
    state = initGameState(true);
    hud.pushToast('Started a new ocean expedition!');
  },
});

function screenToVirtual(clientX, clientY) {
  const rect = canvas.getBoundingClientRect();
  const scale = Math.min(rect.width / VIRTUAL_WIDTH, rect.height / VIRTUAL_HEIGHT);
  const drawW = VIRTUAL_WIDTH * scale;
  const drawH = VIRTUAL_HEIGHT * scale;
  const offsetX = rect.left + (rect.width - drawW) / 2;
  const offsetY = rect.top + (rect.height - drawH) / 2;
  return {
    x: ((clientX - offsetX) / drawW) * VIRTUAL_WIDTH,
    y: ((clientY - offsetY) / drawH) * VIRTUAL_HEIGHT,
  };
}

canvas.addEventListener('mousemove', (e) => {
  state.aimScreen = screenToVirtual(e.clientX, e.clientY);
});

canvas.addEventListener('mousedown', (e) => {
  if (hud.isStartVisible() || hud.isModalOpen()) return;
  sfx.ensureCtx();
  state.aimScreen = screenToVirtual(e.clientX, e.clientY);
  if (e.button === 0) {
    input.attack = true;
    const stats = computePlayerStats(state.progress);
    const worldAimX = state.aimScreen.x + state.camera.x;
    const worldAimY = state.aimScreen.y + state.camera.y;
    fireHarpoon(state.diver, worldAimX, worldAimY, stats, sfx);
  } else if (e.button === 2) {
    input.sonar = true;
  }
});

window.addEventListener('mouseup', (e) => {
  if (e.button === 0) input.attack = false;
});

canvas.addEventListener('contextmenu', (e) => e.preventDefault());

window.addEventListener('keydown', (e) => {
  const code = e.code;
  keys.add(code);

  if (hud.isStartVisible()) {
    if (code === 'Enter' || code === 'Space') {
      hud.dismissStartOverlay();
      sfx.ensureCtx();
      hud.pushToast('Jump off the right pier into the Coral Reef to gather materials!');
    }
    return;
  }

  if (code === 'Escape' && hud.isModalOpen()) {
    hud.closeModal();
    return;
  }

  if (code === 'KeyB') {
    if (state.diver.nearbyPlot) {
      hud.openModal('buildings', state.diver.nearbyPlot.id);
    } else {
      hud.toggleModal();
    }
    return;
  }

  if (code === 'KeyM') {
    const muted = sfx.toggleMute();
    document.getElementById('btn-mute').textContent = muted ? 'SFX: OFF' : 'SFX: ON';
    return;
  }

  if (code === 'KeyQ') {
    input.sonar = true;
  }

  if (code === 'KeyE' && !state.diver.inWater && !hud.isModalOpen()) {
    if (state.diver.nearbyPlot) {
      hud.openModal('buildings', state.diver.nearbyPlot.id);
    } else {
      hud.openModal('buildings');
    }
  }

  if (code === 'KeyJ') {
    const stats = computePlayerStats(state.progress);
    fireHarpoon(
      state.diver,
      state.diver.x + state.diver.facing * 60,
      state.diver.y,
      stats,
      sfx
    );
  }
});

window.addEventListener('keyup', (e) => {
  keys.delete(e.code);
});

function syncInput() {
  input.left = keys.has('KeyA') || keys.has('ArrowLeft');
  input.right = keys.has('KeyD') || keys.has('ArrowRight');
  input.up = keys.has('KeyW') || keys.has('ArrowUp');
  input.down = keys.has('KeyS') || keys.has('ArrowDown');
  input.dash = keys.has('ShiftLeft') || keys.has('ShiftRight') || keys.has('Space');
  input.interact = keys.has('KeyE');
}

let lastTime = performance.now();
let saveTimer = 0;

function tick(now) {
  const dt = Math.min(0.05, (now - lastTime) / 1000);
  lastTime = now;

  if (!hud.isStartVisible() && !hud.isModalOpen()) {
    state.time += dt;
    syncInput();

    updateDiver({
      diver: state.diver,
      world: state.world,
      progress: state.progress,
      input,
      effects: state.effects,
      dt,
      sfx,
      onSurfaceBank: (banked) => {
        if (banked.movedItems > 0) {
          sfx.pickup();
          spawnFloatingText(
            state.effects,
            state.diver.x,
            state.diver.y - 16,
            `Stored +${banked.movedItems} items!`,
            '#72efdd',
            1.3
          );
          hud.pushToast(`Banked ${banked.movedItems} materials into Base Storage! Press [B] to build.`);
        }
        for (const rId of banked.newRelics) {
          hud.pushToast(`Relic secured in Vault: ${rId.replace('_', ' ')}!`);
        }
        saveNow();
      },
      onRescue: (penalty) => {
        hud.pushToast(
          `Emergency Rescue to Surface! Kept ${penalty.keptItems} items (lost ${penalty.lostCount}).`
        );
        saveNow();
      },
      onLog: (msg) => hud.pushToast(msg),
    });

    updateEnemies({
      world: state.world,
      diver: state.diver,
      progress: state.progress,
      effects: state.effects,
      dt,
      sfx,
      onLog: (msg) => hud.pushToast(msg),
    });

    updateEffects(state.effects, state.diver, state.progress, dt, sfx, (msg) => hud.pushToast(msg));
    markExploredAround(state.world, state.diver.x, state.diver.y, 130);
    updateCamera(state.camera, state.diver, dt);

    input.sonar = false;
    saveTimer += dt;
    if (saveTimer >= 6) {
      saveTimer = 0;
      saveNow();
    }
  } else {
    state.time += dt * 0.4;
  }

  hud.updateToasts(dt);
  hud.updateHud(state);
  renderGame(ctx, state);
  renderMinimap(minimapCtx, state);

  requestAnimationFrame(tick);
}

hud.pushToast('Welcome to Abyss Haven! Dive off the pier to gather wood, coral & treasure.');
requestAnimationFrame(tick);
