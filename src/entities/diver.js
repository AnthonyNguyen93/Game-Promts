import {
  BASE_SLOTS,
  RESOURCES,
  SURFACE_Y,
  TILE,
  WORLD_HEIGHT,
  WORLD_WIDTH,
} from '../config/gameData.js';
import { clamp, dist } from '../core/math.js';
import {
  applyRescuePenalty,
  bankDiveBag,
  computePlayerStats,
  getBiomeAtDepth,
  getDepthMeters,
  getRelicInfo,
} from '../core/state.js';
import { moveEntityWithCollisions, overlapsSolid } from '../world/worldQuery.js';
import { spawnBubble, spawnFloatingText, spawnLootDrop, spawnParticles } from './pickups.js';

export function createDiver(x, y, stats) {
  return {
    x,
    y,
    vx: 0,
    vy: 0,
    facing: 1,
    hp: stats.maxHp,
    maxHp: stats.maxHp,
    o2: stats.maxO2,
    maxO2: stats.maxO2,
    inWater: false,
    onGround: false,
    animTimer: 0,
    invulnTimer: 0,
    dashCooldown: 0,
    dashTimer: 0,
    harpoonCooldown: 0,
    harpoon: {
      active: false,
      x,
      y,
      vx: 0,
      vy: 0,
      returning: false,
      hitIds: new Set(),
    },
    nearbyPlot: null,
    nearbyChest: null,
    maxReachedDepth: 0,
    o2StarveTimer: 0,
  };
}

export function fireHarpoon(diver, aimX, aimY, stats, sfx) {
  if (diver.harpoon.active || diver.harpoonCooldown > 0) return false;
  const dx = aimX - diver.x;
  const dy = aimY - diver.y;
  const len = Math.hypot(dx, dy) || 1;
  const nx = dx / len;
  const ny = dy / len;

  diver.facing = nx >= 0 ? 1 : -1;
  diver.harpoonCooldown = stats.harpoonCooldown;
  diver.harpoon.active = true;
  diver.harpoon.returning = false;
  diver.harpoon.x = diver.x + nx * 8;
  diver.harpoon.y = diver.y + ny * 8;
  diver.harpoon.vx = nx * 310;
  diver.harpoon.vy = ny * 310;
  diver.harpoon.originX = diver.x;
  diver.harpoon.originY = diver.y;
  diver.harpoon.range = stats.harpoonRange;
  diver.harpoon.hitIds.clear();
  sfx.harpoon();
  return true;
}

export function damageDiver(diver, amount, knockX, knockY, effects, sfx) {
  if (diver.invulnTimer > 0) return false;
  diver.hp = Math.max(0, diver.hp - amount);
  diver.o2 = Math.max(0, diver.o2 - Math.round(amount * 0.25));
  diver.invulnTimer = 0.85;
  diver.vx += knockX;
  diver.vy += knockY;
  sfx.hurt();
  spawnParticles(effects, diver.x, diver.y, '#ff4d6d', 8, 55);
  spawnFloatingText(effects, diver.x, diver.y - 12, `-${amount} HP`, '#ff5d73', 1.1);
  return true;
}

function handleNodeHit(node, damage, effects, sfx) {
  if (node.respawnTimer > 0) return false;
  node.hp -= damage;
  const res = RESOURCES[node.type];
  sfx.mine();
  spawnParticles(effects, node.x, node.y, res.color, 5, 36);

  if (node.hp <= 0) {
    node.respawnTimer = 42;
    spawnLootDrop(effects, node.x, node.y, node.type, node.amount);
    spawnParticles(effects, node.x, node.y, res.accent, 9, 48);
  }
  return true;
}

function openChest(chest, progress, effects, sfx, onLog) {
  if (chest.opened) return;
  chest.opened = true;
  progress.statsSummary.chestsOpened += 1;
  sfx.chest();
  spawnParticles(effects, chest.x, chest.y, '#ffd166', 16, 65);
  spawnFloatingText(effects, chest.x, chest.y - 14, 'Treasure Opened!', '#ffd166', 1.4);

  for (const [resId, qty] of Object.entries(chest.loot)) {
    spawnLootDrop(effects, chest.x, chest.y - 4, resId, qty);
  }

  if (chest.relicId && !progress.relics.includes(chest.relicId)) {
    if (!progress.pendingRelics.includes(chest.relicId)) {
      progress.pendingRelics.push(chest.relicId);
    }
    const relic = getRelicInfo(chest.relicId);
    if (relic) {
      spawnFloatingText(effects, chest.x, chest.y - 26, `Relic: ${relic.name}!`, '#6fffe9', 2.0);
      if (onLog) {
        onLog(`Found Relic: ${relic.name} (${relic.bonusText})! Return to surface to secure it.`);
      }
    }
  }
}

export function updateDiver({
  diver,
  world,
  progress,
  input,
  effects,
  dt,
  sfx,
  onSurfaceBank,
  onRescue,
  onLog,
}) {
  const stats = computePlayerStats(progress);
  diver.maxHp = stats.maxHp;
  diver.maxO2 = stats.maxO2;
  if (diver.hp > diver.maxHp) diver.hp = diver.maxHp;

  const wasInWater = diver.inWater;
  diver.inWater = diver.y >= SURFACE_Y + 2;

  if (!wasInWater && diver.inWater) {
    sfx.splash();
    spawnParticles(effects, diver.x, SURFACE_Y + 2, '#b8f2ff', 8, 45);
  } else if (wasInWater && !diver.inWater) {
    sfx.splash();
    spawnParticles(effects, diver.x, SURFACE_Y, '#b8f2ff', 6, 36);
    if (input.up) {
      diver.vy = Math.min(diver.vy, -148);
    }
  }

  // Timers
  diver.animTimer += dt;
  if (diver.invulnTimer > 0) diver.invulnTimer -= dt;
  if (diver.dashCooldown > 0) diver.dashCooldown -= dt;
  if (diver.dashTimer > 0) diver.dashTimer -= dt;
  if (diver.harpoonCooldown > 0) diver.harpoonCooldown -= dt;
  if (progress.sonarTimer > 0) progress.sonarTimer -= dt;
  if (progress.sonarCooldown > 0) progress.sonarCooldown -= dt;

  // Input directional vector
  const moveX = (input.right ? 1 : 0) - (input.left ? 1 : 0);
  const moveY = (input.down ? 1 : 0) - (input.up ? 1 : 0);

  if (moveX !== 0) {
    diver.facing = moveX > 0 ? 1 : -1;
  }

  if (diver.inWater) {
    // Swim Dash
    if (input.dash && diver.dashCooldown <= 0 && (moveX !== 0 || moveY !== 0)) {
      const mag = Math.hypot(moveX, moveY) || 1;
      diver.vx = (moveX / mag) * stats.swimSpeed * 2.15;
      diver.vy = (moveY / mag) * stats.swimSpeed * 2.15;
      diver.dashCooldown = 1.05;
      diver.dashTimer = 0.2;
      diver.o2 = Math.max(0, diver.o2 - 1.5);
      sfx.bubble();
      spawnParticles(effects, diver.x, diver.y, '#bdf3ff', 6, 35);
    }

    const accel = diver.dashTimer > 0 ? 90 : 420;
    const mag = Math.hypot(moveX, moveY);
    if (mag > 0) {
      diver.vx += (moveX / mag) * accel * dt;
      diver.vy += (moveY / mag) * accel * dt;
    }

    // Gentle drag
    const drag = Math.pow(0.05, dt);
    diver.vx *= drag;
    diver.vy *= drag;

    const maxSpd = diver.dashTimer > 0 ? stats.swimSpeed * 2.2 : stats.swimSpeed;
    const curSpd = Math.hypot(diver.vx, diver.vy);
    if (curSpd > maxSpd) {
      diver.vx = (diver.vx / curSpd) * maxSpd;
      diver.vy = (diver.vy / curSpd) * maxSpd;
    }

    // Periodic swim bubbles
    if (curSpd > 25 && Math.random() < dt * 4) {
      spawnParticles(effects, diver.x - diver.facing * 6, diver.y - 3, '#b8f2ff', 1, 14);
    }
  } else {
    // Surface walking & jumping on island/pier
    const walkSpeed = 105;
    diver.vx = moveX * walkSpeed;
    diver.vy += 380 * dt; // Gravity above water

    if ((input.up || input.dash) && diver.onGround) {
      diver.vy = -148;
      diver.onGround = false;
    }
    if (diver.vy > 190) diver.vy = 190;
  }

  // Move with solid tile collision
  const colRes = moveEntityWithCollisions(world, diver, diver.vx * dt, diver.vy * dt, 5, 6);
  if (colRes.hitX) diver.vx = 0;
  if (colRes.hitY) {
    if (diver.vy > 0 && !diver.inWater) {
      diver.onGround = true;
    }
    diver.vy = 0;
  } else if (!diver.inWater) {
    diver.onGround = overlapsSolid(world, diver.x, diver.y + 1, 5, 6);
  }

  diver.x = clamp(diver.x, 12, WORLD_WIDTH - 12);
  diver.y = clamp(diver.y, 40, WORLD_HEIGHT - 12);

  // Depth, Oxygen, and Surface Banking
  const depthMeters = getDepthMeters(diver.y);
  if (depthMeters > diver.maxReachedDepth) diver.maxReachedDepth = depthMeters;
  if (depthMeters > progress.statsSummary.maxDepthMeters) {
    progress.statsSummary.maxDepthMeters = depthMeters;
  }

  if (diver.y <= SURFACE_Y + 3) {
    // At surface: rapid oxygen refill & safe cargo deposit
    const o2RefillRate = 38 + (progress.buildings.o2_station || 0) * 18;
    diver.o2 = Math.min(diver.maxO2, diver.o2 + o2RefillRate * dt);
    diver.o2StarveTimer = 0;

    // Heal gradually near surface; faster if cabin built
    const healRate = 5 + (progress.buildings.cabin || 0) * 8;
    diver.hp = Math.min(diver.maxHp, diver.hp + healRate * dt);

    const banked = bankDiveBag(progress);
    if (banked.movedItems > 0 || banked.newRelics.length > 0) {
      if (onSurfaceBank) onSurfaceBank(banked);
    }
  } else {
    const biome = getBiomeAtDepth(depthMeters);
    const drainPerSec = 2.3 * biome.o2DrainMult * stats.o2DrainScale;
    diver.o2 = Math.max(0, diver.o2 - drainPerSec * dt);

    if (diver.o2 <= 0) {
      diver.o2StarveTimer += dt;
      if (diver.o2StarveTimer >= 0.65) {
        diver.o2StarveTimer = 0;
        damageDiver(diver, 9, 0, -10, effects, sfx);
      }
    }
  }

  // Emergency Rescue if HP hits 0
  if (diver.hp <= 0) {
    const penalty = applyRescuePenalty(progress);
    diver.x = world.spawnX;
    diver.y = world.spawnY;
    diver.vx = 0;
    diver.vy = 0;
    diver.hp = diver.maxHp;
    diver.o2 = diver.maxO2;
    diver.harpoon.active = false;
    if (onRescue) onRescue(penalty);
    return;
  }

  // Passive Bio-Kelp Farm production while playing
  if (stats.kelpFarmLevel > 0) {
    progress.kelpFarmTimer += dt;
    const interval = [999, 20, 15, 11][stats.kelpFarmLevel] || 20;
    if (progress.kelpFarmTimer >= interval) {
      progress.kelpFarmTimer = 0;
      progress.storage.kelp = (progress.storage.kelp || 0) + 1;
      if (stats.kelpFarmLevel >= 2 && Math.random() < 0.35) {
        progress.storage.pearl = (progress.storage.pearl || 0) + 1;
      }
    }
  }

  // Sonar pulse activation
  if (input.sonar && progress.sonarCooldown <= 0) {
    progress.sonarTimer = 4.5;
    progress.sonarCooldown = 8.0;
    sfx.sonar();
    spawnFloatingText(effects, diver.x, diver.y - 14, 'Sonar Ping!', '#6fffe9', 1.1);
  }

  // Update active Harpoon projectile
  if (diver.harpoon.active) {
    const h = diver.harpoon;
    if (!h.returning) {
      h.x += h.vx * dt;
      h.y += h.vy * dt;

      const traveled = dist(h.originX, h.originY, h.x, h.y);
      if (traveled >= h.range || overlapsSolid(world, h.x, h.y, 2, 2)) {
        h.returning = true;
      }

      // Check hits on resource nodes
      for (const node of world.nodes) {
        if (node.respawnTimer > 0 || h.hitIds.has(node.id)) continue;
        if (dist(h.x, h.y, node.x, node.y) < 12) {
          h.hitIds.add(node.id);
          handleNodeHit(node, stats.harpoonDamage, effects, sfx);
          h.returning = true;
          break;
        }
      }

      // Check hits on enemies
      for (const enemy of world.enemies) {
        if (enemy.respawnTimer > 0 || h.hitIds.has(enemy.id)) continue;
        if (dist(h.x, h.y, enemy.x, enemy.y) < 15) {
          h.hitIds.add(enemy.id);
          enemy.hp -= stats.harpoonDamage;
          enemy.hitFlash = 0.16;
          enemy.vx += Math.sign(h.vx || 1) * 55;
          sfx.hit();
          spawnParticles(effects, enemy.x, enemy.y, '#ff6b6b', 7, 50);
          spawnFloatingText(effects, enemy.x, enemy.y - 10, `-${stats.harpoonDamage}`, '#ffd166', 0.85);
          h.returning = true;
          break;
        }
      }
    } else {
      const dx = diver.x - h.x;
      const dy = diver.y - h.y;
      const d = Math.hypot(dx, dy);
      if (d < 12) {
        h.active = false;
      } else {
        h.x += (dx / d) * 380 * dt;
        h.y += (dy / d) * 380 * dt;
      }
    }
  }

  // Proximity interaction: Surface base plots OR Underwater chests & melee nodes
  diver.nearbyPlot = null;
  if (!diver.inWater) {
    let bestDist = 36;
    for (const plot of BASE_SLOTS) {
      const d = Math.abs(diver.x - plot.plotX);
      if (d < bestDist) {
        bestDist = d;
        diver.nearbyPlot = plot;
      }
    }
  }

  diver.nearbyChest = null;
  for (const chest of world.chests) {
    if (chest.opened) continue;
    if (dist(diver.x, diver.y, chest.x, chest.y) < 22) {
      diver.nearbyChest = chest;
      if (input.interact || input.attack) {
        chest.progress += dt * 1.45;
        if (chest.progress >= 1) {
          openChest(chest, progress, effects, sfx, onLog);
        }
      } else {
        chest.progress = Math.max(0, chest.progress - dt * 0.5);
      }
      break;
    }
  }

  // Close-range gathering with E key
  if (input.interact && diver.inWater && !diver.nearbyChest) {
    for (const node of world.nodes) {
      if (node.respawnTimer > 0) continue;
      if (dist(diver.x, diver.y, node.x, node.y) < 22) {
        if (diver.harpoonCooldown <= 0) {
          diver.harpoonCooldown = 0.25;
          handleNodeHit(node, Math.max(12, Math.round(stats.harpoonDamage * 0.7)), effects, sfx);
        }
        break;
      }
    }
  }

  // Respawn timers for resource nodes & bubble emission from air vents
  for (const node of world.nodes) {
    if (node.respawnTimer > 0) {
      node.respawnTimer -= dt;
      if (node.respawnTimer <= 0) {
        node.respawnTimer = 0;
        node.hp = node.maxHp;
      }
    }
  }

  for (const vent of world.vents) {
    vent.timer -= dt;
    if (vent.timer <= 0) {
      vent.timer = 2.6 + Math.random() * 1.6;
      spawnBubble(effects, vent.x + (Math.random() - 0.5) * 6, vent.y - 6, 22, 4);
    }
  }
}
