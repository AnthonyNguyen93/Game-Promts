import { SOLID_TILES, TILE, TILE_SIZE, WORLD_COLS, WORLD_ROWS } from '../config/gameData.js';

export function getTileAt(world, col, row) {
  if (col < 0 || col >= WORLD_COLS || row < 0 || row >= WORLD_ROWS) {
    return TILE.ABYSS_STONE;
  }
  return world.tiles[row * WORLD_COLS + col];
}

export function isTileSolid(world, col, row) {
  if (col < 0 || col >= WORLD_COLS || row >= WORLD_ROWS) return true;
  if (row < 0) return false;
  return SOLID_TILES.has(getTileAt(world, col, row));
}

export function isPointSolid(world, x, y) {
  const col = Math.floor(x / TILE_SIZE);
  const row = Math.floor(y / TILE_SIZE);
  return isTileSolid(world, col, row);
}

export function overlapsSolid(world, cx, cy, halfW, halfH) {
  const left = Math.floor((cx - halfW) / TILE_SIZE);
  const right = Math.floor((cx + halfW) / TILE_SIZE);
  const top = Math.floor((cy - halfH) / TILE_SIZE);
  const bottom = Math.floor((cy + halfH) / TILE_SIZE);

  for (let r = top; r <= bottom; r++) {
    for (let c = left; c <= right; c++) {
      if (isTileSolid(world, c, r)) return true;
    }
  }
  return false;
}

export function moveEntityWithCollisions(world, entity, dx, dy, halfW, halfH) {
  let hitX = false;
  let hitY = false;

  entity.x += dx;
  if (overlapsSolid(world, entity.x, entity.y, halfW, halfH)) {
    entity.x -= dx;
    // Slide carefully to edge in 1px steps
    const stepX = Math.sign(dx);
    for (let i = 0; i < Math.abs(dx); i++) {
      if (!overlapsSolid(world, entity.x + stepX, entity.y, halfW, halfH)) {
        entity.x += stepX;
      } else {
        break;
      }
    }
    hitX = true;
  }

  entity.y += dy;
  if (overlapsSolid(world, entity.x, entity.y, halfW, halfH)) {
    entity.y -= dy;
    const stepY = Math.sign(dy);
    for (let i = 0; i < Math.abs(dy); i++) {
      if (!overlapsSolid(world, entity.x, entity.y + stepY, halfW, halfH)) {
        entity.y += stepY;
      } else {
        break;
      }
    }
    hitY = true;
  }

  return { hitX, hitY };
}

export function markExploredAround(world, x, y, radiusPx = 120) {
  const cellPx = TILE_SIZE * 4;
  const centerCol = Math.floor(x / cellPx);
  const centerRow = Math.floor(y / cellPx);
  const cellRad = Math.ceil(radiusPx / cellPx);

  for (let dr = -cellRad; dr <= cellRad; dr++) {
    for (let dc = -cellRad; dc <= cellRad; dc++) {
      if (dc * dc + dr * dr > cellRad * cellRad + 1) continue;
      const ec = centerCol + dc;
      const er = centerRow + dr;
      if (ec >= 0 && ec < world.exploredCols && er >= 0 && er < world.exploredRows) {
        world.explored[er * world.exploredCols + ec] = 1;
      }
    }
  }
}

export function exportWorldSnapshot(world) {
  const openedChests = world.chests.filter((c) => c.opened).map((c) => c.id);
  return {
    openedChests,
    exploredB64: Array.from(world.explored).map((v) => (v ? '1' : '0')).join(''),
  };
}

export function applyWorldSnapshot(world, snapshot) {
  if (!snapshot) return;
  if (Array.isArray(snapshot.openedChests)) {
    const openedSet = new Set(snapshot.openedChests);
    for (const chest of world.chests) {
      if (openedSet.has(chest.id)) {
        chest.opened = true;
      }
    }
  }
  if (typeof snapshot.exploredB64 === 'string') {
    const len = Math.min(world.explored.length, snapshot.exploredB64.length);
    for (let i = 0; i < len; i++) {
      world.explored[i] = snapshot.exploredB64[i] === '1' ? 1 : 0;
    }
  }
}
