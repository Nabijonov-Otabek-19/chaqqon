// Reklama videosini siqadi va yig'adi.
//
//   movie encode chiqish.mp4            stdin'dagi xom kadrlarni siqadi
//   movie join chiqish.mp4 ovoz.wav a.mp4 b.mp4 ...   ulab, ovoz qo'shadi
//   movie gif chiqish.gif film.mp4      README uchun qisqa, ovozsiz parcha
import AVFoundation
import Accelerate
import ImageIO

let width = 1080, height = 1920, fps: Int32 = 60

func fail(_ text: String) -> Never {
  FileHandle.standardError.write((text + "\n").data(using: .utf8)!)
  exit(1)
}

func read(_ buffer: UnsafeMutableRawPointer, _ count: Int) -> Bool {
  var done = 0
  while done < count {
    let n = Foundation.read(0, buffer + done, count - done)
    if n <= 0 { return false }
    done += n
  }
  return true
}

/// Kadr boshidagi belgini topadi: oradagi begona yozuvlar tashlab ketiladi.
func nextFrame() -> Bool {
  let mark = Array("CHQFRAME".utf8)
  var matched = 0
  var byte: UInt8 = 0
  while matched < mark.count {
    guard read(&byte, 1) else { return false }
    matched = byte == mark[matched] ? matched + 1 : (byte == mark[0] ? 1 : 0)
  }
  return true
}

func encode(_ path: String) {
  let url = URL(fileURLWithPath: path)
  try? FileManager.default.removeItem(at: url)
  guard let writer = try? AVAssetWriter(outputURL: url, fileType: .mp4) else { fail("yozib bo'lmadi") }
  let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
    AVVideoCodecKey: AVVideoCodecType.h264,
    AVVideoWidthKey: width, AVVideoHeightKey: height,
    AVVideoColorPropertiesKey: [
      AVVideoColorPrimariesKey: AVVideoColorPrimaries_ITU_R_709_2,
      AVVideoTransferFunctionKey: AVVideoTransferFunction_ITU_R_709_2,
      AVVideoYCbCrMatrixKey: AVVideoYCbCrMatrix_ITU_R_709_2,
    ],
    AVVideoCompressionPropertiesKey: [
      AVVideoAverageBitRateKey: 11_000_000,
      AVVideoExpectedSourceFrameRateKey: fps,
      AVVideoMaxKeyFrameIntervalKey: 60,
      AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel,
    ],
  ])
  input.expectsMediaDataInRealTime = false
  let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
    kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
    kCVPixelBufferWidthKey as String: width, kCVPixelBufferHeightKey as String: height,
  ])
  writer.add(input)
  guard writer.startWriting() else { fail("\(writer.error!)") }
  writer.startSession(atSourceTime: .zero)
  let raw = UnsafeMutableRawPointer.allocate(byteCount: width * height * 4, alignment: 16)
  var frame: Int64 = 0
  while nextFrame() {
    guard read(raw, width * height * 4) else { fail("kadr chala keldi") }
    while !input.isReadyForMoreMediaData { usleep(500) }
    var made: CVPixelBuffer?
    CVPixelBufferPoolCreatePixelBuffer(nil, adaptor.pixelBufferPool!, &made)
    let buffer = made!
    CVPixelBufferLockBaseAddress(buffer, [])
    var source = vImage_Buffer(data: raw, height: vImagePixelCount(height), width: vImagePixelCount(width), rowBytes: width * 4)
    var target = vImage_Buffer(data: CVPixelBufferGetBaseAddress(buffer)!, height: vImagePixelCount(height),
                               width: vImagePixelCount(width), rowBytes: CVPixelBufferGetBytesPerRow(buffer))
    vImagePermuteChannels_ARGB8888(&source, &target, [2, 1, 0, 3], vImage_Flags(kvImageNoFlags))
    CVPixelBufferUnlockBaseAddress(buffer, [])
    adaptor.append(buffer, withPresentationTime: CMTime(value: frame, timescale: fps))
    frame += 1
  }
  input.markAsFinished()
  writer.endSession(atSourceTime: CMTime(value: frame, timescale: fps))
  let done = DispatchSemaphore(value: 0)
  writer.finishWriting { done.signal() }
  done.wait()
  if writer.status != .completed { fail("\(String(describing: writer.error))") }
  print("\(frame) kadr -> \(path)")
}

func join(_ path: String, audio: String, parts: [String]) async throws {
  let movie = AVMutableComposition()
  let video = movie.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid)!
  let sound = movie.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)!
  var at = CMTime.zero
  for part in parts {
    let asset = AVURLAsset(url: URL(fileURLWithPath: part))
    let track = try await asset.loadTracks(withMediaType: .video)[0]
    let range = try await track.load(.timeRange)
    try video.insertTimeRange(range, of: track, at: at)
    at = at + range.duration
  }
  let music = AVURLAsset(url: URL(fileURLWithPath: audio))
  let track = try await music.loadTracks(withMediaType: .audio)[0]
  let length = try await track.load(.timeRange).duration
  try sound.insertTimeRange(CMTimeRange(start: .zero, duration: min(at, length)), of: track, at: .zero)

  // Tasvir qayta siqilmaydi, faqat ovoz AAC ga o'tadi.
  let url = URL(fileURLWithPath: path)
  try? FileManager.default.removeItem(at: url)
  let reader = try AVAssetReader(asset: movie)
  let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
  writer.shouldOptimizeForNetworkUse = true
  let format = try await video.load(.formatDescriptions).first
  let videoOut = AVAssetReaderTrackOutput(track: video, outputSettings: nil)
  let audioOut = AVAssetReaderTrackOutput(track: sound, outputSettings: [AVFormatIDKey: kAudioFormatLinearPCM])
  let videoIn = AVAssetWriterInput(mediaType: .video, outputSettings: nil, sourceFormatHint: format)
  let audioIn = AVAssetWriterInput(mediaType: .audio, outputSettings: [
    AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 44100, AVNumberOfChannelsKey: 2, AVEncoderBitRateKey: 256_000,
  ])
  reader.add(videoOut); reader.add(audioOut)
  writer.add(videoIn); writer.add(audioIn)
  guard reader.startReading(), writer.startWriting() else { fail("\(String(describing: reader.error ?? writer.error))") }
  writer.startSession(atSourceTime: .zero)
  let group = DispatchGroup()
  for (output, input) in [(videoOut, videoIn), (audioOut, audioIn)] {
    group.enter()
    input.requestMediaDataWhenReady(on: DispatchQueue(label: input.mediaType.rawValue)) {
      while input.isReadyForMoreMediaData {
        guard let sample = output.copyNextSampleBuffer() else {
          input.markAsFinished()
          group.leave()
          return
        }
        input.append(sample)
      }
    }
  }
  await withCheckedContinuation { go in group.notify(queue: .global()) { go.resume() } }
  await writer.finishWriting()
  if writer.status != .completed { fail("\(String(describing: writer.error))") }
  print("\(path): \(CMTimeGetSeconds(at)) s")
}

/// Quvish boshlanishidan arava bilan uchrashuvgacha bo'lgan qism.
func gif(_ path: String, film: String) async throws {
  let start = 10.0, length = 8.0, step = 0.1
  let frames = AVAssetImageGenerator(asset: AVURLAsset(url: URL(fileURLWithPath: film)))
  frames.requestedTimeToleranceBefore = .zero
  frames.requestedTimeToleranceAfter = .zero
  frames.maximumSize = CGSize(width: 270, height: 480)
  let count = Int((length / step).rounded())
  let url = URL(fileURLWithPath: path) as CFURL
  guard let file = CGImageDestinationCreateWithURL(url, "com.compuserve.gif" as CFString, count, nil) else {
    fail("yozib bo'lmadi")
  }
  let loop = [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary
  let delay = [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFUnclampedDelayTime: step]] as CFDictionary
  CGImageDestinationSetProperties(file, loop)
  for i in 0..<count {
    let at = CMTime(seconds: start + Double(i) * step, preferredTimescale: 600)
    CGImageDestinationAddImage(file, try await frames.image(at: at).image, delay)
  }
  if !CGImageDestinationFinalize(file) { fail("gif yozilmadi") }
  print("\(count) kadr -> \(path)")
}

let args = CommandLine.arguments
switch args.count > 2 ? args[1] : "" {
case "encode": encode(args[2])
case "join" where args.count > 4: try await join(args[2], audio: args[3], parts: Array(args[4...]))
case "gif" where args.count > 3: try await gif(args[2], film: args[3])
default: fail("movie encode|join|gif ...")
}
