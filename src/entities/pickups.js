import { RESOURCES, SURFACE_Y } from '../config/gameData.js';
import { dist } from '../core/math.js';
import { addToDiveBag } from '../core/state.js';

export function createEffectsState() {
  return {
    pickups: [],
    bubbles: [],
    particles: [],
    floatingTexts: [],
  };
}

export function spawnFloatingText(effects, x, y, text, color = '#ffffff', duration = 1.1) {
  effects.floatingTexts.push({
    x,
    y,
    vy: -18,
    text,
    color,
    life: duration,
    maxLife: duration,
  });
}

export function spawnParticles(effects, x, y, color, count = 6, speed = 40) {
  for (let i = 0; i < count; i++) {
    const angle = (Math.PI * 2 * i) / count + Math.random() * 0.6;
    const mag = speed * (0.4 + Math.random() * 0.7);
    effects.particles.push({
      x,
      y,
      vx: Math.cos(angle) * mag,
      vy: Math.sin(angle) * mag,
      size: Math.random() < 0.4 ? 2 : 1,
      color,
      life: 0.35 + Math.random() * 0.3,
      maxLife: 0.65,
    });
  }
}

export function spawnBubble(effects, x, y, o2Value = 18, radius = 3) {
  effects.bubbles.push({
    x,
    y,
    vy: -22 - Math.random() * 14,
    phase: Math.random() * Math.PI * 2,
    o2Value,
    radius,
  });
}

export function spawnLootDrop(effects, x, y, resourceId, amount = 1) {
  const res = RESOURCES[resourceId];
  if (!res) return;
  for (let i = 0; i < amount; i++) {
    const angle = -Math.PI / 2 + (Math.random() - 0.5) * 1.4;
    const speed = 28 + Math.random() * 24;
    effects.pickups.push({
      resourceId,
      x,
      y,
      vx: Math.cos(angle) * speed,
      vy: Math.sin(angle) * speed,
      life: 45,
      bobPhase: Math.random() * Math.PI * 2,
    });
  }
}

export function updateEffects(effects, diver, progress, dt, sfx, onLog) {
  // Update pickups (magnetized lightly when diver is nearby)
  for (let i = effects.pickups.length - 1; i >= 0; i--) {
    const p = effects.pickups[i];
    p.life -= dt;
    p.bobPhase += dt * 4;
    p.vx *= 0.92;
    p.vy = p.vy * 0.92 + Math.sin(p.bobPhase) * 4 * dt;

    const d = dist(p.x, p.y, diver.x, diver.y);
    if (d < 46) {
      const pull = (46 - d) * 3.8;
      const nx = (diver.x - p.x) / Math.max(1, d);
      const ny = (diver.y - p.y) / Math.max(1, d);
      p.x += nx * pull * dt;
      p.y += ny * pull * dt;
    }

    p.x += p.vx * dt;
    p.y += p.vy * dt;
    if (p.y < SURFACE_Y + 6) p.y = SURFACE_Y + 6;

    if (d < 13) {
      const added = addToDiveBag(progress, p.resourceId, 1);
      const res = RESOURCES[p.resourceId];
      if (added > 0) {
        sfx.pickup();
        spawnFloatingText(effects, p.x, p.y - 6, `+1 ${res.name}`, res.color, 1.0);
        effects.pickups.splice(i, 1);
        continue;
      } else if (Math.random() < 0.08) {
        spawnFloatingText(effects, diver.x, diver.y - 14, 'Bag Full! Surface!', '#ff6b6b', 1.1);
        if (onLog) onLog('Dive bag is full! Swim to the surface pier to store your haul.');
      }
    }

    if (p.life <= 0) {
      effects.pickups.splice(i, 1);
    }
  }

  // Update rising air bubbles
  for (let i = effects.bubbles.length - 1; i >= 0; i--) {
    const b = effects.bubbles[i];
    b.phase += dt * 5;
    b.y += b.vy * dt;
    b.x += Math.sin(b.phase) * 8 * dt;

    if (b.y <= SURFACE_Y + 2) {
      effects.bubbles.splice(i, 1);
      continue;
    }

    if (dist(b.x, b.y, diver.x, diver.y) < 12 + b.radius) {
      diver.o2 = Math.min(diver.maxO2, diver.o2 + b.o2Value);
      sfx.bubble();
      spawnFloatingText(effects, diver.x, diver.y - 10, `+${b.o2Value} O2`, '#72efdd', 0.9);
      effects.bubbles.splice(i, 1);
    }
  }

  // Update particles
  for (let i = effects.particles.length - 1; i >= 0; i--) {
    const pt = effects.particles[i];
    pt.life -= dt;
    pt.x += pt.vx * dt;
    pt.y += pt.vy * dt;
    pt.vx *= 0.92;
    pt.vy *= 0.92;
    if (pt.life <= 0) effects.particles.splice(i, 1);
  }

  // Update floating texts
  for (let i = effects.floatingTexts.length - 1; i >= 0; i--) {
    const ft = effects.floatingTexts[i];
    ft.life -= dt;
    ft.y += ft.vy * dt;
    if (ft.life <= 0) effects.floatingTexts.splice(i, 1);
  }
}
