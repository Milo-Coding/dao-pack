// Loads the GameCore WebAssembly module and talks to it in JSON (ADR 0014). Every game rule
// runs in there; this file only moves bytes.
import { makeWASI } from "./wasi.js";

export class Bridge {
  static async load(source) {
    let memory = null;
    const imports = { wasi_snapshot_preview1: makeWASI(() => memory) };
    const { instance } = source instanceof Response || source instanceof Promise
      ? await WebAssembly.instantiateStreaming(source, imports)
      : await WebAssembly.instantiate(source, imports);
    memory = instance.exports.memory;
    instance.exports._initialize();
    return new Bridge(instance.exports);
  }

  constructor(exports) {
    this.exports = exports;
    this.encoder = new TextEncoder();
    this.decoder = new TextDecoder();
  }

  /// Sends one request and returns the reply's raw bytes.
  raw(request) {
    const data = this.encoder.encode(JSON.stringify(request));
    const pointer = this.exports.dp_alloc(data.length);
    new Uint8Array(this.exports.memory.buffer, pointer, data.length).set(data);
    const length = this.exports.dp_call(pointer, data.length);
    this.exports.dp_free(pointer);
    const at = this.exports.dp_result();
    return new Uint8Array(this.exports.memory.buffer, at, length).slice();
  }

  call(request) {
    const reply = JSON.parse(this.decoder.decode(this.raw(request)));
    if (reply.error) throw new Error(`${request.cmd}: ${reply.error}`);
    return reply;
  }

  /// A sound effect or music loop as samples, synthesized by GameCore.
  synth(kind, name, sampleRate) {
    const bytes = this.raw({ cmd: "synth", kind, name, sampleRate });
    return new Float32Array(bytes.buffer, bytes.byteOffset, bytes.length / 4);
  }
}
