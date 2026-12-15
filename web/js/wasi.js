// The few WASI calls the Swift runtime makes, for a module that reads no files (ADR 0014).
// Content arrives as JSON through the bridge, so the file calls all answer "no such file".

const ERRNO_SUCCESS = 0;
const ERRNO_BADF = 8;
const ERRNO_NOENT = 44;
const ERRNO_NOSYS = 52;

export function makeWASI(getMemory) {
  const view = () => new DataView(getMemory().buffer);
  const bytes = () => new Uint8Array(getMemory().buffer);
  const decoder = new TextDecoder();
  const lines = { 1: "", 2: "" };

  const imports = {
    args_get: () => ERRNO_SUCCESS,
    args_sizes_get: (argc, size) => { view().setUint32(argc, 0, true); view().setUint32(size, 0, true); return ERRNO_SUCCESS; },
    environ_get: () => ERRNO_SUCCESS,
    environ_sizes_get: (count, size) => { view().setUint32(count, 0, true); view().setUint32(size, 0, true); return ERRNO_SUCCESS; },
    clock_res_get: (_id, out) => { view().setBigUint64(out, 1000n, true); return ERRNO_SUCCESS; },
    clock_time_get: (id, _precision, out) => {
      const nanos = id === 0
        ? BigInt(Date.now()) * 1000000n
        : BigInt(Math.round(performance.now() * 1e6));
      view().setBigUint64(out, nanos, true);
      return ERRNO_SUCCESS;
    },
    random_get: (pointer, length) => {
      // Only the Swift runtime's hashing seed uses this: every game roll uses the Run's seeded
      // generator inside GameCore.
      const target = bytes().subarray(pointer, pointer + length);
      for (let i = 0; i < length; i += 65536) crypto.getRandomValues(target.subarray(i, Math.min(length, i + 65536)));
      return ERRNO_SUCCESS;
    },
    fd_write: (fd, iovs, count, written) => {
      let total = 0;
      for (let i = 0; i < count; i++) {
        const pointer = view().getUint32(iovs + i * 8, true);
        const length = view().getUint32(iovs + i * 8 + 4, true);
        if (fd === 1 || fd === 2) lines[fd] += decoder.decode(bytes().slice(pointer, pointer + length));
        total += length;
      }
      for (const key of [1, 2]) {
        const parts = lines[key].split("\n");
        lines[key] = parts.pop();
        for (const line of parts) (key === 2 ? console.warn : console.log)("[wasm]", line);
      }
      view().setUint32(written, total, true);
      return fd === 1 || fd === 2 ? ERRNO_SUCCESS : ERRNO_BADF;
    },
    fd_fdstat_get: (fd, out) => {
      if (fd > 2) return ERRNO_BADF;
      const v = view();
      v.setUint8(out, 2); // character device
      v.setUint16(out + 2, 0, true);
      v.setBigUint64(out + 8, 0n, true);
      v.setBigUint64(out + 16, 0n, true);
      return ERRNO_SUCCESS;
    },
    fd_prestat_get: () => ERRNO_BADF,
    fd_prestat_dir_name: () => ERRNO_BADF,
    fd_close: () => ERRNO_SUCCESS,
    path_open: () => ERRNO_NOENT,
    path_filestat_get: () => ERRNO_NOENT,
    proc_exit: (code) => { throw new Error(`The game engine stopped (exit ${code})`); },
    poll_oneoff: () => ERRNO_NOSYS,
  };

  // Every other call (seek, read, directories...) has nothing to act on.
  return new Proxy(imports, {
    get: (target, name) => target[name] ?? (() => (name.startsWith("fd_") ? ERRNO_BADF : ERRNO_NOSYS)),
  });
}
