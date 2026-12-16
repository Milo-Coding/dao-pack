import WebBridge

// The WebAssembly module's exports (ADR 0014). It is built as a reactor: the page calls
// `_initialize` once, then sends each request as UTF-8 JSON through `dp_call` and reads the
// reply through `dp_result`. No game rules here.

/// The last reply, kept until the next call so the page can copy it out.
nonisolated(unsafe) var reply: [UInt8] = []

/// Memory for the page to write a request into.
@_expose(wasm, "dp_alloc")
@_cdecl("dp_alloc")
public func dpAlloc(_ size: Int32) -> UnsafeMutableRawPointer {
    UnsafeMutableRawPointer.allocate(byteCount: Int(max(1, size)), alignment: 8)
}

@_expose(wasm, "dp_free")
@_cdecl("dp_free")
public func dpFree(_ pointer: UnsafeMutableRawPointer) {
    pointer.deallocate()
}

/// Handles one request and returns the reply's length in bytes.
@_expose(wasm, "dp_call")
@_cdecl("dp_call")
public func dpCall(_ pointer: UnsafeMutableRawPointer, _ length: Int32) -> Int32 {
    let request = Array(UnsafeRawBufferPointer(start: pointer, count: Int(length)))
    reply = Bridge.shared.handle(request)
    return Int32(reply.count)
}

/// Where the last reply's bytes are.
@_expose(wasm, "dp_result")
@_cdecl("dp_result")
public func dpResult() -> UnsafeRawPointer? {
    reply.withUnsafeBytes { $0.baseAddress }
}
