// Plays the sound effects and music GameCore synthesizes from Content/sounds.json (GDD 12,
// 14j). One track plays at a time, crossfading into the next. The browser only allows sound
// after the first tap, so nothing plays before it.

export class Audio {
  constructor(bridge) {
    this.bridge = bridge;
    this.ctx = null;
    this.effects = new Map();
    this.tracks = new Map(); // name -> { buffer, source, gain }
    this.wanted = null;
    this.crossfade = 0.6;
    this.lastPlayed = new Map();
    const info = bridge.call({ cmd: "sounds" }).result;
    this.known = { effects: new Set(info.effects), music: new Set(info.music) };
    this.crossfade = info.crossfadeSeconds;
    const unlock = () => this.start();
    addEventListener("pointerdown", unlock, { once: true, capture: true });
    addEventListener("keydown", unlock, { once: true, capture: true });
  }

  start() {
    if (this.ctx) return;
    this.ctx = new (window.AudioContext || window.webkitAudioContext)();
    this.master = this.ctx.createGain();
    this.master.connect(this.ctx.destination);
    this.updateMusic();
  }

  buffer(kind, name, rate) {
    const samples = this.bridge.synth(kind, name, rate);
    const buffer = this.ctx.createBuffer(1, Math.max(1, samples.length), rate);
    buffer.copyToChannel(samples, 0);
    return buffer;
  }

  /// Plays an effect. `gap` drops repeats that come too fast (battle hits).
  play(name, gap = 0) {
    if (!this.ctx || !this.known.effects.has(name)) return;
    const now = performance.now();
    if (gap > 0 && now - (this.lastPlayed.get(name) ?? -1e9) < gap * 1000) return;
    this.lastPlayed.set(name, now);
    if (!this.effects.has(name)) this.effects.set(name, this.buffer("effect", name, 44100));
    const source = this.ctx.createBufferSource();
    source.buffer = this.effects.get(name);
    source.connect(this.master);
    source.start();
  }

  /// Asks for a track by name, or null for silence. The current one fades out.
  setTrack(name) {
    if (name === this.wanted) return;
    this.wanted = name;
    this.updateMusic();
  }

  updateMusic() {
    if (!this.ctx) return;
    const t = this.ctx.currentTime;
    const target = this.wanted && this.known.music.has(this.wanted) ? this.wanted : null;
    if (target && !this.tracks.get(target)?.source) {
      let track = this.tracks.get(target);
      if (!track) {
        track = { buffer: this.buffer("music", target, 22050), gain: this.ctx.createGain(), source: null };
        track.gain.gain.value = 0;
        track.gain.connect(this.master);
        this.tracks.set(target, track);
      }
      track.source = this.ctx.createBufferSource();
      track.source.buffer = track.buffer;
      track.source.loop = true;
      track.source.connect(track.gain);
      track.source.start();
    }
    for (const [name, track] of this.tracks) {
      if (!track.source) continue;
      const goal = name === target ? 1 : 0;
      track.gain.gain.cancelScheduledValues(t);
      track.gain.gain.setValueAtTime(track.gain.gain.value, t);
      track.gain.gain.linearRampToValueAtTime(goal, t + this.crossfade);
      // The Menu track picks up where it left off; the others start from the top next time.
      if (goal === 0 && name !== "menu") {
        const source = track.source;
        track.source = null;
        source.stop(t + this.crossfade + 0.05);
      }
    }
  }
}
