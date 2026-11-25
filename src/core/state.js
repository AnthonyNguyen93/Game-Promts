import {
  BASE_SLOTS,
  BIOMES,
  GEAR_UPGRADES,
  PIXELS_PER_METER,
  RESOURCES,
  SURFACE_Y,
  TREASURE_RELICS,
} from '../config/gameData.js';

export const SAVE_STORAGE_KEY = 'abyss_haven_save_v1';

export function createEmptyInventory() {
  const inv = {};
  for (const key of Object.keys(RESOURCES)) {
    inv[key] = 0;
  }
  return inv;
}

export function createInitialProgress(seed = 20261125) {
  return {
    version: 1,
    seed,
    storage: createEmptyInventory(),
    diveBag: createEmptyInventory(),
    pendingRelics: [],
    relics: [],
    buildings: {
      cabin: 0,
      o2_station: 0,
      workshop: 0,
      warehouse: 0,
      beacon: 0,
      kelp_farm: 0,
    },
    gear: {
      harpoon: 0,
      tank: 0,
      flippers: 0,
      bag: 0,
      lamp: 0,
    },
    statsSummary: {
      divesCompleted: 0,
      maxDepthMeters: 0,
      enemiesDefeated: 0,
      chestsOpened: 0,
      totalValueHaul: 0,
    },
    kelpFarmTimer: 0,
    sonarTimer: 0,
    sonarCooldown: 0,
  };
}

export function computePlayerStats(progress) {
  const b = progress.buildings;
  const g = progress.gear;
  const relicSet = new Set(progress.relics || []);

  const harpoonTier = GEAR_UPGRADES.harpoon.tiers[g.harpoon] || GEAR_UPGRADES.harpoon.tiers[0];
  const tankTier = GEAR_UPGRADES.tank.tiers[g.tank] || GEAR_UPGRADES.tank.tiers[0];
  const flippersTier = GEAR_UPGRADES.flippers.tiers[g.flippers] || GEAR_UPGRADES.flippers.tiers[0];
  const bagTier = GEAR_UPGRADES.bag.tiers[g.bag] || GEAR_UPGRADES.bag.tiers[0];
  const lampTier = GEAR_UPGRADES.lamp.tiers[g.lamp] || GEAR_UPGRADES.lamp.tiers[0];

  const cabinHpBonus = [0, 0, 25, 55][b.cabin] || 0;
  const relicHpBonus = relicSet.has('sunken_amphora') ? 15 : 0;
  const maxHp = 100 + cabinHpBonus + relicHpBonus;

  const o2StationBonus = [0, 25, 55, 95][b.o2_station] || 0;
  const relicO2Bonus = relicSet.has('star_astrolabe') ? 18 : 0;
  const maxO2 = tankTier.maxO2 + o2StationBonus + relicO2Bonus;

  const o2DrainReduction = [0, 0, 0.15, 0.3][b.o2_station] || 0;
  const o2DrainScale = Math.max(0.5, 1 - o2DrainReduction);

  const workshopDmgMult = [1, 1, 1.15, 1.3][b.workshop] || 1;
  const relicDmgMult = relicSet.has('leviathan_crown') ? 1.25 : 1;
  const harpoonDamage = Math.round(harpoonTier.damage * workshopDmgMult * relicDmgMult);

  const swimSpeed = Math.round(flippersTier.speed * (relicSet.has('brass_compass') ? 1.1 : 1));
  const warehouseBonus = [0, 10, 22, 38][b.warehouse] || 0;
  const bagCapacity = bagTier.capacity + warehouseBonus;

  const beaconLevel = b.beacon || 0;
  const radarRadius = [0, 260, 520, 960][beaconLevel] || 0;

  return {
    maxHp,
    maxO2,
    o2DrainScale,
    harpoonDamage,
    harpoonRange: harpoonTier.range,
    harpoonCooldown: harpoonTier.cooldown,
    swimSpeed,
    bagCapacity,
    lampRadius: lampTier.radius,
    workshopLevel: b.workshop || 0,
    beaconLevel,
    radarRadius,
    kelpFarmLevel: b.kelp_farm || 0,
    baseOutputMult: relicSet.has('heart_of_deep') ? 1.25 : 1,
  };
}

export function getDiveBagWeight(diveBag) {
  let total = 0;
  for (const [id, count] of Object.entries(diveBag)) {
    if (count > 0 && RESOURCES[id]) {
      total += count * RESOURCES[id].weight;
    }
  }
  return total;
}

export function getTotalResourceCount(inv) {
  let total = 0;
  for (const count of Object.values(inv)) {
    total += count || 0;
  }
  return total;
}

export function addToDiveBag(progress, resourceId, amount = 1) {
  const res = RESOURCES[resourceId];
  if (!res || amount <= 0) return 0;

  const stats = computePlayerStats(progress);
  let currentWeight = getDiveBagWeight(progress.diveBag);
  let added = 0;

  for (let i = 0; i < amount; i++) {
    if (currentWeight + res.weight <= stats.bagCapacity) {
      progress.diveBag[resourceId] = (progress.diveBag[resourceId] || 0) + 1;
      currentWeight += res.weight;
      added++;
    }
  }
  return added;
}

export function bankDiveBag(progress) {
  let movedItems = 0;
  let movedValue = 0;

  for (const [id, count] of Object.entries(progress.diveBag)) {
    if (count > 0) {
      progress.storage[id] = (progress.storage[id] || 0) + count;
      progress.diveBag[id] = 0;
      movedItems += count;
      movedValue += count * (RESOURCES[id]?.value || 0);
    }
  }

  const newRelics = [];
  if (progress.pendingRelics && progress.pendingRelics.length > 0) {
    for (const relicId of progress.pendingRelics) {
      if (!progress.relics.includes(relicId)) {
        progress.relics.push(relicId);
        newRelics.push(relicId);
      }
    }
    progress.pendingRelics = [];
  }

  if (movedItems > 0 || newRelics.length > 0) {
    progress.statsSummary.divesCompleted += 1;
    progress.statsSummary.totalValueHaul += movedValue;
  }

  return { movedItems, movedValue, newRelics };
}

export function applyRescuePenalty(progress) {
  // On emergency rescue (0 O2 or 0 HP), lose ~35% of unbanked dive cargo (keep base & built upgrades safe)
  let lostCount = 0;
  for (const [id, count] of Object.entries(progress.diveBag)) {
    if (count > 0) {
      const keep = Math.floor(count * 0.65);
      lostCount += count - keep;
      progress.diveBag[id] = keep;
    }
  }
  const salvaged = bankDiveBag(progress);
  return { lostCount, keptItems: salvaged.movedItems };
}

export function canAfford(storage, cost) {
  if (!cost) return true;
  for (const [id, req] of Object.entries(cost)) {
    if ((storage[id] || 0) < req) return false;
  }
  return true;
}

export function spendResources(storage, cost) {
  if (!canAfford(storage, cost)) return false;
  for (const [id, req] of Object.entries(cost || {})) {
    storage[id] = (storage[id] || 0) - req;
  }
  return true;
}

export function buildOrUpgradeStructure(progress, slotId) {
  const slot = BASE_SLOTS.find((s) => s.id === slotId);
  if (!slot) return { ok: false, reason: 'Unknown building' };

  const currentLevel = progress.buildings[slotId] || 0;
  if (currentLevel >= slot.maxLevel) {
    return { ok: false, reason: 'Already at max level' };
  }

  const nextSpec = slot.levels[currentLevel];
  if (!canAfford(progress.storage, nextSpec.cost)) {
    return { ok: false, reason: 'Not enough materials' };
  }

  spendResources(progress.storage, nextSpec.cost);
  progress.buildings[slotId] = currentLevel + 1;
  return { ok: true, newLevel: currentLevel + 1, spec: nextSpec };
}

export function upgradeGearItem(progress, gearId) {
  const gearDef = GEAR_UPGRADES[gearId];
  if (!gearDef) return { ok: false, reason: 'Unknown gear' };

  const currentTier = progress.gear[gearId] || 0;
  const nextTier = currentTier + 1;
  if (nextTier >= gearDef.tiers.length) {
    return { ok: false, reason: 'Already at max tier' };
  }

  const nextSpec = gearDef.tiers[nextTier];
  const workshopLvl = progress.buildings.workshop || 0;
  if (workshopLvl < (nextSpec.workshopReq || 0)) {
    return { ok: false, reason: `Requires Gear Workshop Lv.${nextSpec.workshopReq}` };
  }
  if (!canAfford(progress.storage, nextSpec.cost)) {
    return { ok: false, reason: 'Not enough materials' };
  }

  spendResources(progress.storage, nextSpec.cost);
  progress.gear[gearId] = nextTier;
  return { ok: true, newTier: nextTier, spec: nextSpec };
}

export function getDepthMeters(y) {
  if (y <= SURFACE_Y) return 0;
  return Math.floor((y - SURFACE_Y) / PIXELS_PER_METER);
}

export function getBiomeAtDepth(depthMeters) {
  for (const biome of BIOMES) {
    if (depthMeters >= biome.minDepth && depthMeters < biome.maxDepth) {
      return biome;
    }
  }
  return BIOMES[BIOMES.length - 1];
}

export function getRelicInfo(relicId) {
  return TREASURE_RELICS.find((r) => r.id === relicId) || null;
}

export function serializeProgress(progress, worldSnapshot) {
  return JSON.stringify({
    progress,
    worldSnapshot,
    savedAt: Date.now(),
  });
}

export function deserializeSave(rawJson) {
  if (!rawJson) return null;
  try {
    const parsed = JSON.parse(rawJson);
    if (!parsed || !parsed.progress || parsed.progress.version !== 1) return null;
    const base = createInitialProgress(parsed.progress.seed || 20261125);
    const merged = {
      ...base,
      ...parsed.progress,
      storage: { ...base.storage, ...(parsed.progress.storage || {}) },
      diveBag: { ...base.diveBag, ...(parsed.progress.diveBag || {}) },
      buildings: { ...base.buildings, ...(parsed.progress.buildings || {}) },
      gear: { ...base.gear, ...(parsed.progress.gear || {}) },
      statsSummary: { ...base.statsSummary, ...(parsed.progress.statsSummary || {}) },
      relics: Array.isArray(parsed.progress.relics) ? parsed.progress.relics : [],
      pendingRelics: Array.isArray(parsed.progress.pendingRelics) ? parsed.progress.pendingRelics : [],
    };
    return {
      progress: merged,
      worldSnapshot: parsed.worldSnapshot || null,
    };
  } catch {
    return null;
  }
}
