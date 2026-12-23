import Foundation
import Vision
import CoreVideo

// Run locally, one clip range per request. Masks use top-left image coordinates.
let args = CommandLine.arguments
guard args.count == 4, let lo = Int(args[2]), let hi = Int(args[3]), hi >= lo else { exit(2) }
let request = VNGeneratePersonSegmentationRequest()
request.qualityLevel = .balanced
request.outputPixelFormat = kCVPixelFormatType_OneComponent8
for i in lo...hi {
    do { try autoreleasepool {
        let base = args[1] + String(format: "/%06d", i)
        let file = URL(fileURLWithPath: base + ".person")
        if FileManager.default.fileExists(atPath: file.path) { return }
        let handler = VNImageRequestHandler(url: URL(fileURLWithPath: base + ".jpg"), options: [:])
        try handler.perform([request])
        guard let mask = request.results?.first?.pixelBuffer else { return }
        CVPixelBufferLockBaseAddress(mask, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(mask, .readOnly) }
        let w = CVPixelBufferGetWidth(mask), h = CVPixelBufferGetHeight(mask)
        let stride = CVPixelBufferGetBytesPerRow(mask)
        guard let bytes = CVPixelBufferGetBaseAddress(mask) else { return }
        var data = Data()
        for value in [w,h] {
            withUnsafeBytes(of: UInt32(value).littleEndian) { data.append(contentsOf: $0) }
        }
        for y in 0..<h { data.append(bytes.advanced(by: y * stride).assumingMemoryBound(to: UInt8.self), count: w) }
        try data.write(to: file, options: .atomic)
    } } catch { print(error); exit(1) }
}
