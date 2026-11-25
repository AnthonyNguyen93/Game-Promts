import test from 'node:test';
import assert from 'node:assert/strict';

import {
  SURFACE_ROW,
  SURFACE_Y,
  TILE,
  TREASURE_RELICS,
  WORLD_COLS,
  WORLD_ROWS,
} from '../src/config/gameData.js';
import {
  addToDiveBag,
  applyRescuePenalty,
  bankDiveBag,
  buildOrUpgradeStructure,
  computePlayerStats,
  createInitialProgress,
  deserializeSave,
  getDiveBagWeight,
  serializeProgress,
  upgradeGearItem,
} from '../src/core/state.js';
import { createDiver, fireHarpoon, updateDiver } from '../src/entities/diver.js';
import { updateEnemies } from '../src/entities/enemies.js';
import { createEffectsState } from '../src/entities/pickups.js';
import { generateWorld } from '../src/world/worldGen.js';
import { applyWorldSnapshot, exportWorldSnapshot, isTileSolid } from '../src/world/worldQuery.js';
import { PALETTES, SPRITES } from '../src/rendering/sprites.js';

const noopSfx = {
  harpoon() {},
  hit() {},
  mine() {},
  pickup() {},
  chest() {},
  bubble() {},
  hurt() {},
  build() {},
  sonar() {},
  splash() {},
};

test('world generation creates spacious ocean with reachable Abyssal Vault and all 5 relics', () => {
  const world = generateWorld(20261125);
  assert.equal(world.tiles.length, WORLD_COLS * WORLD_ROWS);
  assert.ok(world.nodes.length > 100, 'Should populate abundant resource nodes');
  assert.ok(world.enemies.length >= 40, 'Should populate sharks and sea creatures');
  assert.ok(world.enemies.some((e) => e.type === 'angler_boss'), 'Should spawn Abyssal Boss');

  // Verify all 5 unique relics exist in chests
  const relicIdsInWorld = new Set(world.chests.map((c) => c.relicId).filter(Boolean));
  for (const relic of TREASURE_RELICS) {
    assert.ok(relicIdsInWorld.has(relic.id), `Missing relic ${relic.id} in world chests`);
  }

  // BFS from dive entry off the pier down into Abyssal Vault (row >= 160)
  const startC = 143;
  const startR = SURFACE_ROW + 2;
  const visited = new Uint8Array(WORLD_COLS * WORLD_ROWS);
  const queue = [[startC, startR]];
  visited[startR * WORLD_COLS + startC] = 1;
  let reachedAbyss = false;

  for (let head = 0; head < queue.length; head++) {
    const [c, r] = queue[head];
    if (r >= 160) {
      reachedAbyss = true;
      break;
    }
    const neighbors = [
      [c + 1, r],
      [c - 1, r],
      [c, r + 1],
      [c, r - 1],
    ];
    for (const [nc, nr] of neighbors) {
      if (nc < 0 || nc >= WORLD_COLS || nr < SURFACE_ROW || nr >= WORLD_ROWS) continue;
      const idx = nr * WORLD_COLS + nc;
      if (visited[idx]) continue;
      if (!isTileSolid(world, nc, nr)) {
        visited[idx] = 1;
        queue.push([nc, nr]);
      }
    }
  }
  assert.ok(reachedAbyss, 'Ocean shafts must allow swimming all the way to the Abyssal Vault');
});

test('dive bag capacity, surface banking, and rescue penalty behave cleanly', () => {
  const progress = createInitialProgress(42);
  const stats = computePlayerStats(progress);
  assert.equal(stats.bagCapacity, 18);

  // Add scrap (weight 2) -> max 9 items
  const added = addToDiveBag(progress, 'scrap', 20);
  assert.equal(added, 9);
  assert.equal(getDiveBagWeight(progress.diveBag), 18);

  progress.pendingRelics.push('brass_compass');
  const banked = bankDiveBag(progress);
  assert.equal(banked.movedItems, 9);
  assert.equal(progress.storage.scrap, 9);
  assert.equal(progress.diveBag.scrap, 0);
  assert.ok(progress.relics.includes('brass_compass'));

  // Rescue penalty keeps ~65% of unbanked items
  addToDiveBag(progress, 'driftwood', 10);
  const rescue = applyRescuePenalty(progress);
  assert.equal(rescue.keptItems, 6);
  assert.equal(rescue.lostCount, 4);
  assert.equal(progress.storage.driftwood, 6);
});

test('building base modules and upgrading workshop-gated gear updates stats', () => {
  const progress = createInitialProgress(42);
  progress.storage.driftwood = 30;
  progress.storage.coral = 20;
  progress.storage.scrap = 20;
  progress.storage.kelp = 20;

  // Cannot upgrade harpoon before building Gear Workshop
  const blocked = upgradeGearItem(progress, 'harpoon');
  assert.equal(blocked.ok, false);

  const builtWorkshop = buildOrUpgradeStructure(progress, 'workshop');
  assert.equal(builtWorkshop.ok, true);
  assert.equal(progress.buildings.workshop, 1);

  const builtO2 = buildOrUpgradeStructure(progress, 'o2_station');
  assert.equal(builtO2.ok, true);

  const upgradedHarpoon = upgradeGearItem(progress, 'harpoon');
  assert.equal(upgradedHarpoon.ok, true);

  const stats = computePlayerStats(progress);
  assert.equal(stats.maxO2, 125); // 100 base tank + 25 o2_station lv1
  assert.equal(stats.harpoonDamage, 30); // Coral Harpoon
});

test('save serialization and world snapshot preserve opened chests and buildings', () => {
  const world = generateWorld(777);
  const progress = createInitialProgress(777);
  progress.storage.gold = 5;
  progress.buildings.cabin = 1;
  world.chests[0].opened = true;

  const raw = serializeProgress(progress, exportWorldSnapshot(world));
  const loaded = deserializeSave(raw);
  assert.ok(loaded);
  assert.equal(loaded.progress.storage.gold, 5);
  assert.equal(loaded.progress.buildings.cabin, 1);

  const restoredWorld = generateWorld(loaded.progress.seed);
  applyWorldSnapshot(restoredWorld, loaded.worldSnapshot);
  assert.equal(restoredWorld.chests[0].opened, true);
});

test('diver drains O2 underwater, fires harpoon, and defeats enemy', () => {
  const world = generateWorld(99);
  const progress = createInitialProgress(99);
  const stats = computePlayerStats(progress);
  const diver = createDiver(144 * 16, SURFACE_Y + 64, stats);
  const effects = createEffectsState();

  // Place enemy directly ahead of diver
  const enemy = world.enemies[0];
  enemy.x = diver.x + 26;
  enemy.y = diver.y;
  enemy.hp = 15;
  enemy.respawnTimer = 0;

  fireHarpoon(diver, enemy.x, enemy.y, stats, noopSfx);

  const neutralInput = {
    left: false,
    right: false,
    up: false,
    down: false,
    dash: false,
    interact: false,
    attack: false,
    sonar: false,
  };

  for (let i = 0; i < 12; i++) {
    updateDiver({
      diver,
      world,
      progress,
      input: neutralInput,
      effects,
      dt: 0.03,
      sfx: noopSfx,
    });
    updateEnemies({
      world,
      diver,
      progress,
      effects,
      dt: 0.03,
      sfx: noopSfx,
    });
  }

  assert.ok(diver.o2 < stats.maxO2, 'Oxygen should drain underwater');
  assert.ok(progress.statsSummary.enemiesDefeated >= 1, 'Harpoon hit should defeat low-HP enemy');
  assert.ok(effects.pickups.length > 0, 'Defeated enemy should drop collectible loot');
});

test('all pixel-art sprites have uniform row widths and valid palette keys', () => {
  for (const [name, def] of Object.entries(SPRITES)) {
    const palette = PALETTES[def.palette];
    assert.ok(palette, `Sprite ${name} references missing palette ${def.palette}`);
    assert.ok(def.rows.length > 0, `Sprite ${name} has no rows`);
    const width = def.rows[0].length;
    for (let y = 0; y < def.rows.length; y++) {
      const row = def.rows[y];
      assert.equal(row.length, width, `Sprite ${name} row ${y} width mismatch (${row.length} !== ${width})`);
      for (let x = 0; x < row.length; x++) {
        const ch = row[x];
        assert.ok(ch in palette, `Sprite ${name} uses unknown palette char '${ch}' at (${x}, ${y})`);
      }
    }
  }
});

