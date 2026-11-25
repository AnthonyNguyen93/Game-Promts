import {
  ENEMY_TYPES,
  PIXELS_PER_METER,
  SURFACE_ROW,
  SURFACE_Y,
  TILE,
  TILE_SIZE,
  TREASURE_RELICS,
  WORLD_COLS,
  WORLD_ROWS,
} from '../config/gameData.js';
import { createRng, randInt, randRange } from '../core/math.js';

function idx(col, row) {
  return row * WORLD_COLS + col;
}

function inBounds(col, row) {
  return col >= 0 && col < WORLD_COLS && row >= 0 && row < WORLD_ROWS;
}

function setTile(tiles, col, row, type) {
  if (inBounds(col, row)) {
    tiles[idx(col, row)] = type;
  }
}

function getTile(tiles, col, row) {
  if (!inBounds(col, row)) return TILE.ABYSS_STONE;
  return tiles[idx(col, row)];
}

function fillRect(tiles, c1, r1, c2, r2, type) {
  for (let r = r1; r <= r2; r++) {
    for (let c = c1; c <= c2; c++) {
      setTile(tiles, c, r, type);
    }
  }
}

function carveEllipse(tiles, cx, cy, rx, ry, type = TILE.WATER) {
  const minC = Math.max(2, Math.floor(cx - rx));
  const maxC = Math.min(WORLD_COLS - 3, Math.ceil(cx + rx));
  const minR = Math.max(SURFACE_ROW + 1, Math.floor(cy - ry));
  const maxR = Math.min(WORLD_ROWS - 4, Math.ceil(cy + ry));

  for (let r = minR; r <= maxR; r++) {
    for (let c = minC; c <= maxC; c++) {
      const nx = (c - cx) / rx;
      const ny = (r - cy) / ry;
      if (nx * nx + ny * ny <= 1) {
        setTile(tiles, c, r, type);
      }
    }
  }
}

function carveTunnel(tiles, startC, startR, endC, endR, radius, rng) {
  const steps = Math.max(Math.abs(endC - startC), Math.abs(endR - startR), 1) * 2;
  let c = startC;
  let r = startR;
  for (let i = 0; i <= steps; i++) {
    const t = i / steps;
    const wobble = Math.sin(t * Math.PI * 3 + rng() * 0.4) * 2.5;
    c = startC + (endC - startC) * t + wobble;
    r = startR + (endR - startR) * t;
    carveEllipse(tiles, c, r, radius, Math.max(2.2, radius * 0.75), TILE.WATER);
  }
}

function buildStarterIslandAndPier(tiles) {
  // Island terrain from col 104..134 above water at row 15
  fillRect(tiles, 106, SURFACE_ROW - 1, 130, SURFACE_ROW - 1, TILE.SAND);
  fillRect(tiles, 105, SURFACE_ROW, 131, SURFACE_ROW + 1, TILE.SAND);
  fillRect(tiles, 107, SURFACE_ROW + 2, 129, SURFACE_ROW + 3, TILE.CORAL_ROCK);

  // Wooden pier extending to the right (col 131..141) at row 15
  fillRect(tiles, 131, SURFACE_ROW - 1, 141, SURFACE_ROW - 1, TILE.WOOD_PIER);

  // Pier support pillars into shallow water (non-blocking visual backdrop or sparse pillars)
  // Keep space below pier open to swim cleanly beneath it!
  setTile(tiles, 134, SURFACE_ROW, TILE.WOOD_PIER);
  setTile(tiles, 139, SURFACE_ROW, TILE.WOOD_PIER);
}

function buildShipwreck(tiles, cx, cy, width, height) {
  const halfW = Math.floor(width / 2);
  const halfH = Math.floor(height / 2);

  // Clear space around wreck
  carveEllipse(tiles, cx, cy, halfW + 5, halfH + 4, TILE.WATER);

  // Hull floor & ceiling
  fillRect(tiles, cx - halfW, cy + halfH, cx + halfW, cy + halfH, TILE.SHIPWRECK);
  fillRect(tiles, cx - halfW + 2, cy - halfH, cx + halfW - 2, cy - halfH, TILE.SHIPWRECK);

  // Broken side walls with wide doorways so diver never gets trapped
  for (let r = cy - halfH + 1; r < cy + halfH; r++) {
    if (Math.abs(r - cy) > 1) {
      setTile(tiles, cx - halfW, r, TILE.SHIPWRECK);
      setTile(tiles, cx + halfW, r, TILE.SHIPWRECK);
    }
  }
  // Broken mast
  fillRect(tiles, cx - 1, cy - halfH - 5, cx - 1, cy - halfH - 1, TILE.SHIPWRECK);

  return { cx, cy, halfW, halfH };
}

export function generateWorld(seed = 20261125) {
  const rng = createRng(seed);
  const tiles = new Uint8Array(WORLD_COLS * WORLD_ROWS);

  // Fill sky above SURFACE_ROW and water below
  for (let r = 0; r < WORLD_ROWS; r++) {
    for (let c = 0; c < WORLD_COLS; c++) {
      if (r < SURFACE_ROW) {
        tiles[idx(c, r)] = TILE.AIR;
      } else {
        tiles[idx(c, r)] = TILE.WATER;
      }
    }
  }

  // Outer world borders (impassable bedrock left, right, bottom)
  for (let r = SURFACE_ROW; r < WORLD_ROWS; r++) {
    const stone = r < 70 ? TILE.CORAL_ROCK : r < 140 ? TILE.DARK_STONE : TILE.ABYSS_STONE;
    fillRect(tiles, 0, r, 2, r, stone);
    fillRect(tiles, WORLD_COLS - 3, r, WORLD_COLS - 1, r, stone);
  }
  fillRect(tiles, 0, WORLD_ROWS - 3, WORLD_COLS - 1, WORLD_ROWS - 1, TILE.ABYSS_STONE);

  // Sculpt rocky shelf walls & undulating reefs
  for (let r = SURFACE_ROW + 14; r < WORLD_ROWS - 4; r++) {
    const depthRatio = (r - SURFACE_ROW) / (WORLD_ROWS - SURFACE_ROW);
    const stoneType =
      r < 72 ? TILE.CORAL_ROCK : r < 135 ? TILE.DARK_STONE : TILE.ABYSS_STONE;

    // Gentle side canyon narrowing at extreme depth, still leaving wide ocean
    const sideWidth = Math.floor(4 + Math.sin(r * 0.14) * 3 + depthRatio * 10);
    fillRect(tiles, 3, r, 3 + sideWidth, r, stoneType);
    fillRect(tiles, WORLD_COLS - 4 - sideWidth, r, WORLD_COLS - 4, r, stoneType);
  }

  // Add scattered reef islands/rock formations & trenches (ensuring wide open gaps)
  const rockFormations = 52;
  for (let i = 0; i < rockFormations; i++) {
    const c = randInt(rng, 18, WORLD_COLS - 19);
    const r = randInt(rng, SURFACE_ROW + 14, WORLD_ROWS - 18);
    // Keep starter dive drop-zone directly under pier open
    if (c > 100 && c < 148 && r < SURFACE_ROW + 24) continue;
    const rx = randRange(rng, 4, 11);
    const ry = randRange(rng, 2.5, 5.5);
    const stone =
      r < 70 ? TILE.CORAL_ROCK : r < 135 ? TILE.DARK_STONE : TILE.ABYSS_STONE;
    carveEllipse(tiles, c, r, rx, ry, stone);
  }

  // Add rock shelf layer separating Twilight & Abyss with multiple wide shafts
  const shelfRow = 142;
  for (let c = 12; c < WORLD_COLS - 12; c++) {
    const thickness = 3 + Math.round(Math.sin(c * 0.18) * 1.5);
    fillRect(tiles, c, shelfRow, c, shelfRow + thickness, TILE.DARK_STONE);
  }

  // Carve 4 grand vertical/winding shafts down from Reef -> Abyss so exploration always connects
  const shaftCols = [45, 95, 145, 195];
  for (const sc of shaftCols) {
    carveTunnel(tiles, sc, SURFACE_ROW + 10, sc + randInt(rng, -10, 10), WORLD_ROWS - 14, 5.5, rng);
  }

  // Carve big Abyssal Vault cavern at bottom center
  carveEllipse(tiles, 120, WORLD_ROWS - 18, 48, 12, TILE.WATER);
  carveEllipse(tiles, 70, WORLD_ROWS - 20, 22, 9, TILE.WATER);
  carveEllipse(tiles, 172, WORLD_ROWS - 20, 22, 9, TILE.WATER);

  // Carve 3 Sunken Shipwrecks across mid-depths
  const wrecks = [
    buildShipwreck(tiles, 64, 72, 16, 6),
    buildShipwreck(tiles, 128, 86, 18, 6),
    buildShipwreck(tiles, 186, 76, 16, 6),
  ];

  // Build starter island & pier last so surface area is always crisp and unobstructed
  buildStarterIslandAndPier(tiles);

  // Add sandy seabed & vent rocks on horizontal floors
  for (let r = SURFACE_ROW + 4; r < WORLD_ROWS - 3; r++) {
    for (let c = 4; c < WORLD_COLS - 4; c++) {
      const cur = getTile(tiles, c, r);
      const above = getTile(tiles, c, r - 1);
      if (cur === TILE.CORAL_ROCK && above === TILE.WATER && rng() < 0.55) {
        setTile(tiles, c, r, TILE.SAND);
      }
      if (r > 152 && cur === TILE.ABYSS_STONE && above === TILE.WATER && rng() < 0.08) {
        setTile(tiles, c, r, TILE.VENT_ROCK);
      }
    }
  }

  // Populate collectible Resource Nodes, Chests, Air Vents, Kelp Stalks, and Enemies
  const nodes = [];
  const chests = [];
  const vents = [];
  const kelpStalks = [];
  const enemies = [];
  const ambientFish = [];

  // Helper to verify spot is open water with optional ground check
  const isOpenWater = (c, r) => getTile(tiles, c, r) === TILE.WATER;

  // Starter shallow materials right off the pier & reef so Minute 1 feels rewarding
  const starterResources = [
    { c: 136, r: SURFACE_ROW + 3, type: 'driftwood' },
    { c: 141, r: SURFACE_ROW + 4, type: 'driftwood' },
    { c: 145, r: SURFACE_ROW + 5, type: 'coral' },
    { c: 138, r: SURFACE_ROW + 7, type: 'kelp' },
    { c: 148, r: SURFACE_ROW + 8, type: 'scrap' },
    { c: 102, r: SURFACE_ROW + 4, type: 'driftwood' },
    { c: 99, r: SURFACE_ROW + 7, type: 'coral' },
    { c: 143, r: SURFACE_ROW + 10, type: 'pearl' },
  ];
  let nextId = 1;
  for (const s of starterResources) {
    setTile(tiles, s.c, s.r, TILE.WATER);
    nodes.push({
      id: nextId++,
      type: s.type,
      x: (s.c + 0.5) * TILE_SIZE,
      y: (s.r + 0.5) * TILE_SIZE,
      hp: 18,
      maxHp: 18,
      amount: 2,
      respawnTimer: 0,
    });
  }

  // Procedural resource nodes across all biomes
  for (let attempt = 0; attempt < 950; attempt++) {
    const c = randInt(rng, 8, WORLD_COLS - 9);
    const r = randInt(rng, SURFACE_ROW + 3, WORLD_ROWS - 6);
    if (!isOpenWater(c, r)) continue;

    // Prefer placing nodes near rock/sand floor or walls so they feel grounded
    const nearSolid =
      getTile(tiles, c, r + 1) !== TILE.WATER ||
      getTile(tiles, c - 1, r) !== TILE.WATER ||
      getTile(tiles, c + 1, r) !== TILE.WATER;
    if (!nearSolid && rng() < 0.65) continue;

    const depthM = ((r - SURFACE_ROW) * TILE_SIZE) / PIXELS_PER_METER;
    let type = 'driftwood';
    if (depthM < 60) {
      const roll = rng();
      if (roll < 0.32) type = 'driftwood';
      else if (roll < 0.62) type = 'coral';
      else if (roll < 0.84) type = 'kelp';
      else if (roll < 0.95) type = 'scrap';
      else type = 'pearl';
    } else if (depthM < 135) {
      const roll = rng();
      if (roll < 0.22) type = 'kelp';
      else if (roll < 0.48) type = 'scrap';
      else if (roll < 0.78) type = 'iron';
      else if (roll < 0.93) type = 'pearl';
      else type = 'crystal';
    } else if (depthM < 210) {
      const roll = rng();
      if (roll < 0.35) type = 'iron';
      else if (roll < 0.65) type = 'crystal';
      else if (roll < 0.85) type = 'pearl';
      else type = 'gold';
    } else {
      const roll = rng();
      if (roll < 0.45) type = 'crystal';
      else if (roll < 0.82) type = 'gold';
      else type = 'pearl';
    }

    const hpByType = {
      driftwood: 16,
      coral: 20,
      kelp: 14,
      scrap: 24,
      iron: 32,
      pearl: 22,
      crystal: 40,
      gold: 48,
    };

    nodes.push({
      id: nextId++,
      type,
      x: (c + 0.5) * TILE_SIZE,
      y: (r + 0.5) * TILE_SIZE,
      hp: hpByType[type],
      maxHp: hpByType[type],
      amount: type === 'gold' || type === 'pearl' ? 1 : randInt(rng, 1, 2),
      respawnTimer: 0,
    });
  }

  // Decorative swaying Kelp stalks in Reef & Kelp biome
  for (let c = 10; c < WORLD_COLS - 10; c += 2) {
    for (let r = SURFACE_ROW + 10; r < 115; r++) {
      const here = getTile(tiles, c, r);
      const below = getTile(tiles, c, r + 1);
      if (here === TILE.WATER && (below === TILE.SAND || below === TILE.CORAL_ROCK || below === TILE.DARK_STONE)) {
        if (rng() < 0.24) {
          kelpStalks.push({
            x: (c + 0.5) * TILE_SIZE,
            baseY: (r + 1) * TILE_SIZE,
            segments: randInt(rng, 3, 7),
            phase: rng() * Math.PI * 2,
          });
        }
      }
    }
  }

  // Place guaranteed Relic Chests inside Shipwrecks + Abyssal Vault + Random Treasure Chests
  const relicLocations = [
    { c: 146, r: SURFACE_ROW + 24, tier: 'wood', relicId: TREASURE_RELICS[0].id },
    { c: wrecks[0].cx, r: wrecks[0].cy + wrecks[0].halfH - 1, tier: 'iron', relicId: TREASURE_RELICS[1].id },
    { c: wrecks[1].cx, r: wrecks[1].cy + wrecks[1].halfH - 1, tier: 'iron', relicId: TREASURE_RELICS[2].id },
    { c: 108, r: WORLD_ROWS - 12, tier: 'gold', relicId: TREASURE_RELICS[3].id },
    { c: 132, r: WORLD_ROWS - 11, tier: 'gold', relicId: TREASURE_RELICS[4].id },
  ];

  for (const rl of relicLocations) {
    carveEllipse(tiles, rl.c, rl.r, 2, 2, TILE.WATER);
    chests.push({
      id: nextId++,
      x: (rl.c + 0.5) * TILE_SIZE,
      y: (rl.r + 0.5) * TILE_SIZE,
      tier: rl.tier,
      relicId: rl.relicId,
      opened: false,
      progress: 0,
      loot:
        rl.tier === 'wood'
          ? { driftwood: 3, scrap: 2, pearl: 1 }
          : rl.tier === 'iron'
          ? { iron: 3, scrap: 3, pearl: 2 }
          : { gold: 3, crystal: 3, pearl: 2 },
    });
  }

  // Additional standard Treasure Chests scattered across reefs, wrecks, and trenches
  for (let i = 0; i < 24; i++) {
    const c = randInt(rng, 14, WORLD_COLS - 15);
    const r = randInt(rng, SURFACE_ROW + 10, WORLD_ROWS - 8);
    if (!isOpenWater(c, r)) continue;
    const depthM = ((r - SURFACE_ROW) * TILE_SIZE) / PIXELS_PER_METER;
    const tier = depthM < 75 ? 'wood' : depthM < 175 ? 'iron' : 'gold';
    chests.push({
      id: nextId++,
      x: (c + 0.5) * TILE_SIZE,
      y: (r + 0.5) * TILE_SIZE,
      tier,
      relicId: null,
      opened: false,
      progress: 0,
      loot:
        tier === 'wood'
          ? { driftwood: 2, coral: 2, scrap: 2 }
          : tier === 'iron'
          ? { scrap: 3, iron: 2, pearl: 1 }
          : { gold: 2, crystal: 2, pearl: 2 },
    });
  }

  // Air Bubble Vents at key depths so players can catch breath underwater
  const ventCoords = [
    { c: 140, r: SURFACE_ROW + 26 },
    { c: 92, r: 58 },
    { c: 152, r: 66 },
    { c: 64, r: 95 },
    { c: 132, r: 108 },
    { c: 186, r: 102 },
    { c: 96, r: 138 },
    { c: 148, r: 138 },
    { c: 96, r: WORLD_ROWS - 12 },
    { c: 146, r: WORLD_ROWS - 12 },
  ];
  for (const vc of ventCoords) {
    carveEllipse(tiles, vc.c, vc.r, 2, 2, TILE.WATER);
    vents.push({
      x: (vc.c + 0.5) * TILE_SIZE,
      y: (vc.r + 0.5) * TILE_SIZE,
      timer: rng() * 2,
    });
  }

  // Spawn Sharks & Sea Monsters across depth zones
  const enemyPool = ['puffer', 'reef_shark', 'barracuda', 'jelly', 'tiger_shark'];
  for (let i = 0; i < 65; i++) {
    const typeKey = enemyPool[i % enemyPool.length];
    const spec = ENEMY_TYPES[typeKey];
    for (let tries = 0; tries < 20; tries++) {
      const c = randInt(rng, 14, WORLD_COLS - 15);
      const minR = SURFACE_ROW + Math.floor((spec.minDepth * PIXELS_PER_METER) / TILE_SIZE);
      const maxR = Math.min(WORLD_ROWS - 8, SURFACE_ROW + Math.floor((spec.maxDepth * PIXELS_PER_METER) / TILE_SIZE));
      const r = randInt(rng, minR, Math.max(minR + 1, maxR));
      // Keep immediate starter pier drop zone safe
      if (Math.abs(c - 134) < 12 && r < SURFACE_ROW + 14) continue;
      if (!isOpenWater(c, r)) continue;

      const x = (c + 0.5) * TILE_SIZE;
      const y = (r + 0.5) * TILE_SIZE;
      enemies.push({
        id: nextId++,
        type: typeKey,
        x,
        y,
        spawnX: x,
        spawnY: y,
        vx: (rng() < 0.5 ? -1 : 1) * spec.speed * 0.6,
        vy: 0,
        facing: rng() < 0.5 ? -1 : 1,
        hp: spec.hp,
        maxHp: spec.hp,
        state: 'patrol',
        stateTimer: randRange(rng, 0.5, 2.5),
        attackCooldown: 0,
        hitFlash: 0,
        respawnTimer: 0,
      });
      break;
    }
  }

  // Spawn Dread Angler Leviathan Boss in Abyssal Vault
  const bossSpec = ENEMY_TYPES.angler_boss;
  enemies.push({
    id: nextId++,
    type: 'angler_boss',
    x: 120 * TILE_SIZE,
    y: (WORLD_ROWS - 15) * TILE_SIZE,
    spawnX: 120 * TILE_SIZE,
    spawnY: (WORLD_ROWS - 15) * TILE_SIZE,
    vx: 45,
    vy: 0,
    facing: 1,
    hp: bossSpec.hp,
    maxHp: bossSpec.hp,
    state: 'patrol',
    stateTimer: 1.5,
    attackCooldown: 0,
    hitFlash: 0,
    respawnTimer: 0,
  });

  // Ambient harmless reef fish schools for life & color
  for (let i = 0; i < 60; i++) {
    const c = randInt(rng, 14, WORLD_COLS - 14);
    const r = randInt(rng, SURFACE_ROW + 2, 110);
    if (!isOpenWater(c, r)) continue;
    ambientFish.push({
      x: (c + 0.5) * TILE_SIZE,
      y: (r + 0.5) * TILE_SIZE,
      vx: (rng() < 0.5 ? -1 : 1) * randRange(rng, 16, 30),
      variant: i % 3,
      phase: rng() * Math.PI * 2,
    });
  }

  // Explored fog-of-war chunk grid (every 4x4 tiles = 1 minimap cell: 60 x 45)
  const exploredCols = Math.ceil(WORLD_COLS / 4);
  const exploredRows = Math.ceil(WORLD_ROWS / 4);
  const explored = new Uint8Array(exploredCols * exploredRows);

  return {
    seed,
    tiles,
    nodes,
    chests,
    vents,
    kelpStalks,
    enemies,
    ambientFish,
    wrecks,
    explored,
    exploredCols,
    exploredRows,
    spawnX: 1920,
    spawnY: SURFACE_Y - 24,
  };
}
