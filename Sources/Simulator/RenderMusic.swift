import Foundation
import GameCore

/// `--render-music DIR` (GDD 14z, M42): writes each music track in `sounds.json` to
/// `DIR/<track>.wav`, two times round its loop, so the developer can hear a track before it
/// goes into the game. 16-bit mono at 44.1 kHz, synthesized exactly as the app does.
func renderMusic(contentPath: String, to directory: String, only: Set<String>?) {
    let bank: SoundBank
    do { bank = try SoundBank.load(from: URL(fileURLWithPath: contentPath)) } catch {
        print("Could not load sounds.json from \(contentPath): \(error)")
        exit(1)
    }
    let out = URL(fileURLWithPath: directory)
    try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
    let rate = 44_100.0
    for name in bank.music.keys.sorted() where only?.contains(name) ?? true {
        let loop = bank.music[name]!
        let once = Synth.music(loop, sampleRate: rate)
        let url = out.appendingPathComponent("\(name).wav")
        do {
            try wav(once + once, sampleRate: Int(rate)).write(to: url)
            print(String(format: "%@: %.1fs a loop", url.path, Double(once.count) / rate))
        } catch {
            print("Could not write \(url.path): \(error)")
            exit(1)
        }
    }
}

/// A RIFF WAVE file of 16-bit mono samples, clipped to -1...1.
func wav(_ samples: [Float], sampleRate: Int) -> Data {
    var data = Data()
    func append<T: FixedWidthInteger>(_ value: T) { withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) } }
    let bytes = samples.count * 2
    data.append(contentsOf: Array("RIFF".utf8)); append(UInt32(36 + bytes))
    data.append(contentsOf: Array("WAVE".utf8))
    data.append(contentsOf: Array("fmt ".utf8)); append(UInt32(16)); append(UInt16(1)); append(UInt16(1))
    append(UInt32(sampleRate)); append(UInt32(sampleRate * 2)); append(UInt16(2)); append(UInt16(16))
    data.append(contentsOf: Array("data".utf8)); append(UInt32(bytes))
    for s in samples { append(Int16(max(-1, min(1, s)) * 32_767)) }
    return data
}
