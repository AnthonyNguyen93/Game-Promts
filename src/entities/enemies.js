import { ENEMY_TYPES, SURFACE_Y, WORLD_HEIGHT, WORLD_WIDTH } from '../config/gameData.js';
import { clamp, dist } from '../core/math.js';
import { moveEntityWithCollisions } from '../world/worldQuery.js';
import { damageDiver } from './diver.js';
import { spawnFloatingText, spawnLootDrop, spawnParticles } from './pickups.js';

export function updateEnemies({ world, diver, progress, effects, dt, sfx, onLog }) {
  // Update ambient harmless fish
  for (const fish of world.ambientFish) {
    fish.phase += dt * 4;
    fish.x += fish.vx * dt;
    fish.y += Math.sin(fish.phase) * 6 * dt;
    if (fish.x < 60 || fish.x > WORLD_WIDTH - 60) {
      fish.vx *= -1;
    }
  }

  for (const enemy of world.enemies) {
    const spec = ENEMY_TYPES[enemy.type];
    if (!spec) continue;

    if (enemy.respawnTimer > 0) {
      enemy.respawnTimer -= dt;
      if (enemy.respawnTimer <= 0) {
        enemy.respawnTimer = 0;
        enemy.x = enemy.spawnX;
        enemy.y = enemy.spawnY;
        enemy.hp = spec.hp;
        enemy.state = 'patrol';
      }
      continue;
    }

    // Handle defeated enemy
    if (enemy.hp <= 0) {
      progress.statsSummary.enemiesDefeated += 1;
      spawnParticles(effects, enemy.x, enemy.y, '#ffd166', 14, 65);
      spawnFloatingText(effects, enemy.x, enemy.y - 10, `${spec.name} Defeated!`, '#ffd166', 1.2);
      for (const lootId of spec.loot) {
        spawnLootDrop(effects, enemy.x, enemy.y, lootId, spec.isBoss ? 3 : 1);
      }
      if (spec.isBoss) {
        if (onLog) onLog('You defeated the Dread Angler Leviathan! Loot the Abyssal Vault chests!');
        enemy.respawnTimer = 180;
      } else {
        enemy.respawnTimer = 60;
      }
      continue;
    }

    if (enemy.hitFlash > 0) enemy.hitFlash -= dt;
    if (enemy.attackCooldown > 0) enemy.attackCooldown -= dt;

    const dToDiver = dist(enemy.x, enemy.y, diver.x, diver.y);
    // Ignore diver safely above water
    const diverTargetable = diver.y > SURFACE_Y + 6 && dToDiver < spec.aggroRange;

    // Only simulate full AI within active neighborhood (~520px) for speed
    if (dToDiver > 540) continue;

    if (enemy.type === 'puffer') {
      enemy.state = dToDiver < 48 && diver.inWater ? 'puffed' : 'patrol';
      enemy.stateTimer -= dt;
      if (enemy.stateTimer <= 0) {
        enemy.stateTimer = 2.0 + Math.random() * 2.0;
        enemy.vx = (Math.random() - 0.5) * spec.speed * 1.4;
        enemy.vy = (Math.random() - 0.5) * spec.speed * 0.8;
      }
      if (dToDiver < (enemy.state === 'puffed' ? 14 : 10) && diver.inWater) {
        const nx = (diver.x - enemy.x) / Math.max(1, dToDiver);
        const ny = (diver.y - enemy.y) / Math.max(1, dToDiver);
        damageDiver(diver, spec.damage, nx * 90, ny * 90, effects, sfx);
      }
    } else if (enemy.type === 'jelly') {
      enemy.stateTimer += dt;
      enemy.vx = Math.sin(enemy.stateTimer * 0.8) * 14;
      enemy.vy = Math.cos(enemy.stateTimer * 1.6) * spec.speed * 0.6;
      const shockActive = Math.sin(enemy.stateTimer * 2.2) > 0.72;
      enemy.state = shockActive ? 'shock' : 'patrol';
      if (shockActive && dToDiver < (spec.shockRadius || 24) && diver.inWater) {
        const nx = (diver.x - enemy.x) / Math.max(1, dToDiver);
        const ny = (diver.y - enemy.y) / Math.max(1, dToDiver);
        damageDiver(diver, spec.damage, nx * 85, ny * 85, effects, sfx);
      }
    } else {
      // Predator AI (Reef Shark, Barracuda, Tiger Shark, Angler Boss): Patrol -> Windup -> Lunge
      if (enemy.state === 'patrol') {
        enemy.stateTimer -= dt;
        if (enemy.stateTimer <= 0) {
          enemy.stateTimer = 2.0 + Math.random() * 2.2;
          const pullHomeX = (enemy.spawnX - enemy.x) * 0.08;
          const pullHomeY = (enemy.spawnY - enemy.y) * 0.08;
          enemy.vx = clamp((Math.random() - 0.5) * spec.speed * 1.4 + pullHomeX, -spec.speed, spec.speed);
          enemy.vy = clamp((Math.random() - 0.5) * spec.speed * 0.6 + pullHomeY, -spec.speed * 0.5, spec.speed * 0.5);
        }
        if (diverTargetable && enemy.attackCooldown <= 0) {
          enemy.state = 'windup';
          enemy.stateTimer = 0.45;
          enemy.vx *= 0.2;
          enemy.vy *= 0.2;
        }
      } else if (enemy.state === 'windup') {
        enemy.facing = diver.x >= enemy.x ? 1 : -1;
        enemy.stateTimer -= dt;
        if (enemy.stateTimer <= 0) {
          enemy.state = 'lunge';
          enemy.stateTimer = 0.55;
          const dx = diver.x - enemy.x;
          const dy = diver.y - enemy.y;
          const len = Math.hypot(dx, dy) || 1;
          const spd = spec.lungeSpeed || spec.speed * 1.75;
          enemy.vx = (dx / len) * spd;
          enemy.vy = (dy / len) * spd;
        }
      } else if (enemy.state === 'lunge') {
        enemy.stateTimer -= dt;
        if (dToDiver < spec.radius + 7 && diver.inWater) {
          const nx = (diver.x - enemy.x) / Math.max(1, dToDiver);
          const ny = (diver.y - enemy.y) / Math.max(1, dToDiver);
          damageDiver(diver, spec.damage, nx * 120, ny * 120, effects, sfx);
          enemy.state = 'patrol';
          enemy.attackCooldown = 1.4;
        } else if (enemy.stateTimer <= 0) {
          enemy.state = 'patrol';
          enemy.attackCooldown = 1.1;
          enemy.stateTimer = 1.0;
        }
      }

      if (dToDiver < spec.radius + 5 && diver.inWater && enemy.attackCooldown <= 0) {
        const nx = (diver.x - enemy.x) / Math.max(1, dToDiver);
        const ny = (diver.y - enemy.y) / Math.max(1, dToDiver);
        damageDiver(diver, spec.damage, nx * 100, ny * 100, effects, sfx);
        enemy.attackCooldown = 1.2;
      }
    }

    if (Math.abs(enemy.vx) > 4) {
      enemy.facing = enemy.vx >= 0 ? 1 : -1;
    }

    const col = moveEntityWithCollisions(world, enemy, enemy.vx * dt, enemy.vy * dt, spec.radius * 0.7, spec.radius * 0.6);
    if (col.hitX) enemy.vx *= -0.8;
    if (col.hitY) enemy.vy *= -0.8;

    if (enemy.y < SURFACE_Y + 14) {
      enemy.y = SURFACE_Y + 14;
      enemy.vy = Math.abs(enemy.vy);
    }
    enemy.x = clamp(enemy.x, 30, WORLD_WIDTH - 30);
    enemy.y = clamp(enemy.y, SURFACE_Y + 14, WORLD_HEIGHT - 24);
  }
}
