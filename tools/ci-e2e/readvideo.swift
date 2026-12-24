import AVFoundation
import Vision
// Reads the widths the test windows show, once a second, out of a recording,
// so the log says what the video shows. args: file
let asset = AVURLAsset(url: URL(fileURLWithPath: CommandLine.arguments[1]))
let gen = AVAssetImageGenerator(asset: asset)
gen.requestedTimeToleranceBefore = .zero; gen.requestedTimeToleranceAfter = CMTime(value: 1, timescale: 10)
let length = CMTimeGetSeconds(asset.duration)
print("video length", String(format: "%.1f", length))
var t = 0.5
while t < length {
  autoreleasepool {
    do {
      let image = try gen.copyCGImage(at: CMTime(seconds: t, preferredTimescale: 600), actualTime: nil)
      let request = VNRecognizeTextRequest(); request.recognitionLevel = .accurate; request.usesLanguageCorrection = false
      try VNImageRequestHandler(cgImage: image).perform([request])
      let text = (request.results ?? []).sorted { $0.boundingBox.minX < $1.boundingBox.minX }
        .compactMap { $0.topCandidates(1).first?.string }.filter { $0.contains("px") }
      print(String(format: "%5.1fs", t), "\(image.width)x\(image.height)", text.joined(separator: " | "))
    } catch { print(String(format: "%5.1fs", t), "no frame: \(error.localizedDescription)") }
  }
  t += 1
}
