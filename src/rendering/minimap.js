import { SURFACE_ROW, TILE, TILE_SIZE, WORLD_COLS, WORLD_ROWS } from '../config/gameData.js';
import { dist } from '../core/math.js';
import { computePlayerStats } from '../core/state.js';

export function renderMinimap(ctx, state) {
  const { world, diver, progress, time } = state;
  const w = ctx.canvas.width;
  const h = ctx.canvas.height;
  const stats = computePlayerStats(progress);

  ctx.imageSmoothingEnabled = false;
  ctx.fillStyle = '#071324';
  ctx.fillRect(0, 0, w, h);

  const scaleX = w / WORLD_COLS;
  const scaleY = h / WORLD_ROWS;

  // Draw explored terrain chunks (sampled every 2 tiles for speed & crispness)
  for (let r = 0; r < WORLD_ROWS; r += 2) {
    for (let c = 0; c < WORLD_COLS; c += 2) {
      const ec = Math.floor(c / 4);
      const er = Math.floor(r / 4);
      const isExplored = world.explored[er * world.exploredCols + ec] === 1;
      if (!isExplored && r >= SURFACE_ROW - 1) continue;

      const t = world.tiles[r * WORLD_COLS + c];
      if (t === TILE.AIR) {
        ctx.fillStyle = '#336b99';
      } else if (t === TILE.WATER) {
        ctx.fillStyle = r < 70 ? '#11638f' : r < 140 ? '#0b3c60' : '#12183b';
      } else if (t === TILE.WOOD_PIER || t === TILE.SAND) {
        ctx.fillStyle = '#e0b863';
      } else if (t === TILE.SHIPWRECK) {
        ctx.fillStyle = '#995c34';
      } else {
        ctx.fillStyle = '#4e6f8a';
      }
      ctx.fillRect(Math.floor(c * scaleX), Math.floor(r * scaleY), Math.ceil(scaleX * 2), Math.ceil(scaleY * 2));
    }
  }

  // Beacon Radar Chest & Shark Pings
  const radarRadius = Math.max(stats.radarRadius, progress.sonarTimer > 0 ? 480 : 0);
  if (radarRadius > 0) {
    for (const chest of world.chests) {
      if (chest.opened) continue;
      if (dist(diver.x, diver.y, chest.x, chest.y) <= radarRadius) {
        const mx = Math.floor((chest.x / TILE_SIZE) * scaleX);
        const my = Math.floor((chest.y / TILE_SIZE) * scaleY);
        ctx.fillStyle = '#ffd166';
        ctx.fillRect(mx - 1, my - 1, 3, 3);
      }
    }
  }

  if (stats.beaconLevel >= 2) {
    for (const enemy of world.enemies) {
      if (enemy.respawnTimer > 0) continue;
      if (dist(diver.x, diver.y, enemy.x, enemy.y) <= radarRadius) {
        const mx = Math.floor((enemy.x / TILE_SIZE) * scaleX);
        const my = Math.floor((enemy.y / TILE_SIZE) * scaleY);
        ctx.fillStyle = '#ff4d6d';
        ctx.fillRect(mx - 1, my - 1, 2, 2);
      }
    }
  }

  // Starter Base Marker
  const bx = Math.floor((world.spawnX / TILE_SIZE) * scaleX);
  const by = Math.floor((world.spawnY / TILE_SIZE) * scaleY);
  ctx.fillStyle = '#72efdd';
  ctx.fillRect(bx - 2, by - 2, 4, 4);

  // Diver position dot (blinking white/yellow)
  const dx = Math.floor((diver.x / TILE_SIZE) * scaleX);
  const dy = Math.floor((diver.y / TILE_SIZE) * scaleY);
  ctx.fillStyle = Math.sin(time * 8) > 0 ? '#ffffff' : '#ffb703';
  ctx.fillRect(dx - 2, dy - 2, 4, 4);
}
