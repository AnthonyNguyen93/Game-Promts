import { BASE_SLOTS, GEAR_UPGRADES, RESOURCES, TREASURE_RELICS } from '../config/gameData.js';
import {
  buildOrUpgradeStructure,
  canAfford,
  computePlayerStats,
  getBiomeAtDepth,
  getDepthMeters,
  getDiveBagWeight,
  upgradeGearItem,
} from '../core/state.js';
import { renderIconToCanvas } from '../rendering/sprites.js';

export class HudController {
  constructor(callbacks) {
    this.callbacks = callbacks;
    this.activeTab = 'buildings';
    this.highlightedSlotId = null;
    this.toasts = [];

    this.elHpBar = document.getElementById('bar-hp');
    this.elHpVal = document.getElementById('val-hp');
    this.elO2Bar = document.getElementById('bar-o2');
    this.elO2Val = document.getElementById('val-o2');
    this.elBagBar = document.getElementById('bar-bag');
    this.elBagVal = document.getElementById('val-bag');
    this.elDepth = document.getElementById('hud-depth');
    this.elBiome = document.getElementById('hud-biome');
    this.elRelics = document.getElementById('hud-relics');
    this.elStrip = document.getElementById('resource-strip');
    this.elToastLog = document.getElementById('toast-log');
    this.elSonarBtn = document.getElementById('btn-sonar');
    this.elMuteBtn = document.getElementById('btn-mute');
    this.elBaseBtn = document.getElementById('btn-base');

    this.elModal = document.getElementById('base-modal');
    this.elModalNote = document.getElementById('modal-surface-note');
    this.elModalStorage = document.getElementById('modal-storage-bar');
    this.elModalContent = document.getElementById('modal-content');
    this.elStartOverlay = document.getElementById('start-overlay');

    this.bindEvents();
  }

  bindEvents() {
    document.getElementById('btn-base').addEventListener('click', () => this.toggleModal());
    document.getElementById('btn-close-modal').addEventListener('click', () => this.closeModal());
    document.getElementById('btn-sonar').addEventListener('click', () => this.callbacks.onTriggerSonar());
    document.getElementById('btn-mute').addEventListener('click', () => {
      const muted = this.callbacks.onToggleMute();
      this.elMuteBtn.textContent = muted ? 'SFX: OFF' : 'SFX: ON';
    });
    document.getElementById('btn-reset-save').addEventListener('click', () => {
      if (window.confirm('Reset your base, gear, and map exploration to start a fresh expedition?')) {
        this.callbacks.onResetGame();
        this.closeModal();
      }
    });
    document.getElementById('btn-start-game').addEventListener('click', () => {
      this.dismissStartOverlay();
      this.callbacks.onStartGame();
    });

    for (const tabBtn of document.querySelectorAll('.tab-btn')) {
      tabBtn.addEventListener('click', () => {
        this.activeTab = tabBtn.dataset.tab;
        for (const b of document.querySelectorAll('.tab-btn')) {
          b.classList.toggle('active', b === tabBtn);
        }
        this.renderModalContent();
      });
    }
  }

  isStartVisible() {
    return !this.elStartOverlay.classList.contains('hidden');
  }

  dismissStartOverlay() {
    this.elStartOverlay.classList.add('hidden');
  }

  isModalOpen() {
    return !this.elModal.classList.contains('hidden');
  }

  openModal(tab = null, highlightPlotId = null) {
    if (tab) {
      this.activeTab = tab;
      for (const b of document.querySelectorAll('.tab-btn')) {
        b.classList.toggle('active', b.dataset.tab === tab);
      }
    }
    this.highlightedSlotId = highlightPlotId;
    this.elModal.classList.remove('hidden');
    this.renderModalContent();
  }

  closeModal() {
    this.elModal.classList.add('hidden');
    this.highlightedSlotId = null;
  }

  toggleModal(highlightPlotId = null) {
    if (this.isModalOpen()) {
      this.closeModal();
    } else {
      this.openModal(null, highlightPlotId);
    }
  }

  pushToast(message) {
    this.toasts.unshift({ message, timer: 4.5 });
    if (this.toasts.length > 4) this.toasts.length = 4;
    this.renderToasts();
  }

  updateToasts(dt) {
    let changed = false;
    for (let i = this.toasts.length - 1; i >= 0; i--) {
      this.toasts[i].timer -= dt;
      if (this.toasts[i].timer <= 0) {
        this.toasts.splice(i, 1);
        changed = true;
      }
    }
    if (changed) this.renderToasts();
  }

  renderToasts() {
    this.elToastLog.innerHTML = '';
    for (const t of this.toasts) {
      const div = document.createElement('div');
      div.className = 'toast-item';
      div.textContent = t.message;
      this.elToastLog.appendChild(div);
    }
  }

  updateHud(state) {
    const { diver, progress } = state;
    const stats = computePlayerStats(progress);
    const depth = getDepthMeters(diver.y);
    const biome = getBiomeAtDepth(depth);
    const bagWeight = getDiveBagWeight(progress.diveBag);

    this.elHpBar.style.width = `${Math.max(0, Math.min(100, (diver.hp / diver.maxHp) * 100))}%`;
    this.elHpVal.textContent = `${Math.ceil(diver.hp)}/${diver.maxHp}`;

    this.elO2Bar.style.width = `${Math.max(0, Math.min(100, (diver.o2 / diver.maxO2) * 100))}%`;
    this.elO2Val.textContent = `${Math.ceil(diver.o2)}/${diver.maxO2}`;

    this.elBagBar.style.width = `${Math.max(0, Math.min(100, (bagWeight / stats.bagCapacity) * 100))}%`;
    this.elBagVal.textContent = `${bagWeight}/${stats.bagCapacity}`;

    this.elDepth.textContent = `${depth}m`;
    this.elBiome.textContent = biome.name;
    this.elRelics.textContent = `Relics ${progress.relics.length}/${TREASURE_RELICS.length}`;

    if (progress.sonarCooldown > 0) {
      this.elSonarBtn.textContent = `[Q] ${Math.ceil(progress.sonarCooldown)}s`;
      this.elSonarBtn.disabled = true;
    } else {
      this.elSonarBtn.textContent = '[Q] Sonar';
      this.elSonarBtn.disabled = false;
    }

    this.elBaseBtn.textContent = diver.inWater ? '[B] Recipes' : '[B] Build & Gear';
    this.renderResourceStrip(progress);
  }

  renderResourceStrip(progress) {
    const keys = Object.keys(RESOURCES);
    if (this.elStrip.childElementCount !== keys.length) {
      this.elStrip.innerHTML = '';
      for (const id of keys) {
        const res = RESOURCES[id];
        const chip = document.createElement('div');
        chip.className = 'res-chip';
        chip.title = `${res.name} (Weight ${res.weight})`;
        const c = document.createElement('canvas');
        c.width = 16;
        c.height = 16;
        renderIconToCanvas(res.sprite, c);
        const countSpan = document.createElement('span');
        countSpan.className = 'res-count';
        countSpan.dataset.res = id;
        const bagSpan = document.createElement('span');
        bagSpan.className = 'res-bag';
        bagSpan.dataset.bag = id;
        chip.append(c, countSpan, bagSpan);
        this.elStrip.appendChild(chip);
      }
    }

    for (const id of keys) {
      const stored = progress.storage[id] || 0;
      const inBag = progress.diveBag[id] || 0;
      const countEl = this.elStrip.querySelector(`[data-res="${id}"]`);
      const bagEl = this.elStrip.querySelector(`[data-bag="${id}"]`);
      if (countEl) countEl.textContent = String(stored);
      if (bagEl) bagEl.textContent = inBag > 0 ? `+${inBag}` : '';
    }
  }

  renderModalContent() {
    const state = this.callbacks.getState();
    const { progress, diver } = state;
    const onSurface = !diver.inWater;

    this.elModalNote.textContent = onSurface
      ? 'At Surface Base — Build structures & upgrade gear with stored materials.'
      : 'Currently Underwater — Return to the surface pier to build or craft!';

    // Storage bar inside modal
    this.elModalStorage.innerHTML = '';
    for (const [id, res] of Object.entries(RESOURCES)) {
      const pill = document.createElement('span');
      pill.className = 'cost-pill ok';
      const icon = document.createElement('canvas');
      icon.width = 14;
      icon.height = 14;
      renderIconToCanvas(res.sprite, icon);
      const txt = document.createElement('span');
      txt.textContent = `${res.name}: ${progress.storage[id] || 0}`;
      pill.append(icon, txt);
      this.elModalStorage.appendChild(pill);
    }

    this.elModalContent.innerHTML = '';
    if (this.activeTab === 'buildings') {
      this.renderBuildingsTab(progress, onSurface);
    } else if (this.activeTab === 'gear') {
      this.renderGearTab(progress, onSurface);
    } else {
      this.renderRelicsTab(progress);
    }
  }

  createCostPills(storage, cost) {
    const wrap = document.createElement('div');
    wrap.className = 'cost-list';
    for (const [resId, req] of Object.entries(cost || {})) {
      const res = RESOURCES[resId];
      const have = storage[resId] || 0;
      const pill = document.createElement('span');
      pill.className = `cost-pill ${have >= req ? 'ok' : 'short'}`;
      const icon = document.createElement('canvas');
      icon.width = 14;
      icon.height = 14;
      renderIconToCanvas(res.sprite, icon);
      const txt = document.createElement('span');
      txt.textContent = `${res.name} ${have}/${req}`;
      pill.append(icon, txt);
      wrap.appendChild(pill);
    }
    return wrap;
  }

  renderBuildingsTab(progress, onSurface) {
    for (const slot of BASE_SLOTS) {
      const lvl = progress.buildings[slot.id] || 0;
      const isMax = lvl >= slot.maxLevel;
      const nextSpec = isMax ? null : slot.levels[lvl];
      const affordable = !isMax && canAfford(progress.storage, nextSpec.cost);

      const card = document.createElement('div');
      card.className = `card ${this.highlightedSlotId === slot.id ? 'highlighted' : ''}`;

      const top = document.createElement('div');
      top.innerHTML = `
        <div class="card-title-row">
          <span class="card-title">${slot.name}</span>
          <span class="card-badge">Lv.${lvl}/${slot.maxLevel}</span>
        </div>
        <p class="card-desc">${slot.desc}</p>
      `;

      const mid = document.createElement('div');
      if (isMax) {
        mid.innerHTML = `<div class="card-effect">MAX LEVEL: ${slot.levels[slot.maxLevel - 1].effect}</div>`;
      } else {
        mid.innerHTML = `<div class="card-effect">Next (${nextSpec.name}): ${nextSpec.effect}</div>`;
        mid.appendChild(this.createCostPills(progress.storage, nextSpec.cost));
      }

      const btn = document.createElement('button');
      btn.className = `pixel-btn ${affordable && onSurface ? 'primary' : ''}`;
      if (isMax) {
        btn.textContent = 'Completed';
        btn.disabled = true;
      } else if (!onSurface) {
        btn.textContent = 'Surface to Build';
        btn.disabled = true;
      } else {
        btn.textContent = lvl === 0 ? `Build ${nextSpec.name}` : `Upgrade to Lv.${lvl + 1}`;
        btn.disabled = !affordable;
      }

      btn.addEventListener('click', () => {
        const res = buildOrUpgradeStructure(progress, slot.id);
        if (res.ok) {
          this.callbacks.onBuilt(`${slot.name} built: ${res.spec.name} (Lv.${res.newLevel})!`);
          this.renderModalContent();
        }
      });

      card.append(top, mid, btn);
      this.elModalContent.appendChild(card);
    }
  }

  renderGearTab(progress, onSurface) {
    const workshopLvl = progress.buildings.workshop || 0;
    for (const gear of Object.values(GEAR_UPGRADES)) {
      const curTier = progress.gear[gear.id] || 0;
      const curSpec = gear.tiers[curTier];
      const isMax = curTier + 1 >= gear.tiers.length;
      const nextSpec = isMax ? null : gear.tiers[curTier + 1];
      const reqMet = !isMax && workshopLvl >= (nextSpec.workshopReq || 0);
      const affordable = !isMax && canAfford(progress.storage, nextSpec.cost);

      const card = document.createElement('div');
      card.className = 'card';

      const top = document.createElement('div');
      top.innerHTML = `
        <div class="card-title-row">
          <span class="card-title">${gear.name}</span>
          <span class="card-badge">Tier ${curTier + 1}/${gear.tiers.length}</span>
        </div>
        <p class="card-desc">Equipped: <strong>${curSpec.name}</strong> &mdash; ${gear.desc}</p>
      `;

      const mid = document.createElement('div');
      if (isMax) {
        mid.innerHTML = `<div class="card-effect">MAX TIER EQUIPPED</div>`;
      } else {
        mid.innerHTML = `<div class="card-effect">Next: ${nextSpec.name} ${!reqMet ? `(Needs Workshop Lv.${nextSpec.workshopReq})` : ''}</div>`;
        mid.appendChild(this.createCostPills(progress.storage, nextSpec.cost));
      }

      const btn = document.createElement('button');
      btn.className = `pixel-btn ${affordable && reqMet && onSurface ? 'primary' : ''}`;
      if (isMax) {
        btn.textContent = 'Maxed Out';
        btn.disabled = true;
      } else if (!onSurface) {
        btn.textContent = 'Surface to Craft';
        btn.disabled = true;
      } else if (!reqMet) {
        btn.textContent = `Need Workshop Lv.${nextSpec.workshopReq}`;
        btn.disabled = true;
      } else {
        btn.textContent = `Craft ${nextSpec.name}`;
        btn.disabled = !affordable;
      }

      btn.addEventListener('click', () => {
        const res = upgradeGearItem(progress, gear.id);
        if (res.ok) {
          this.callbacks.onBuilt(`Upgraded ${gear.name} to ${res.spec.name}!`);
          this.renderModalContent();
        }
      });

      card.append(top, mid, btn);
      this.elModalContent.appendChild(card);
    }
  }

  renderRelicsTab(progress) {
    const foundSet = new Set(progress.relics || []);
    for (const relic of TREASURE_RELICS) {
      const unlocked = foundSet.has(relic.id);
      const card = document.createElement('div');
      card.className = `card ${unlocked ? 'highlighted' : ''}`;

      const row = document.createElement('div');
      row.className = 'card-title-row';
      const icon = document.createElement('canvas');
      icon.width = 24;
      icon.height = 24;
      icon.style.imageRendering = 'pixelated';
      renderIconToCanvas(relic.sprite, icon);
      const title = document.createElement('span');
      title.className = 'card-title';
      title.textContent = unlocked ? relic.name : '??? Unknown Relic';
      const badge = document.createElement('span');
      badge.className = 'card-badge';
      badge.textContent = relic.depthZone;
      row.append(icon, title, badge);

      const desc = document.createElement('p');
      desc.className = 'card-desc';
      desc.textContent = unlocked
        ? `Passive Bonus: ${relic.bonusText}`
        : `Hidden inside a Treasure Chest in ${relic.depthZone}.`;

      card.append(row, desc);
      this.elModalContent.appendChild(card);
    }

    const summary = document.createElement('div');
    summary.className = 'card';
    summary.innerHTML = `
      <div class="card-title-row"><span class="card-title">Expedition Log</span></div>
      <p class="card-desc">
        Dives Completed: <strong>${progress.statsSummary.divesCompleted}</strong><br/>
        Deepest Reached: <strong>${progress.statsSummary.maxDepthMeters}m</strong><br/>
        Chests Opened: <strong>${progress.statsSummary.chestsOpened}</strong><br/>
        Monsters Defeated: <strong>${progress.statsSummary.enemiesDefeated}</strong>
      </p>
    `;
    this.elModalContent.appendChild(summary);
  }
}
