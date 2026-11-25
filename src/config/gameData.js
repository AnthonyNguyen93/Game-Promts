export const VIRTUAL_WIDTH = 480;
export const VIRTUAL_HEIGHT = 270;
export const TILE_SIZE = 16;

// Spacious 240 x 180 tile ocean (3840 x 2880 virtual pixels)
export const WORLD_COLS = 240;
export const WORLD_ROWS = 180;
export const WORLD_WIDTH = WORLD_COLS * TILE_SIZE;
export const WORLD_HEIGHT = WORLD_ROWS * TILE_SIZE;

// Waterline row: rows 0..15 are sky & surface island/pier; rows 16+ are underwater
export const SURFACE_ROW = 16;
export const SURFACE_Y = SURFACE_ROW * TILE_SIZE;
export const PIXELS_PER_METER = 10; // ~260m max depth

export const TILE = {
  AIR: 0,
  WATER: 1,
  SAND: 2,
  CORAL_ROCK: 3,
  DARK_STONE: 4,
  ABYSS_STONE: 5,
  WOOD_PIER: 6,
  SHIPWRECK: 7,
  KELP_ROOT: 8,
  VENT_ROCK: 9,
};

export const SOLID_TILES = new Set([
  TILE.SAND,
  TILE.CORAL_ROCK,
  TILE.DARK_STONE,
  TILE.ABYSS_STONE,
  TILE.WOOD_PIER,
  TILE.SHIPWRECK,
  TILE.VENT_ROCK,
]);

export const BIOMES = [
  {
    id: 'surface',
    name: 'Surface Haven',
    minDepth: -100,
    maxDepth: 0,
    topColor: '#2ec4e6',
    bottomColor: '#1997c7',
    ambientDarkness: 0,
    o2DrainMult: 0,
  },
  {
    id: 'reef',
    name: 'Sunlit Coral Reef',
    minDepth: 0,
    maxDepth: 75,
    topColor: '#1997c7',
    bottomColor: '#0e699c',
    ambientDarkness: 0.08,
    o2DrainMult: 1.0,
  },
  {
    id: 'kelp',
    name: 'Kelp & Shipwrecks',
    minDepth: 75,
    maxDepth: 145,
    topColor: '#0e699c',
    bottomColor: '#0a486e',
    ambientDarkness: 0.25,
    o2DrainMult: 1.25,
  },
  {
    id: 'twilight',
    name: 'Twilight Trenches',
    minDepth: 145,
    maxDepth: 215,
    topColor: '#0a486e',
    bottomColor: '#0a264d',
    ambientDarkness: 0.45,
    o2DrainMult: 1.55,
  },
  {
    id: 'abyss',
    name: 'Abyssal Vault',
    minDepth: 215,
    maxDepth: 999,
    topColor: '#0a264d',
    bottomColor: '#121030',
    ambientDarkness: 0.62,
    o2DrainMult: 1.85,
  },
];

export const RESOURCES = {
  driftwood: {
    id: 'driftwood',
    name: 'Driftwood',
    color: '#c98a4b',
    accent: '#8a5529',
    value: 6,
    weight: 1,
    sprite: 'res_wood',
    desc: 'Buoyant timber salvaged from reefs & piers.',
  },
  coral: {
    id: 'coral',
    name: 'Sun Coral',
    color: '#ff6f7d',
    accent: '#ffd166',
    value: 9,
    weight: 1,
    sprite: 'res_coral',
    desc: 'Hardened reef mineral used for base walls & frames.',
  },
  kelp: {
    id: 'kelp',
    name: 'Glow Kelp',
    color: '#4cd97b',
    accent: '#1d9756',
    value: 8,
    weight: 1,
    sprite: 'res_kelp',
    desc: 'Bioluminescent algae useful for filters & rations.',
  },
  scrap: {
    id: 'scrap',
    name: 'Copper Scrap',
    color: '#e07a48',
    accent: '#f6bd60',
    value: 14,
    weight: 2,
    sprite: 'res_scrap',
    desc: 'Salvaged metal plating for tanks and machines.',
  },
  iron: {
    id: 'iron',
    name: 'Iron Ore',
    color: '#9db4c7',
    accent: '#597086',
    value: 20,
    weight: 2,
    sprite: 'res_iron',
    desc: 'Dense metal mined from deep rock & ship hulls.',
  },
  pearl: {
    id: 'pearl',
    name: 'Ocean Pearl',
    color: '#f4f7ff',
    accent: '#9bd8ff',
    value: 35,
    weight: 1,
    sprite: 'res_pearl',
    desc: 'Lustrous pearl prized for optics and trading.',
  },
  crystal: {
    id: 'crystal',
    name: 'Abyss Crystal',
    color: '#6fffe9',
    accent: '#5bc0be',
    value: 52,
    weight: 2,
    sprite: 'res_crystal',
    desc: 'High-energy prism crystal from the Twilight & Abyss.',
  },
  gold: {
    id: 'gold',
    name: 'Sunken Gold',
    color: '#ffd644',
    accent: '#d48c19',
    value: 80,
    weight: 2,
    sprite: 'res_gold',
    desc: 'Ancient bullion guarded by deep-sea monsters.',
  },
  shark_tooth: {
    id: 'shark_tooth',
    name: 'Predator Fang',
    color: '#fff1e6',
    accent: '#cb4854',
    value: 45,
    weight: 1,
    sprite: 'res_fang',
    desc: 'Sharp trophy dropped by defeated sharks & monsters.',
  },
};

export const TREASURE_RELICS = [
  {
    id: 'brass_compass',
    name: 'Captain Compass',
    depthZone: 'Reef / Shipwreck',
    bonusText: '+10% Swim Speed',
    color: '#f7b249',
    sprite: 'relic_compass',
  },
  {
    id: 'sunken_amphora',
    name: 'Royal Amphora',
    depthZone: 'Kelp Forest',
    bonusText: '+15 Max HP',
    color: '#e57a44',
    sprite: 'relic_amphora',
  },
  {
    id: 'star_astrolabe',
    name: 'Tidal Astrolabe',
    depthZone: 'Shipwreck Hold',
    bonusText: '+18 Max Oxygen',
    color: '#5ecbff',
    sprite: 'relic_astrolabe',
  },
  {
    id: 'leviathan_crown',
    name: 'Abyssal Crown',
    depthZone: 'Abyssal Vault',
    bonusText: '+25% Harpoon Damage',
    color: '#ffd166',
    sprite: 'relic_crown',
  },
  {
    id: 'heart_of_deep',
    name: 'Heart of the Deep',
    depthZone: 'Angler Lair',
    bonusText: 'All Base Outputs +25%',
    color: '#ff5d8f',
    sprite: 'relic_heart',
  },
];

// Surface base plots positioned visually along the starter island & wooden pier
export const BASE_SLOTS = [
  {
    id: 'cabin',
    name: 'Dive Cabin',
    plotX: 1850,
    desc: 'Your ocean home. Restores full HP & Oxygen when near.',
    maxLevel: 3,
    levels: [
      {
        name: 'Timber Hut',
        cost: { driftwood: 4, coral: 2 },
        effect: 'Unlocks Rest & Full Heal on surface',
      },
      {
        name: 'Two-Story Sea House',
        cost: { driftwood: 8, scrap: 4, coral: 4 },
        effect: '+25 Max HP and cozy lantern light',
      },
      {
        name: 'Harbor Manor',
        cost: { iron: 6, gold: 2, pearl: 2, driftwood: 10 },
        effect: '+55 Max HP and faster passive recovery',
      },
    ],
  },
  {
    id: 'o2_station',
    name: 'Oxygen Station',
    plotX: 1940,
    desc: 'Compresses fresh air tanks and slows deep-water O2 drain.',
    maxLevel: 3,
    levels: [
      {
        name: 'Hand Air Pump',
        cost: { driftwood: 3, scrap: 2 },
        effect: '+25 Max Oxygen',
      },
      {
        name: 'Turbo Compressor',
        cost: { scrap: 6, iron: 4, kelp: 4 },
        effect: '+55 Max Oxygen & 15% slower O2 drain',
      },
      {
        name: 'Rebreather Plant',
        cost: { iron: 8, crystal: 4, pearl: 2 },
        effect: '+95 Max Oxygen & 30% slower O2 drain',
      },
    ],
  },
  {
    id: 'workshop',
    name: 'Gear Workshop',
    plotX: 2025,
    desc: 'Craft stronger harpoons, flippers, headlamps, and cargo packs.',
    maxLevel: 3,
    levels: [
      {
        name: 'Reef Workbench',
        cost: { driftwood: 4, coral: 3 },
        effect: 'Unlocks Tier 2 Gear Upgrades',
      },
      {
        name: 'Marine Forge',
        cost: { scrap: 6, iron: 5, shark_tooth: 2 },
        effect: 'Unlocks Tier 3 Gear & +15% Harpoon Damage',
      },
      {
        name: 'Abyss Foundry',
        cost: { iron: 8, crystal: 4, gold: 2 },
        effect: 'Unlocks Tier 4 Gear & +30% Harpoon Damage',
      },
    ],
  },
  {
    id: 'warehouse',
    name: 'Storage Vault',
    plotX: 1765,
    desc: 'Expands dive haul capacity and organizes salvaged treasures.',
    maxLevel: 3,
    levels: [
      {
        name: 'Dock Crate Rack',
        cost: { driftwood: 5, kelp: 2 },
        effect: '+10 Dive Bag Capacity',
      },
      {
        name: 'Reinforced Depot',
        cost: { driftwood: 8, scrap: 5, iron: 3 },
        effect: '+22 Dive Bag Capacity',
      },
      {
        name: 'Gilded Treasury',
        cost: { iron: 7, gold: 2, pearl: 3 },
        effect: '+38 Dive Bag Capacity & Relic Pedestal',
      },
    ],
  },
  {
    id: 'beacon',
    name: 'Sonar Beacon',
    plotX: 2110,
    desc: 'Scans deeper ocean trenches and highlights treasure chests.',
    maxLevel: 3,
    levels: [
      {
        name: 'Signal Buoy',
        cost: { scrap: 3, pearl: 1, driftwood: 3 },
        effect: 'Shows nearby Chests on Minimap',
      },
      {
        name: 'Sonar Array',
        cost: { iron: 5, crystal: 2, pearl: 2 },
        effect: 'Doubles Sonar range & reveals Sharks on Radar',
      },
      {
        name: 'Deep Eye Tower',
        cost: { crystal: 5, gold: 2, iron: 6 },
        effect: 'Reveals Abyssal Vault & all Chests in range',
      },
    ],
  },
  {
    id: 'kelp_farm',
    name: 'Bio-Kelp Planter',
    plotX: 2195,
    desc: 'Grows Glow Kelp & Oxygen Pods passively while you explore.',
    maxLevel: 3,
    levels: [
      {
        name: 'Floating Kelp Net',
        cost: { driftwood: 4, kelp: 5 },
        effect: 'Generates Glow Kelp every 20s',
      },
      {
        name: 'Tidal Nursery',
        cost: { coral: 6, kelp: 8, pearl: 1 },
        effect: 'Generates Kelp & occasional Pearls',
      },
      {
        name: 'Aqua Greenhouse',
        cost: { crystal: 3, iron: 4, kelp: 10 },
        effect: 'Fast Kelp, Pearl & auto-O2 Pod supply',
      },
    ],
  },
];

export const GEAR_UPGRADES = {
  harpoon: {
    id: 'harpoon',
    name: 'Harpoon Gun',
    desc: 'Deals damage to sharks & speeds up mining rock/chests.',
    tiers: [
      { name: 'Wooden Spear', damage: 18, range: 74, cooldown: 0.42, cost: null, workshopReq: 0 },
      { name: 'Coral Harpoon', damage: 30, range: 90, cooldown: 0.36, cost: { driftwood: 4, coral: 4, scrap: 2 }, workshopReq: 1 },
      { name: 'Steel Pneumatic', damage: 46, range: 112, cooldown: 0.30, cost: { scrap: 6, iron: 6, shark_tooth: 2 }, workshopReq: 2 },
      { name: 'Abyssal Rail-Lance', damage: 72, range: 136, cooldown: 0.24, cost: { iron: 8, crystal: 5, gold: 2, shark_tooth: 4 }, workshopReq: 3 },
    ],
  },
  tank: {
    id: 'tank',
    name: 'Oxygen Tank',
    desc: 'Extends breath duration for deep-sea expeditions.',
    tiers: [
      { name: 'Starter Scuba', maxO2: 100, cost: null, workshopReq: 0 },
      { name: 'Twin Reef Tank', maxO2: 145, cost: { scrap: 4, kelp: 4 }, workshopReq: 1 },
      { name: 'Pressurized Alloy', maxO2: 200, cost: { scrap: 6, iron: 6, pearl: 2 }, workshopReq: 2 },
      { name: 'Abyss Rebreather', maxO2: 270, cost: { iron: 8, crystal: 5, pearl: 3 }, workshopReq: 3 },
    ],
  },
  flippers: {
    id: 'flippers',
    name: 'Swim Flippers',
    desc: 'Increases underwater swim speed & dash agility.',
    tiers: [
      { name: 'Rubber Fins', speed: 88, cost: null, workshopReq: 0 },
      { name: 'Kelp-Weave Fins', speed: 106, cost: { kelp: 5, coral: 3 }, workshopReq: 1 },
      { name: 'Hydro-Jet Fins', speed: 126, cost: { scrap: 5, iron: 4, shark_tooth: 2 }, workshopReq: 2 },
      { name: 'Abyssal Thrusters', speed: 148, cost: { crystal: 4, iron: 6, gold: 2 }, workshopReq: 3 },
    ],
  },
  bag: {
    id: 'bag',
    name: 'Dive Cargo Pack',
    desc: 'Allows hauling more materials & treasure in a single dive.',
    tiers: [
      { name: 'Canvas Satchel', capacity: 18, cost: null, workshopReq: 0 },
      { name: 'Reinforced Pack', capacity: 30, cost: { driftwood: 4, kelp: 4, coral: 3 }, workshopReq: 1 },
      { name: 'Salvage Crate Harness', capacity: 45, cost: { scrap: 6, iron: 5 }, workshopReq: 2 },
      { name: 'Deep Hauler Frame', capacity: 68, cost: { iron: 8, crystal: 4, gold: 1 }, workshopReq: 3 },
    ],
  },
  lamp: {
    id: 'lamp',
    name: 'Headlamp',
    desc: 'Cuts through darkness in deep trenches and caverns.',
    tiers: [
      { name: 'Pocket Torch', radius: 95, cost: null, workshopReq: 0 },
      { name: 'Pearl Floodlight', radius: 145, cost: { scrap: 3, pearl: 2 }, workshopReq: 1 },
      { name: 'Prism Abyss Beam', radius: 210, cost: { crystal: 4, pearl: 3, iron: 4 }, workshopReq: 2 },
    ],
  },
};

export const ENEMY_TYPES = {
  puffer: {
    id: 'puffer',
    name: 'Spiny Puffer',
    hp: 36,
    damage: 11,
    speed: 38,
    radius: 7,
    aggroRange: 64,
    loot: ['coral', 'kelp'],
    xpScore: 20,
    minDepth: 10,
    maxDepth: 95,
  },
  reef_shark: {
    id: 'reef_shark',
    name: 'Reef Shark',
    hp: 80,
    damage: 18,
    speed: 78,
    lungeSpeed: 146,
    radius: 11,
    aggroRange: 135,
    loot: ['shark_tooth', 'scrap'],
    xpScore: 55,
    minDepth: 22,
    maxDepth: 120,
  },
  barracuda: {
    id: 'barracuda',
    name: 'Silver Barracuda',
    hp: 65,
    damage: 16,
    speed: 98,
    lungeSpeed: 175,
    radius: 9,
    aggroRange: 155,
    loot: ['iron', 'pearl'],
    xpScore: 65,
    minDepth: 55,
    maxDepth: 165,
  },
  jelly: {
    id: 'jelly',
    name: 'Volt Jellyfish',
    hp: 58,
    damage: 20,
    speed: 32,
    radius: 9,
    aggroRange: 95,
    shockRadius: 24,
    loot: ['crystal', 'kelp'],
    xpScore: 70,
    minDepth: 90,
    maxDepth: 230,
  },
  tiger_shark: {
    id: 'tiger_shark',
    name: 'Abyssal Tiger Shark',
    hp: 155,
    damage: 28,
    speed: 88,
    lungeSpeed: 168,
    radius: 14,
    aggroRange: 175,
    loot: ['shark_tooth', 'crystal', 'gold'],
    xpScore: 130,
    minDepth: 130,
    maxDepth: 255,
  },
  angler_boss: {
    id: 'angler_boss',
    name: 'Dread Angler Leviathan',
    hp: 340,
    damage: 36,
    speed: 74,
    lungeSpeed: 145,
    radius: 17,
    aggroRange: 210,
    loot: ['gold', 'crystal', 'shark_tooth', 'pearl'],
    xpScore: 400,
    minDepth: 215,
    maxDepth: 270,
    isBoss: true,
  },
};
