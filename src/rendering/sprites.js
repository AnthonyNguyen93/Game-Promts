/**
 * Crisp 16-bit pixel-art sprite matrices pre-baked onto offscreen canvases.
 * Every sprite uses dark navy outlines (#0c1628) and high-contrast highlights
 * so entities pop cleanly against every ocean depth gradient.
 */

export const PALETTES = {
  // Diver suit (warm bright diving yellow-orange + cyan visor)
  diver: {
    '.': null,
    o: '#0c1628', // outline
    y: '#ffb703', // suit primary
    Y: '#ffd166', // suit highlight
    d: '#e07a16', // suit shade
    c: '#72efdd', // visor glass
    C: '#e0fbfc', // visor shine
    g: '#8d99ae', // tank silver
    G: '#edf2f4', // tank shine
    b: '#2b2d42', // belt / boots
    f: '#fb5607', // bright flippers
  },
  reef_shark: {
    '.': null,
    o: '#0b132b',
    s: '#4f6d8f', // dorsal steel-blue
    S: '#7b9ec4', // top highlight
    d: '#354f6c', // fin shadow
    w: '#eef4ff', // belly white
    e: '#ffbe0b', // eye
    r: '#e63946', // gill/mouth accent
    t: '#ffffff', // teeth
  },
  tiger_shark: {
    '.': null,
    o: '#090d1c',
    s: '#463f57', // dark slate purple
    S: '#6c6382',
    d: '#282336', // tiger stripe / shadow
    w: '#d9d7e8',
    e: '#ff4d6d', // glowing red-pink eye
    r: '#c9184a',
    t: '#ffffff',
  },
  barracuda: {
    '.': null,
    o: '#0b182e',
    s: '#73b3c9',
    S: '#c2f0fc',
    d: '#3a6e85',
    w: '#f1fbff',
    e: '#ffd166',
    t: '#ffffff',
  },
  puffer: {
    '.': null,
    o: '#1a1423',
    y: '#f9c74f',
    Y: '#fff3b0',
    d: '#f8961e',
    w: '#fefae0',
    k: '#000000',
  },
  jelly: {
    '.': null,
    o: '#180c33',
    p: '#e040fb',
    P: '#f8bbd0',
    c: '#4cc9f0',
    C: '#bdf3ff',
  },
  angler: {
    '.': null,
    o: '#080714',
    s: '#48265c',
    S: '#754194',
    d: '#261133',
    e: '#ff2a6d',
    r: '#c9184a',
    t: '#fff8d6',
    l: '#ffe66d', // glowing lure
    L: '#ffffff',
  },
  fish: {
    '.': null,
    o: '#0d1b2a',
    a: '#ff7b54',
    b: '#ffd56b',
    c: '#48cae4',
    w: '#ffffff',
  },
  chest: {
    '.': null,
    o: '#12101a',
    w: '#9e6234',
    W: '#c98a4b',
    d: '#6e3f1d',
    i: '#8d99ae',
    I: '#dfe7f2',
    g: '#ffd166',
    G: '#fff3b0',
    s: '#6fffe9',
  },
  resource: {
    '.': null,
    o: '#0c1628',
    w: '#b8763e',
    W: '#e2a367',
    c: '#ff5d73',
    C: '#ff9ebb',
    k: '#2ec46d',
    K: '#7ef2a6',
    s: '#e07a48',
    S: '#f9c784',
    i: '#8fa6ba',
    I: '#dbe8f5',
    p: '#d8f3ff',
    P: '#ffffff',
    y: '#48cae4',
    Y: '#b8f2ff',
    g: '#ffb703',
    G: '#fff3b0',
    r: '#e63946',
  },
};

export const SPRITES = {
  diver_0: {
    palette: 'diver',
    rows: [
      '....oooooo......',
      '...oCCCCCCo.....',
      '..oCCccccCCo....',
      '..oCCccccCCo....',
      '...oYYYYYYo.....',
      '.ggoyyyyyyo.....',
      'oGGoyyyyyyoooo..',
      'oGGoyyyyyyobbyo.',
      'oGGoddddddooo...',
      '.ggoddddddo.....',
      '...obbbbbo......',
      '..offo..offo....',
      '.offo....offo...',
      '.ooo......ooo...',
    ],
  },
  diver_1: {
    palette: 'diver',
    rows: [
      '....oooooo......',
      '...oCCCCCCo.....',
      '..oCCccccCCo....',
      '..oCCccccCCo....',
      '...oYYYYYYo.....',
      '.ggoyyyyyyo.....',
      'oGGoyyyyyyoooo..',
      'oGGoyyyyyyobbyo.',
      'oGGoddddddooo...',
      '.ggoddddddo.....',
      '...obbbbbo......',
      '...offo.offo....',
      '..offo...offo...',
      '..ooo.....ooo...',
    ],
  },
  reef_shark_0: {
    palette: 'reef_shark',
    rows: [
      '..........ooo........',
      '.........osSSo.......',
      '........osSSsso......',
      '.oo....osSSSSssoo....',
      'oSso..osSSSSSSSSsooo.',
      'oSSsoosSSSSSSSsseSSso',
      '.oSSssSSSSSSSSssSSSso',
      '..oSSwwwwwwwwwwrtttto',
      '.oSSswwwwwwwwwwroooo.',
      'oSSo...oSSddSSo......',
      'ooo.....odddo........',
      '.........ooo.........',
    ],
  },
  reef_shark_1: {
    palette: 'reef_shark',
    rows: [
      '..........ooo........',
      '.........osSSo.......',
      '........osSSsso......',
      'oo.....osSSSSssoo....',
      'oSso..osSSSSSSSSsooo.',
      '.oSSsosSSSSSSSsseSSso',
      '..oSSsSSSSSSSSssSSSso',
      '..oSSwwwwwwwwwwrtttto',
      '.oSSswwwwwwwwwwroooo.',
      'ooo....oSSddSSo......',
      '........odddo........',
      '.........ooo.........',
    ],
  },
  tiger_shark_0: {
    palette: 'tiger_shark',
    rows: [
      '............ooo..........',
      '...........osSSo.........',
      '..........osSdsSo........',
      '.oo......osSSdSSssoo.....',
      'oSso....osSSdSSdSSSsooo..',
      'oSSso..osSSSdSSdSSSseSSo.',
      '.oSSsoosSSSSdSSdSSSSsSSSo',
      '..oSSswwwwwwwwwwwwwwrttto',
      '.oSSsswwwwwwwwwwwwwwrooo.',
      'oSSo....oSSdddSSSo.......',
      'ooo.......oddddo.........',
      '...........oooo..........',
    ],
  },
  barracuda_0: {
    palette: 'barracuda',
    rows: [
      '.......ooo...........',
      '.oo...oSSso..........',
      'oSsoooSSSSSSooooooo..',
      '.oSSSSSSSSSSsSSSeSSo.',
      '.oSwwwwwwwwwwwwttto..',
      'oSsoooSdddSSooooooo..',
      'ooo....ooo...........',
    ],
  },
  puffer_0: {
    palette: 'puffer',
    rows: [
      '....oooooo....',
      '..ooYYYYYYoo..',
      '.oYYYYyyyyYYo.',
      'oYYykYyyyyyYYo',
      'oYYkkYyyyyyYdo',
      'oYYYYywwwyyddo',
      '.oYYYwwwwwddo.',
      '..ooddddddoo..',
      '....oooooo....',
    ],
  },
  puffer_1: {
    palette: 'puffer',
    rows: [
      '.o....oo....o.',
      '..ooYYYYYYoo..',
      'o.oYYyyyyYYo.o',
      '.oYYykYyyyyYo.',
      'oYYkkYyyyyyYdo',
      '.oYYywwwyyyddo',
      'o.oYwwwwwyddo.',
      '..ooddddddood.',
      '.o....oo....o.',
    ],
  },
  jelly_0: {
    palette: 'jelly',
    rows: [
      '...oooooo...',
      '..oPPPPPPo..',
      '.oPPppppPPo.',
      'oPPpCCCCpPPo',
      'oPppCCCCppPo',
      '.oooooooooo.',
      '..oc.oo.co..',
      '.oc..oc..co.',
      '.o...co...o.',
      '....oc......',
    ],
  },
  jelly_1: {
    palette: 'jelly',
    rows: [
      '...oooooo...',
      '..oPPPPPPo..',
      '.oPPppppPPo.',
      'oPPpCCCCpPPo',
      'oPppCCCCppPo',
      '.oooooooooo.',
      '..co.oo.oc..',
      '..o..co..o..',
      '.co..o...co.',
      '.....o......',
    ],
  },
  angler_boss: {
    palette: 'angler',
    rows: [
      '................oooooLoo...',
      '...............o....olLLo..',
      '..............o......oooo..',
      '.........oooooo............',
      '..oo....oSSSSSSoooo........',
      '.oSso..oSSSSSSSSSSSooo.....',
      'oSSSsooSSSSSSsSSSSSeSSo....',
      '.oSSSSSSSSSSSsSSSSsSSSto...',
      '..oSSddddddddsSSSrttttoo...',
      '..oSSdddddddddSSroooo......',
      '.oSSo...oSSdddSSrtttto.....',
      'ooo......odddddooooooo.....',
      '..........ooooo............',
    ],
  },
  fish_0: {
    palette: 'fish',
    rows: [
      '..oooo..',
      'ooaaawao',
      'oaaaaao.',
      'ooaaaao.',
      '..oooo..',
    ],
  },
  fish_1: {
    palette: 'fish',
    rows: [
      '..oooo..',
      'oobbbwbo',
      'obbbbbo.',
      'oobbbbo.',
      '..oooo..',
    ],
  },
  fish_2: {
    palette: 'fish',
    rows: [
      '..oooo..',
      'oocccwco',
      'occccco.',
      'oocccco.',
      '..oooo..',
    ],
  },
  chest_wood: {
    palette: 'chest',
    rows: [
      '..oooooooooo..',
      '.oWWWWWWWWWWo.',
      'oWWggggggggWWo',
      'owwwwwggwwwwwo',
      'oooooooooooooo',
      'owwddwggwddwwo',
      'owwwwddddwwwwo',
      'oddddddddddddo',
      '.oooooooooooo.',
    ],
  },
  chest_iron: {
    palette: 'chest',
    rows: [
      '..oooooooooo..',
      '.oIIIIIIIIIIo.',
      'oIIggggggggIIo',
      'oiiiiiggiiiiio',
      'oooooooooooooo',
      'oiissiggissiio',
      'oiiiiiiiiiiiio',
      'oiiiiiiiiiiiio',
      '.oooooooooooo.',
    ],
  },
  chest_gold: {
    palette: 'chest',
    rows: [
      '..oooooooooo..',
      '.oGGGGGGGGGGoo',
      'oGGssssssssGGo',
      'ogggggssgggggo',
      'oooooooooooooo',
      'ogggssssssgggo',
      'oggggggggggggo',
      'oddddddddddddo',
      '.oooooooooooo.',
    ],
  },
  chest_open: {
    palette: 'chest',
    rows: [
      '..oooooooooo..',
      '.oGGGGGGGGGGoo',
      '.oiiiiiiiiiiio',
      'oooooooooooooo',
      'owwwwddddwwwwo',
      'oddddddddddddo',
      '.oooooooooooo.',
    ],
  },
  res_wood: {
    palette: 'resource',
    rows: [
      '....oooooo..',
      '..ooWWWWWWo.',
      '.oWWwwwwWWwo',
      'oWWwwwwwwwo.',
      '.ooooooooo..',
    ],
  },
  res_coral: {
    palette: 'resource',
    rows: [
      '..oo....oo..',
      '.oCCo..oCCo.',
      '.oCCo..oCCo.',
      '..oCooooCo..',
      '..oCCCCCCo..',
      '...occcco...',
      '...oooooo...',
    ],
  },
  res_kelp: {
    palette: 'resource',
    rows: [
      '...ooo..oo..',
      '..oKKo.oKKo.',
      '.oKKko.oKKo.',
      '..okkoooko..',
      '..oKKkkkko..',
      '...okkkko...',
      '...oooooo...',
    ],
  },
  res_scrap: {
    palette: 'resource',
    rows: [
      '..oooooooo..',
      '.oSSSSSSSSo.',
      '.oSSssssSSo.',
      'oSSsPssPssSo',
      'oSSsssssssSo',
      '.oooooooooo.',
    ],
  },
  res_iron: {
    palette: 'resource',
    rows: [
      '...oooooo...',
      '..oIIIIIIo..',
      '.oIIiiiiIIo.',
      '.oIiiIIiiiIo',
      '..oiiiiiiio.',
      '...ooooooo..',
    ],
  },
  res_pearl: {
    palette: 'resource',
    rows: [
      '...oooooo...',
      '..oPPPPPPo..',
      '.oPPppppPPo.',
      '.oPpppppppPo',
      '..opppppppo.',
      '...ooooooo..',
    ],
  },
  res_crystal: {
    palette: 'resource',
    rows: [
      '....oooo....',
      '...oYYYYo...',
      '..oYYyyYYo..',
      '..oYyyyyYo..',
      '..oYyyyyYo..',
      '...oyyyyo...',
      '....oooo....',
    ],
  },
  res_gold: {
    palette: 'resource',
    rows: [
      '..oooooooo..',
      '.oGGGGGGGGoo',
      'oGGggggggGGo',
      'oggggggggggo',
      '.oooooooooo.',
    ],
  },
  res_fang: {
    palette: 'resource',
    rows: [
      '...ooooo....',
      '..oPPPPPo...',
      '..oPppPPo...',
      '...oPppPo...',
      '...orrrro...',
      '....oooo....',
    ],
  },
  relic_compass: {
    palette: 'chest',
    rows: [
      '....oooo....',
      '...oGGGGoo..',
      '..oGGssGGGo.',
      '..oGsGGsGGo.',
      '..oGGGGGGGo.',
      '...ogggggo..',
      '....ooooo...',
    ],
  },
  relic_amphora: {
    palette: 'resource',
    rows: [
      '...oooooo...',
      '..oSSSSSSo..',
      '...oSSSSo...',
      '..oSSssSSo..',
      '.oSSssssSSo.',
      '..oSssssSo..',
      '...oooooo...',
    ],
  },
  relic_astrolabe: {
    palette: 'resource',
    rows: [
      '...oooooo...',
      '..oYYYYYYo..',
      '.oYYoYYoYYo.',
      '.oYYYYYYYYo.',
      '.oYYoYYoYYo.',
      '..oYYYYYYo..',
      '...oooooo...',
    ],
  },
  relic_crown: {
    palette: 'chest',
    rows: [
      '.o..o..o..o.',
      'oGo.oGo.oGoo',
      'oGGoGGGoGGGo',
      'oGssGGssGGGo',
      'oggggggggggo',
      '.oooooooooo.',
    ],
  },
  relic_heart: {
    palette: 'resource',
    rows: [
      '.ooo....ooo.',
      'oCCCo..oCCCo',
      'oCPCCooCCCCo',
      'oCCCCCCCCCCo',
      '.oCCCCCCCCo.',
      '..oCCCCCCo..',
      '...oCCCCo...',
      '....oooo....',
    ],
  },
};

const spriteCache = new Map();

function buildSpriteCanvas(key) {
  const def = SPRITES[key];
  if (!def || typeof document === 'undefined') return null;

  const palette = PALETTES[def.palette];
  const h = def.rows.length;
  const w = def.rows[0].length;

  const canvas = document.createElement('canvas');
  canvas.width = w;
  canvas.height = h;
  const ctx = canvas.getContext('2d');

  for (let y = 0; y < h; y++) {
    const row = def.rows[y];
    for (let x = 0; x < w; x++) {
      const ch = row[x];
      const color = palette[ch];
      if (color) {
        ctx.fillStyle = color;
        ctx.fillRect(x, y, 1, 1);
      }
    }
  }
  return canvas;
}

export function getSprite(key) {
  if (!spriteCache.has(key)) {
    spriteCache.set(key, buildSpriteCanvas(key));
  }
  return spriteCache.get(key);
}

export function drawSprite(ctx, key, centerX, centerY, flipX = false, scale = 1) {
  const img = getSprite(key);
  if (!img) return;
  const w = img.width * scale;
  const h = img.height * scale;

  ctx.save();
  ctx.translate(Math.round(centerX), Math.round(centerY));
  if (flipX) {
    ctx.scale(-1, 1);
  }
  ctx.drawImage(img, Math.round(-w / 2), Math.round(-h / 2), w, h);
  ctx.restore();
}

export function renderIconToCanvas(key, targetCanvas) {
  const img = getSprite(key);
  if (!img || !targetCanvas) return;
  const ctx = targetCanvas.getContext('2d');
  ctx.imageSmoothingEnabled = false;
  ctx.clearRect(0, 0, targetCanvas.width, targetCanvas.height);

  const scale = Math.max(
    1,
    Math.floor(Math.min(targetCanvas.width / img.width, targetCanvas.height / img.height))
  );
  const dw = img.width * scale;
  const dh = img.height * scale;
  const dx = Math.floor((targetCanvas.width - dw) / 2);
  const dy = Math.floor((targetCanvas.height - dh) / 2);
  ctx.drawImage(img, dx, dy, dw, dh);
}
