class RetroAudio {
  constructor() {
    this.ctx = null;
    this.muted = false;
  }

  ensureCtx() {
    if (this.muted) return null;
    if (!this.ctx && typeof window !== 'undefined') {
      const AudioCtx = window.AudioContext || window.webkitAudioContext;
      if (AudioCtx) {
        this.ctx = new AudioCtx();
      }
    }
    if (this.ctx && this.ctx.state === 'suspended') {
      this.ctx.resume().catch(() => {});
    }
    return this.ctx;
  }

  toggleMute() {
    this.muted = !this.muted;
    return this.muted;
  }

  playTone({ freq = 440, endFreq = null, type = 'square', duration = 0.08, gain = 0.06, delay = 0 }) {
    const ctx = this.ensureCtx();
    if (!ctx) return;

    const now = ctx.currentTime + delay;
    const osc = ctx.createOscillator();
    const amp = ctx.createGain();

    osc.type = type;
    osc.frequency.setValueAtTime(freq, now);
    if (endFreq !== null) {
      osc.frequency.exponentialRampToValueAtTime(Math.max(20, endFreq), now + duration);
    }

    amp.gain.setValueAtTime(gain, now);
    amp.gain.exponentialRampToValueAtTime(0.001, now + duration);

    osc.connect(amp);
    amp.connect(ctx.destination);
    osc.start(now);
    osc.stop(now + duration + 0.01);
  }

  harpoon() {
    this.playTone({ freq: 420, endFreq: 160, type: 'triangle', duration: 0.09, gain: 0.06 });
  }

  hit() {
    this.playTone({ freq: 150, endFreq: 55, type: 'sawtooth', duration: 0.1, gain: 0.08 });
  }

  mine() {
    this.playTone({ freq: 310, endFreq: 480, type: 'square', duration: 0.055, gain: 0.04 });
  }

  pickup() {
    this.playTone({ freq: 523, endFreq: 784, type: 'square', duration: 0.08, gain: 0.05 });
  }

  chest() {
    this.playTone({ freq: 523, type: 'square', duration: 0.08, gain: 0.06, delay: 0 });
    this.playTone({ freq: 659, type: 'square', duration: 0.08, gain: 0.06, delay: 0.07 });
    this.playTone({ freq: 784, type: 'square', duration: 0.14, gain: 0.07, delay: 0.14 });
    this.playTone({ freq: 1046, type: 'square', duration: 0.2, gain: 0.06, delay: 0.22 });
  }

  bubble() {
    this.playTone({ freq: 360, endFreq: 720, type: 'sine', duration: 0.09, gain: 0.05 });
  }

  hurt() {
    this.playTone({ freq: 190, endFreq: 65, type: 'sawtooth', duration: 0.18, gain: 0.09 });
  }

  build() {
    this.playTone({ freq: 240, type: 'square', duration: 0.07, gain: 0.06, delay: 0 });
    this.playTone({ freq: 360, type: 'square', duration: 0.08, gain: 0.06, delay: 0.08 });
    this.playTone({ freq: 540, type: 'triangle', duration: 0.15, gain: 0.07, delay: 0.16 });
  }

  sonar() {
    this.playTone({ freq: 880, endFreq: 440, type: 'sine', duration: 0.28, gain: 0.06 });
  }

  splash() {
    this.playTone({ freq: 260, endFreq: 110, type: 'sine', duration: 0.12, gain: 0.05 });
  }
}

export const sfx = new RetroAudio();
