import {
  BASE_SLOTS,
  ENEMY_TYPES,
  RESOURCES,
  SURFACE_ROW,
  SURFACE_Y,
  TILE,
  TILE_SIZE,
  VIRTUAL_HEIGHT,
  VIRTUAL_WIDTH,
  WORLD_COLS,
  WORLD_HEIGHT,
  WORLD_ROWS,
  WORLD_WIDTH,
} from '../config/gameData.js';
import { clamp, dist, lerpColor } from '../core/math.js';
import { computePlayerStats, getDepthMeters } from '../core/state.js';
import { getTileAt } from '../world/worldQuery.js';
import { drawSprite } from './sprites.js';

export function createCamera() {
  return { x: 0, y: 0 };
}

export function updateCamera(camera, diver, dt) {
  const targetX = clamp(diver.x - VIRTUAL_WIDTH / 2, 0, WORLD_WIDTH - VIRTUAL_WIDTH);
  const targetY = clamp(diver.y - VIRTUAL_HEIGHT / 2, 0, WORLD_HEIGHT - VIRTUAL_HEIGHT);
  const smooth = 1 - Math.pow(0.001, dt);
  camera.x += (targetX - camera.x) * smooth;
  camera.y += (targetY - camera.y) * smooth;
}

function drawSkyAndWaterBackground(ctx, camX, camY, time) {
  const surfaceScreenY = Math.round(SURFACE_Y - camY);

  // Tropical sky above waterline
  if (surfaceScreenY > 0) {
    const skyH = Math.min(VIRTUAL_HEIGHT, surfaceScreenY);
    const skyGrad = ctx.createLinearGradient(0, -camY, 0, surfaceScreenY);
    skyGrad.addColorStop(0, '#49b6ff');
    skyGrad.addColorStop(0.65, '#8ee3ff');
    skyGrad.addColorStop(1, '#d7f9ff');
    ctx.fillStyle = skyGrad;
    ctx.fillRect(0, 0, VIRTUAL_WIDTH, skyH);

    // Pixel Sun
    const sunX = Math.round(390 - camX * 0.05);
    const sunY = Math.round(48 - camY * 0.15);
    ctx.fillStyle = '#fff5b8';
    ctx.fillRect(sunX - 10, sunY - 10, 20, 20);
    ctx.fillStyle = '#ffd166';
    ctx.fillRect(sunX - 8, sunY - 8, 16, 16);

    // Drifting pixel clouds
    ctx.fillStyle = 'rgba(255, 255, 255, 0.85)';
    for (let i = 0; i < 6; i++) {
      const cx = Math.round((((i * 110 + time * (4 + (i % 3))) % (VIRTUAL_WIDTH + 80)) - 40));
      const cy = Math.round(30 + (i % 3) * 26 - camY * 0.2);
      if (cy < surfaceScreenY - 12) {
        ctx.fillRect(cx, cy, 28, 7);
        ctx.fillRect(cx + 6, cy - 4, 16, 5);
      }
    }
  }

  // Deep ocean vertical gradient below waterline
  const waterTop = Math.max(0, surfaceScreenY);
  if (waterTop < VIRTUAL_HEIGHT) {
    const topDepth = getDepthMeters(camY + waterTop);
    const botDepth = getDepthMeters(camY + VIRTUAL_HEIGHT);

    const depthColor = (d) => {
      if (d < 65) return lerpColor('#1b9cd1', '#0e699c', d / 65);
      if (d < 140) return lerpColor('#0e699c', '#0a4469', (d - 65) / 75);
      if (d < 215) return lerpColor('#0a4469', '#092347', (d - 140) / 75);
      return lerpColor('#092347', '#110e2b', clamp((d - 215) / 70, 0, 1));
    };

    const waterGrad = ctx.createLinearGradient(0, waterTop, 0, VIRTUAL_HEIGHT);
    waterGrad.addColorStop(0, depthColor(topDepth));
    waterGrad.addColorStop(1, depthColor(botDepth));
    ctx.fillStyle = waterGrad;
    ctx.fillRect(0, waterTop, VIRTUAL_WIDTH, VIRTUAL_HEIGHT - waterTop);

    // Sunlit God Rays in upper reef
    if (topDepth < 75) {
      const alpha = clamp(0.11 * (1 - topDepth / 75), 0, 0.11);
      ctx.fillStyle = `rgba(180, 250, 255, ${alpha.toFixed(3)})`;
      for (let i = 0; i < 5; i++) {
        const rayX = Math.round(((i * 120 - camX * 0.3 + Math.sin(time * 0.7 + i) * 14) % (VIRTUAL_WIDTH + 90)) - 30);
        ctx.beginPath();
        ctx.moveTo(rayX, waterTop);
        ctx.lineTo(rayX + 26, waterTop);
        ctx.lineTo(rayX + 58, VIRTUAL_HEIGHT);
        ctx.lineTo(rayX + 20, VIRTUAL_HEIGHT);
        ctx.closePath();
        ctx.fill();
      }
    }
  }
}

function drawTile(ctx, tile, sx, sy, col, row) {
  switch (tile) {
    case TILE.SAND: {
      ctx.fillStyle = '#e9c46a';
      ctx.fillRect(sx, sy, TILE_SIZE, TILE_SIZE);
      ctx.fillStyle = '#f4dc95';
      ctx.fillRect(sx, sy, TILE_SIZE, 3);
      ctx.fillStyle = '#d4a64a';
      ctx.fillRect(sx + ((col * 5) % 10), sy + 7, 3, 2);
      ctx.fillRect(sx + ((row * 7) % 11), sy + 12, 2, 2);
      break;
    }
    case TILE.CORAL_ROCK: {
      ctx.fillStyle = '#3d637d';
      ctx.fillRect(sx, sy, TILE_SIZE, TILE_SIZE);
      ctx.fillStyle = '#5382a1';
      ctx.fillRect(sx, sy, TILE_SIZE, 2);
      ctx.fillStyle = '#2a485e';
      ctx.fillRect(sx + 2, sy + 5, 5, 4);
      ctx.fillRect(sx + 9, sy + 10, 4, 4);
      if ((col + row) % 5 === 0) {
        ctx.fillStyle = '#ff6f7d';
        ctx.fillRect(sx + 4, sy - 2, 4, 2);
      }
      break;
    }
    case TILE.DARK_STONE: {
      ctx.fillStyle = '#253952';
      ctx.fillRect(sx, sy, TILE_SIZE, TILE_SIZE);
      ctx.fillStyle = '#365173';
      ctx.fillRect(sx, sy, TILE_SIZE, 2);
      ctx.fillStyle = '#182638';
      ctx.fillRect(sx + 3, sy + 4, 6, 4);
      ctx.fillRect(sx + 10, sy + 9, 4, 5);
      break;
    }
    case TILE.ABYSS_STONE: {
      ctx.fillStyle = '#20193d';
      ctx.fillRect(sx, sy, TILE_SIZE, TILE_SIZE);
      ctx.fillStyle = '#352963';
      ctx.fillRect(sx, sy, TILE_SIZE, 2);
      ctx.fillStyle = '#130e26';
      ctx.fillRect(sx + 2, sy + 5, 5, 5);
      ctx.fillRect(sx + 9, sy + 10, 5, 4);
      break;
    }
    case TILE.WOOD_PIER: {
      ctx.fillStyle = '#8a5529';
      ctx.fillRect(sx, sy, TILE_SIZE, 6);
      ctx.fillStyle = '#b8763e';
      ctx.fillRect(sx, sy, TILE_SIZE, 2);
      ctx.fillStyle = '#5c3415';
      ctx.fillRect(sx + 6, sy + 6, 4, TILE_SIZE - 6);
      break;
    }
    case TILE.SHIPWRECK: {
      ctx.fillStyle = '#633c22';
      ctx.fillRect(sx, sy, TILE_SIZE, TILE_SIZE);
      ctx.fillStyle = '#855331';
      ctx.fillRect(sx, sy + 1, TILE_SIZE, 3);
      ctx.fillRect(sx, sy + 9, TILE_SIZE, 3);
      ctx.fillStyle = '#3b2111';
      ctx.fillRect(sx + 4, sy + 4, 2, 2);
      ctx.fillRect(sx + 11, sy + 12, 2, 2);
      break;
    }
    case TILE.VENT_ROCK: {
      ctx.fillStyle = '#291e42';
      ctx.fillRect(sx, sy, TILE_SIZE, TILE_SIZE);
      ctx.fillStyle = '#ff6b35';
      ctx.fillRect(sx + 5, sy, 6, 3);
      ctx.fillStyle = '#ffd166';
      ctx.fillRect(sx + 7, sy + 1, 2, 2);
      break;
    }
    default:
      break;
  }
}

function drawSurfaceIslandDecorAndBase(ctx, camX, camY, progress, diver, time) {
  const groundY = Math.round((SURFACE_ROW - 1) * TILE_SIZE - camY);

  // Palm tree on left beach
  const palmX = Math.round(1715 - camX);
  if (palmX > -40 && palmX < VIRTUAL_WIDTH + 40 && groundY > -60 && groundY < VIRTUAL_HEIGHT + 60) {
    ctx.fillStyle = '#7f4f24';
    ctx.fillRect(palmX - 2, groundY - 26, 4, 26);
    ctx.fillStyle = '#a47148';
    ctx.fillRect(palmX - 1, groundY - 26, 2, 26);
    const sway = Math.round(Math.sin(time * 2) * 1.5);
    ctx.fillStyle = '#2d9d50';
    ctx.fillRect(palmX - 14 + sway, groundY - 30, 14, 4);
    ctx.fillRect(palmX + sway, groundY - 30, 14, 4);
    ctx.fillRect(palmX - 9 + sway, groundY - 34, 18, 4);
    ctx.fillStyle = '#52b788';
    ctx.fillRect(palmX - 6 + sway, groundY - 33, 12, 2);
  }

  // Draw all 6 Surface Base Plots / Built Modules
  for (const slot of BASE_SLOTS) {
    const sx = Math.round(slot.plotX - camX);
    const sy = groundY;
    if (sx < -60 || sx > VIRTUAL_WIDTH + 60) continue;

    const lvl = progress.buildings[slot.id] || 0;
    const isNear = diver.nearbyPlot && diver.nearbyPlot.id === slot.id;

    if (lvl === 0) {
      // Unbuilt construction blueprint plot
      ctx.fillStyle = isNear ? 'rgba(111, 255, 233, 0.25)' : 'rgba(12, 22, 40, 0.28)';
      ctx.fillRect(sx - 18, sy - 12, 36, 12);
      ctx.strokeStyle = isNear ? '#6fffe9' : '#e9c46a';
      ctx.lineWidth = 1;
      ctx.strokeRect(sx - 18 + 0.5, sy - 12 + 0.5, 35, 11);
      // Tiny construction sign
      ctx.fillStyle = '#8a5529';
      ctx.fillRect(sx - 1, sy - 16, 2, 16);
      ctx.fillStyle = '#ffd166';
      ctx.fillRect(sx - 7, sy - 22, 14, 7);
      ctx.fillStyle = '#0c1628';
      ctx.fillRect(sx - 5, sy - 20, 10, 1);
      ctx.fillRect(sx - 5, sy - 18, 7, 1);
    } else {
      drawBuiltStructure(ctx, slot.id, lvl, sx, sy, time);
    }

    if (isNear) {
      ctx.fillStyle = '#0c1628';
      ctx.fillRect(sx - 24, sy - 54, 48, 11);
      ctx.fillStyle = '#6fffe9';
      ctx.font = 'bold 7px monospace';
      ctx.textAlign = 'center';
      ctx.fillText(`[E] ${slot.name}`, sx, sy - 46);
    }
  }
}

function drawBuiltStructure(ctx, id, lvl, sx, sy, time) {
  if (id === 'cabin') {
    const h = lvl === 1 ? 22 : lvl === 2 ? 32 : 38;
    const w = lvl === 3 ? 44 : 36;
    // Main cabin body
    ctx.fillStyle = '#0c1628';
    ctx.fillRect(sx - w / 2 - 1, sy - h - 1, w + 2, h + 1);
    ctx.fillStyle = lvl === 3 ? '#f4f1de' : '#b8763e';
    ctx.fillRect(sx - w / 2, sy - h, w, h);
    // Wooden trim
    ctx.fillStyle = '#6e3f1d';
    ctx.fillRect(sx - w / 2, sy - 12, w, 2);
    // Roof
    ctx.fillStyle = lvl === 3 ? '#2a9d8f' : lvl === 2 ? '#e76f51' : '#9e472a';
    ctx.fillRect(sx - w / 2 - 4, sy - h - 6, w + 8, 7);
    ctx.fillRect(sx - w / 2, sy - h - 10, w, 4);
    // Warm lit window(s)
    ctx.fillStyle = '#ffd166';
    ctx.fillRect(sx - 12, sy - 16, 7, 7);
    if (lvl >= 2) ctx.fillRect(sx + 5, sy - 26, 7, 7);
    if (lvl >= 3) ctx.fillRect(sx - 12, sy - 26, 7, 7);
    // Door
    ctx.fillStyle = '#4a2b13';
    ctx.fillRect(sx + 3, sy - 13, 8, 13);
  } else if (id === 'o2_station') {
    ctx.fillStyle = '#0c1628';
    ctx.fillRect(sx - 16, sy - 24, 32, 24);
    ctx.fillStyle = '#457b9d';
    ctx.fillRect(sx - 15, sy - 23, 30, 23);
    // Twin oxygen cylinders
    ctx.fillStyle = '#a8dadc';
    ctx.fillRect(sx - 11, sy - 28 - lvl * 2, 7, 20 + lvl * 2);
    ctx.fillRect(sx + 3, sy - 28 - lvl * 2, 7, 20 + lvl * 2);
    ctx.fillStyle = '#ffd166';
    ctx.fillRect(sx - 4, sy - 16, 8, 6);
    if (Math.sin(time * 6) > 0) {
      ctx.fillStyle = '#72efdd';
      ctx.fillRect(sx - 2, sy - 14, 4, 2);
    }
  } else if (id === 'workshop') {
    ctx.fillStyle = '#0c1628';
    ctx.fillRect(sx - 18, sy - 22, 36, 22);
    ctx.fillStyle = '#6d597a';
    ctx.fillRect(sx - 17, sy - 21, 34, 21);
    ctx.fillStyle = '#b56576';
    ctx.fillRect(sx - 20, sy - 25, 40, 5);
    // Anvil & forge glow
    ctx.fillStyle = '#2b2d42';
    ctx.fillRect(sx - 12, sy - 7, 10, 7);
    ctx.fillStyle = Math.sin(time * 8) > 0 ? '#ff9f1c' : '#ff5400';
    ctx.fillRect(sx + 3, sy - 11, 9, 8);
  } else if (id === 'warehouse') {
    const h = 16 + lvl * 5;
    ctx.fillStyle = '#0c1628';
    ctx.fillRect(sx - 17, sy - h, 34, h);
    ctx.fillStyle = '#9c6644';
    ctx.fillRect(sx - 16, sy - h + 1, 32, h - 1);
    ctx.fillStyle = lvl >= 2 ? '#8d99ae' : '#ddb892';
    ctx.fillRect(sx - 18, sy - h - 3, 36, 4);
    ctx.fillStyle = '#ffd166';
    ctx.fillRect(sx - 4, sy - 10, 8, 10);
  } else if (id === 'beacon') {
    const mastH = 26 + lvl * 9;
    ctx.fillStyle = '#0c1628';
    ctx.fillRect(sx - 8, sy - 10, 16, 10);
    ctx.fillStyle = '#5c677d';
    ctx.fillRect(sx - 7, sy - 9, 14, 9);
    ctx.fillStyle = '#adb5bd';
    ctx.fillRect(sx - 2, sy - mastH, 4, mastH - 9);
    // Blinking radar tip
    const blink = Math.sin(time * 5) > 0;
    ctx.fillStyle = blink ? '#6fffe9' : '#00b4d8';
    ctx.fillRect(sx - 4, sy - mastH - 4, 8, 5);
  } else if (id === 'kelp_farm') {
    ctx.fillStyle = '#5c3415';
    ctx.fillRect(sx - 16, sy - 4, 32, 4);
    ctx.fillStyle = '#2ec46d';
    for (let k = -12; k <= 10; k += 6) {
      const sway = Math.round(Math.sin(time * 3 + k) * 1.2);
      ctx.fillRect(sx + k + sway, sy - 12 - lvl * 2, 3, 8 + lvl * 2);
      ctx.fillStyle = '#7ef2a6';
      ctx.fillRect(sx + k + sway, sy - 12 - lvl * 2, 2, 3);
      ctx.fillStyle = '#2ec46d';
    }
  }
}

export function renderGame(ctx, state) {
  const { world, diver, progress, effects, camera, time, aimScreen } = state;
  const camX = Math.round(camera.x);
  const camY = Math.round(camera.y);
  const stats = computePlayerStats(progress);

  ctx.imageSmoothingEnabled = false;
  drawSkyAndWaterBackground(ctx, camX, camY, time);

  // Render visible terrain tiles
  const startCol = Math.max(0, Math.floor(camX / TILE_SIZE));
  const endCol = Math.min(WORLD_COLS - 1, Math.ceil((camX + VIRTUAL_WIDTH) / TILE_SIZE));
  const startRow = Math.max(0, Math.floor(camY / TILE_SIZE));
  const endRow = Math.min(WORLD_ROWS - 1, Math.ceil((camY + VIRTUAL_HEIGHT) / TILE_SIZE));

  for (let r = startRow; r <= endRow; r++) {
    for (let c = startCol; c <= endCol; c++) {
      const tile = getTileAt(world, c, r);
      if (tile === TILE.AIR || tile === TILE.WATER) continue;
      drawTile(ctx, tile, c * TILE_SIZE - camX, r * TILE_SIZE - camY, c, r);
    }
  }

  // Animated water surface foam line
  const surfY = Math.round(SURFACE_Y - camY);
  if (surfY >= -4 && surfY <= VIRTUAL_HEIGHT + 4) {
    ctx.fillStyle = 'rgba(215, 250, 255, 0.75)';
    for (let x = 0; x < VIRTUAL_WIDTH; x += 6) {
      const waveOffset = Math.round(Math.sin((x + camX) * 0.08 + time * 3.5) * 1.2);
      ctx.fillRect(x, surfY + waveOffset, 4, 2);
    }
  }

  // Surface island palm tree & built structures
  drawSurfaceIslandDecorAndBase(ctx, camX, camY, progress, diver, time);

  // Swaying decorative kelp stalks
  for (const kelp of world.kelpStalks) {
    const sx = Math.round(kelp.x - camX);
    const sy = Math.round(kelp.baseY - camY);
    if (sx < -20 || sx > VIRTUAL_WIDTH + 20 || sy < -40 || sy > VIRTUAL_HEIGHT + 80) continue;

    for (let s = 0; s < kelp.segments; s++) {
      const sway = Math.round(Math.sin(time * 2.2 + kelp.phase + s * 0.6) * (1 + s * 0.35));
      ctx.fillStyle = s % 2 === 0 ? '#1b8a5a' : '#2ec46d';
      ctx.fillRect(sx - 2 + sway, sy - (s + 1) * 7, 4, 7);
      ctx.fillStyle = '#6fe89a';
      ctx.fillRect(sx - 1 + sway, sy - (s + 1) * 7 + 1, 2, 2);
    }
  }

  // Ambient fish
  for (const fish of world.ambientFish) {
    const sx = Math.round(fish.x - camX);
    const sy = Math.round(fish.y - camY);
    if (sx < -16 || sx > VIRTUAL_WIDTH + 16 || sy < -16 || sy > VIRTUAL_HEIGHT + 16) continue;
    drawSprite(ctx, `fish_${fish.variant}`, sx, sy, fish.vx < 0, 1);
  }

  // Collectible Resource Nodes
  for (const node of world.nodes) {
    if (node.respawnTimer > 0) continue;
    const sx = Math.round(node.x - camX);
    const sy = Math.round(node.y - camY);
    if (sx < -20 || sx > VIRTUAL_WIDTH + 20 || sy < -20 || sy > VIRTUAL_HEIGHT + 20) continue;
    const res = RESOURCES[node.type];
    const bob = Math.round(Math.sin(time * 2.5 + node.id) * 1);

    // Subtle readability glow behind crystal/gold/pearl
    if (node.type === 'crystal' || node.type === 'gold' || node.type === 'pearl') {
      ctx.fillStyle = 'rgba(255, 255, 255, 0.14)';
      ctx.fillRect(sx - 7, sy - 7 + bob, 14, 14);
    }
    drawSprite(ctx, res.sprite, sx, sy + bob, false, 1);

    if (node.hp < node.maxHp) {
      ctx.fillStyle = '#0c1628';
      ctx.fillRect(sx - 7, sy - 10, 14, 3);
      ctx.fillStyle = '#ffd166';
      ctx.fillRect(sx - 6, sy - 9, Math.round(12 * (node.hp / node.maxHp)), 1);
    }
  }

  // Treasure Chests
  for (const chest of world.chests) {
    const sx = Math.round(chest.x - camX);
    const sy = Math.round(chest.y - camY);
    if (sx < -24 || sx > VIRTUAL_WIDTH + 24 || sy < -24 || sy > VIRTUAL_HEIGHT + 24) continue;

    if (!chest.opened && Math.sin(time * 4 + chest.id) > 0.3) {
      ctx.fillStyle = 'rgba(255, 220, 110, 0.25)';
      ctx.fillRect(sx - 9, sy - 8, 18, 16);
    }
    const key = chest.opened ? 'chest_open' : `chest_${chest.tier}`;
    drawSprite(ctx, key, sx, sy, false, 1);

    if (!chest.opened && diver.nearbyChest && diver.nearbyChest.id === chest.id) {
      ctx.fillStyle = '#0c1628';
      ctx.fillRect(sx - 18, sy - 18, 36, 8);
      ctx.fillStyle = '#ffd166';
      ctx.font = 'bold 6px monospace';
      ctx.textAlign = 'center';
      ctx.fillText('[E] Open', sx, sy - 12);
      if (chest.progress > 0) {
        ctx.fillStyle = '#6fffe9';
        ctx.fillRect(sx - 16, sy - 9, Math.round(32 * chest.progress), 2);
      }
    }
  }

  // Dropped Pickups
  for (const p of effects.pickups) {
    const sx = Math.round(p.x - camX);
    const sy = Math.round(p.y - camY);
    if (sx < -16 || sx > VIRTUAL_WIDTH + 16 || sy < -16 || sy > VIRTUAL_HEIGHT + 16) continue;
    const res = RESOURCES[p.resourceId];
    if (res) {
      drawSprite(ctx, res.sprite, sx, sy, false, 0.85);
    }
  }

  // Rising Oxygen Bubbles
  for (const b of effects.bubbles) {
    const sx = Math.round(b.x - camX);
    const sy = Math.round(b.y - camY);
    ctx.fillStyle = 'rgba(184, 242, 255, 0.65)';
    ctx.fillRect(sx - b.radius, sy - b.radius, b.radius * 2, b.radius * 2);
    ctx.fillStyle = '#ffffff';
    ctx.fillRect(sx - b.radius + 1, sy - b.radius + 1, 2, 2);
  }

  // Sharks & Sea Monsters
  for (const enemy of world.enemies) {
    if (enemy.respawnTimer > 0) continue;
    const sx = Math.round(enemy.x - camX);
    const sy = Math.round(enemy.y - camY);
    if (sx < -40 || sx > VIRTUAL_WIDTH + 40 || sy < -40 || sy > VIRTUAL_HEIGHT + 40) continue;

    const spec = ENEMY_TYPES[enemy.type];
    const frame = Math.floor(time * 5) % 2;
    let spriteKey = 'reef_shark_0';
    if (enemy.type === 'reef_shark') spriteKey = `reef_shark_${frame}`;
    else if (enemy.type === 'tiger_shark') spriteKey = 'tiger_shark_0';
    else if (enemy.type === 'barracuda') spriteKey = 'barracuda_0';
    else if (enemy.type === 'puffer') spriteKey = enemy.state === 'puffed' ? 'puffer_1' : 'puffer_0';
    else if (enemy.type === 'jelly') spriteKey = `jelly_${frame}`;
    else if (enemy.type === 'angler_boss') spriteKey = 'angler_boss';

    // Electric shock ring for jellyfish
    if (enemy.type === 'jelly' && enemy.state === 'shock') {
      ctx.strokeStyle = 'rgba(114, 239, 221, 0.75)';
      ctx.lineWidth = 1;
      ctx.beginPath();
      ctx.arc(sx, sy, spec.shockRadius || 22, 0, Math.PI * 2);
      ctx.stroke();
    }

    // Glowing lure light for Angler Boss
    if (enemy.type === 'angler_boss') {
      ctx.fillStyle = 'rgba(255, 230, 109, 0.28)';
      ctx.beginPath();
      ctx.arc(sx + enemy.facing * 12, sy - 8, 12, 0, Math.PI * 2);
      ctx.fill();
    }

    drawSprite(ctx, spriteKey, sx, sy, enemy.facing < 0, 1);

    if (enemy.hitFlash > 0) {
      ctx.fillStyle = 'rgba(255, 255, 255, 0.55)';
      ctx.fillRect(sx - spec.radius, sy - spec.radius / 2, spec.radius * 2, spec.radius);
    }

    // Windup telegraph (!)
    if (enemy.state === 'windup') {
      ctx.fillStyle = '#ff2a55';
      ctx.fillRect(sx - 2, sy - spec.radius - 11, 4, 6);
      ctx.fillRect(sx - 2, sy - spec.radius - 4, 4, 2);
    }

    // Health bar when wounded or boss
    if (enemy.hp < enemy.maxHp || spec.isBoss) {
      const bw = spec.isBoss ? 30 : 18;
      ctx.fillStyle = '#0c1628';
      ctx.fillRect(sx - bw / 2 - 1, sy - spec.radius - 5, bw + 2, 4);
      ctx.fillStyle = spec.isBoss ? '#ff4d6d' : '#ff6b6b';
      ctx.fillRect(sx - bw / 2, sy - spec.radius - 4, Math.round(bw * clamp(enemy.hp / enemy.maxHp, 0, 1)), 2);
    }
  }

  // Harpoon tether line & projectile
  if (diver.harpoon.active) {
    const dx = Math.round(diver.x - camX);
    const dy = Math.round(diver.y - camY);
    const hx = Math.round(diver.harpoon.x - camX);
    const hy = Math.round(diver.harpoon.y - camY);
    ctx.strokeStyle = '#edf2f4';
    ctx.lineWidth = 1;
    ctx.beginPath();
    ctx.moveTo(dx, dy);
    ctx.lineTo(hx, hy);
    ctx.stroke();

    ctx.fillStyle = '#ffd166';
    ctx.fillRect(hx - 2, hy - 2, 4, 4);
  }

  // Diver Sprite (flashes gently during invulnerability)
  const diverVisible = diver.invulnTimer <= 0 || Math.floor(time * 16) % 2 === 0;
  if (diverVisible) {
    const dx = Math.round(diver.x - camX);
    const dy = Math.round(diver.y - camY);
    const swimFrame = Math.floor(diver.animTimer * 6) % 2;
    drawSprite(ctx, `diver_${swimFrame}`, dx, dy, diver.facing < 0, 1);
  }

  // Particles
  for (const pt of effects.particles) {
    ctx.fillStyle = pt.color;
    ctx.fillRect(Math.round(pt.x - camX), Math.round(pt.y - camY), pt.size, pt.size);
  }

  // Deep-water atmospheric lighting with crisp headlamp cone/halo (always keeps scene readable!)
  const diverDepth = getDepthMeters(diver.y);
  if (diverDepth > 55) {
    const darkAmt = clamp(((diverDepth - 55) / 170) * 0.56, 0, 0.56);
    const dx = Math.round(diver.x - camX);
    const dy = Math.round(diver.y - camY);
    const grad = ctx.createRadialGradient(dx, dy, 18, dx, dy, stats.lampRadius);
    grad.addColorStop(0, 'rgba(6, 10, 28, 0)');
    grad.addColorStop(0.55, `rgba(6, 10, 28, ${(darkAmt * 0.45).toFixed(3)})`);
    grad.addColorStop(1, `rgba(6, 10, 28, ${darkAmt.toFixed(3)})`);
    ctx.fillStyle = grad;
    ctx.fillRect(0, 0, VIRTUAL_WIDTH, VIRTUAL_HEIGHT);
  }

  // Sonar Ping Chest/Loot Indicators
  if (progress.sonarTimer > 0) {
    const dx = Math.round(diver.x - camX);
    const dy = Math.round(diver.y - camY);
    const ringRadius = ((4.5 - progress.sonarTimer) * 140) % 260;
    ctx.strokeStyle = 'rgba(111, 255, 233, 0.5)';
    ctx.lineWidth = 1;
    ctx.beginPath();
    ctx.arc(dx, dy, ringRadius, 0, Math.PI * 2);
    ctx.stroke();

    for (const chest of world.chests) {
      if (chest.opened) continue;
      if (dist(diver.x, diver.y, chest.x, chest.y) > 480) continue;
      const cx = clamp(Math.round(chest.x - camX), 10, VIRTUAL_WIDTH - 10);
      const cy = clamp(Math.round(chest.y - camY), 10, VIRTUAL_HEIGHT - 10);
      ctx.fillStyle = '#ffd166';
      ctx.fillRect(cx - 2, cy - 2, 4, 4);
      ctx.strokeStyle = '#6fffe9';
      ctx.strokeRect(cx - 5, cy - 5, 10, 10);
    }
  }

  // Aim reticle when underwater
  if (aimScreen && diver.inWater) {
    const ax = Math.round(aimScreen.x);
    const ay = Math.round(aimScreen.y);
    ctx.strokeStyle = 'rgba(255, 255, 255, 0.75)';
    ctx.lineWidth = 1;
    ctx.strokeRect(ax - 3, ay - 3, 6, 6);
  }

  // Floating pixel texts
  ctx.font = 'bold 7px monospace';
  ctx.textAlign = 'center';
  for (const ft of effects.floatingTexts) {
    const tx = Math.round(ft.x - camX);
    const ty = Math.round(ft.y - camY);
    ctx.fillStyle = '#0c1628';
    ctx.fillText(ft.text, tx + 1, ty + 1);
    ctx.fillStyle = ft.color;
    ctx.fillText(ft.text, tx, ty);
  }

  // Return-to-surface compass pointer when underwater & far from base
  if (diver.y > SURFACE_Y + 40) {
    const baseScreenX = clamp(Math.round(world.spawnX - camX), 24, VIRTUAL_WIDTH - 24);
    ctx.fillStyle = 'rgba(12, 22, 40, 0.65)';
    ctx.fillRect(baseScreenX - 24, 6, 48, 11);
    ctx.fillStyle = '#72efdd';
    ctx.font = 'bold 6px monospace';
    ctx.textAlign = 'center';
    ctx.fillText('▲ BASE', baseScreenX, 14);
  }
}
