import AVFoundation
import UIKit

/// Monta el vídeo final: recorta cada trozo automáticamente, lo adapta al
/// formato elegido, añade la música y exporta un MP4 listo para compartir.
/// Todo ocurre en el iPhone; ningún archivo sale del dispositivo.
enum VideoBuilder {

    struct Settings {
        var secondsPerClip: Double
        var useFullLive: Bool
        var renderSize: CGSize
        var musicURL: URL?
    }

    enum BuilderError: LocalizedError {
        case sinClips
        case noSePudoCrear(String)

        var errorDescription: String? {
            switch self {
            case .sinClips:
                return "Añade al menos una foto."
            case .noSePudoCrear(let detalle):
                return "No se pudo crear el vídeo. \(detalle)"
            }
        }
    }

    static func build(
        clips: [ClipItem],
        settings: Settings,
        progress: @escaping (Double) -> Void
    ) async throws -> URL {
        guard !clips.isEmpty else { throw BuilderError.sinClips }

        let workDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent("livereel-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: workDirectory, withIntermediateDirectories: true)

        // 1. Cada elemento se convierte en un trozo de vídeo ya recortado
        //    y con el tamaño final.
        var segments: [URL] = []
        for (index, clip) in clips.enumerated() {
            let segmentURL = workDirectory.appendingPathComponent("trozo-\(index).mp4")
            if clip.mode == .live, let liveURL = clip.liveVideoURL {
                try await makeLiveSegment(
                    from: liveURL,
                    seconds: clip.duration(secondsPerClip: settings.secondsPerClip,
                                           useFullLive: settings.useFullLive),
                    renderSize: settings.renderSize,
                    outputURL: segmentURL
                )
            } else {
                try await makeStillSegment(
                    image: clip.image,
                    seconds: settings.secondsPerClip,
                    renderSize: settings.renderSize,
                    outputURL: segmentURL
                )
            }
            segments.append(segmentURL)
            progress(Double(index + 1) / Double(clips.count) * 0.7)
        }

        // 2. Se unen los trozos y se añade la música.
        let outputURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("LiveReel-\(UUID().uuidString).mp4")
        try await joinSegments(segments, musicURL: settings.musicURL, outputURL: outputURL) { value in
            progress(0.7 + value * 0.3)
        }
        progress(1)
        return outputURL
    }

    // MARK: - Trozo Live: recorte automático centrado en el mejor momento

    private static func makeLiveSegment(
        from liveURL: URL,
        seconds: Double,
        renderSize: CGSize,
        outputURL: URL
    ) async throws {
        let asset = AVURLAsset(url: liveURL)
        let duration = try await asset.load(.duration)
        let totalSeconds = CMTimeGetSeconds(duration)
        let clipSeconds = min(seconds, totalSeconds)

        // Recorte centrado: se queda con el movimiento alrededor del instante
        // de la foto, sin que la usuaria tenga que recortar nada a mano.
        let startSeconds = max(0, (totalSeconds - clipSeconds) / 2)
        let timeRange = CMTimeRange(
            start: CMTime(seconds: startSeconds, preferredTimescale: 600),
            duration: CMTime(seconds: clipSeconds, preferredTimescale: 600)
        )

        let composition = AVMutableComposition()
        guard let sourceVideo = try await asset.loadTracks(withMediaType: .video).first,
              let videoTrack = composition.addMutableTrack(
                withMediaType: .video,
                preferredTrackID: kCMPersistentTrackID_Invalid)
        else {
            throw BuilderError.noSePudoCrear("Una de las Live Photos no se pudo leer.")
        }
        try videoTrack.insertTimeRange(timeRange, of: sourceVideo, at: .zero)

        // Sonido original de la Live (se silencia luego si hay música).
        if let sourceAudio = try await asset.loadTracks(withMediaType: .audio).first,
           let audioTrack = composition.addMutableTrack(
            withMediaType: .audio,
            preferredTrackID: kCMPersistentTrackID_Invalid) {
            try? audioTrack.insertTimeRange(timeRange, of: sourceAudio, at: .zero)
        }

        // Adaptar al formato final rellenando la pantalla (sin bordes negros).
        let naturalSize = try await sourceVideo.load(.naturalSize)
        let preferredTransform = try await sourceVideo.load(.preferredTransform)
        let orientedRect = CGRect(origin: .zero, size: naturalSize).applying(preferredTransform)
        let scale = max(renderSize.width / orientedRect.width,
                        renderSize.height / orientedRect.height)
        let translationX = (renderSize.width - orientedRect.width * scale) / 2 - orientedRect.minX * scale
        let translationY = (renderSize.height - orientedRect.height * scale) / 2 - orientedRect.minY * scale
        let transform = preferredTransform.concatenating(
            CGAffineTransform(scaleX: scale, y: scale)
                .concatenating(CGAffineTransform(translationX: translationX, y: translationY))
        )

        let instruction = AVMutableVideoCompositionInstruction()
        instruction.timeRange = CMTimeRange(start: .zero, duration: timeRange.duration)
        let layerInstruction = AVMutableVideoCompositionLayerInstruction(assetTrack: videoTrack)
        layerInstruction.setTransform(transform, at: .zero)
        instruction.layerInstructions = [layerInstruction]

        let videoComposition = AVMutableVideoComposition()
        videoComposition.renderSize = renderSize
        videoComposition.frameDuration = CMTime(value: 1, timescale: 30)
        videoComposition.instructions = [instruction]

        try await export(composition, videoComposition: videoComposition,
                         audioMix: nil, to: outputURL, progress: nil)
    }

    // MARK: - Trozo de foto fija

    private static func makeStillSegment(
        image: UIImage,
        seconds: Double,
        renderSize: CGSize,
        outputURL: URL
    ) async throws {
        let rendered = renderAspectFill(image, size: renderSize)
        guard let cgImage = rendered.cgImage,
              let pixelBuffer = makePixelBuffer(from: cgImage, size: renderSize)
        else {
            throw BuilderError.noSePudoCrear("Una de las fotos no se pudo preparar.")
        }

        let writer = try AVAssetWriter(outputURL: outputURL, fileType: .mp4)
        let settings: [String: Any] = [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: Int(renderSize.width),
            AVVideoHeightKey: Int(renderSize.height)
        ]
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: settings)
        input.expectsMediaDataInRealTime = false
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(
            assetWriterInput: input,
            sourcePixelBufferAttributes: [
                kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32ARGB,
                kCVPixelBufferWidthKey as String: Int(renderSize.width),
                kCVPixelBufferHeightKey as String: Int(renderSize.height)
            ]
        )
        guard writer.canAdd(input) else {
            throw BuilderError.noSePudoCrear("No se pudo preparar el vídeo.")
        }
        writer.add(input)
        writer.startWriting()
        writer.startSession(atSourceTime: .zero)

        let frameCount = max(1, Int(seconds * 30))
        for frame in 0..<frameCount {
            while !input.isReadyForMoreMediaData {
                try await Task.sleep(nanoseconds: 10_000_000)
            }
            let time = CMTime(value: CMTimeValue(frame), timescale: 30)
            adaptor.append(pixelBuffer, withPresentationTime: time)
        }
        input.markAsFinished()

        await withCheckedContinuation { continuation in
            writer.finishWriting { continuation.resume() }
        }
        if writer.status == .failed {
            throw BuilderError.noSePudoCrear(writer.error?.localizedDescription ?? "")
        }
    }

    private static func renderAspectFill(_ image: UIImage, size: CGSize) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            let scale = max(size.width / image.size.width, size.height / image.size.height)
            let drawSize = CGSize(width: image.size.width * scale,
                                  height: image.size.height * scale)
            let origin = CGPoint(x: (size.width - drawSize.width) / 2,
                                 y: (size.height - drawSize.height) / 2)
            image.draw(in: CGRect(origin: origin, size: drawSize))
        }
    }

    private static func makePixelBuffer(from cgImage: CGImage, size: CGSize) -> CVPixelBuffer? {
        var pixelBuffer: CVPixelBuffer?
        let attributes: [String: Any] = [
            kCVPixelBufferCGImageCompatibilityKey as String: true,
            kCVPixelBufferCGBitmapContextCompatibilityKey as String: true
        ]
        guard CVPixelBufferCreate(
            kCFAllocatorDefault,
            Int(size.width), Int(size.height),
            kCVPixelFormatType_32ARGB,
            attributes as CFDictionary,
            &pixelBuffer
        ) == kCVReturnSuccess, let buffer = pixelBuffer else { return nil }

        CVPixelBufferLockBaseAddress(buffer, [])
        defer { CVPixelBufferUnlockBaseAddress(buffer, []) }

        guard let context = CGContext(
            data: CVPixelBufferGetBaseAddress(buffer),
            width: Int(size.width),
            height: Int(size.height),
            bitsPerComponent: 8,
            bytesPerRow: CVPixelBufferGetBytesPerRow(buffer),
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.noneSkipFirst.rawValue
        ) else { return nil }

        context.draw(cgImage, in: CGRect(origin: .zero, size: size))
        return buffer
    }

    // MARK: - Unión de trozos + música

    private static func joinSegments(
        _ segments: [URL],
        musicURL: URL?,
        outputURL: URL,
        progress: @escaping (Double) -> Void
    ) async throws {
        let composition = AVMutableComposition()
        guard let videoTrack = composition.addMutableTrack(
            withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid)
        else { throw BuilderError.noSePudoCrear("No se pudo preparar el vídeo final.") }
        let originalAudioTrack = composition.addMutableTrack(
            withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid)

        var cursor = CMTime.zero
        for segmentURL in segments {
            let asset = AVURLAsset(url: segmentURL)
            let duration = try await asset.load(.duration)
            let range = CMTimeRange(start: .zero, duration: duration)

            if let sourceVideo = try await asset.loadTracks(withMediaType: .video).first {
                try videoTrack.insertTimeRange(range, of: sourceVideo, at: cursor)
            }
            if let originalAudioTrack,
               let sourceAudio = try await asset.loadTracks(withMediaType: .audio).first {
                try? originalAudioTrack.insertTimeRange(range, of: sourceAudio, at: cursor)
            }
            cursor = CMTimeAdd(cursor, duration)
        }
        let totalDuration = cursor

        var musicTrack: AVMutableCompositionTrack?
        if let musicURL {
            let musicAsset = AVURLAsset(url: musicURL)
            let musicDuration = try await musicAsset.load(.duration)
            if CMTimeGetSeconds(musicDuration) > 0,
               let sourceMusic = try await musicAsset.loadTracks(withMediaType: .audio).first,
               let track = composition.addMutableTrack(
                withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid) {
                // La música se recorta o se repite hasta cubrir todo el vídeo.
                var musicCursor = CMTime.zero
                while CMTimeCompare(musicCursor, totalDuration) < 0 {
                    let remaining = CMTimeSubtract(totalDuration, musicCursor)
                    let chunk = CMTimeMinimum(musicDuration, remaining)
                    try track.insertTimeRange(
                        CMTimeRange(start: .zero, duration: chunk),
                        of: sourceMusic,
                        at: musicCursor
                    )
                    musicCursor = CMTimeAdd(musicCursor, chunk)
                }
                musicTrack = track
            }
        }

        // Si hay música, manda la música; si no, se oye el sonido de las Live.
        let audioMix = AVMutableAudioMix()
        var mixParameters: [AVMutableAudioMixInputParameters] = []
        if let originalAudioTrack {
            let parameters = AVMutableAudioMixInputParameters(track: originalAudioTrack)
            parameters.setVolume(musicTrack == nil ? 1 : 0, at: .zero)
            mixParameters.append(parameters)
        }
        if let musicTrack {
            let parameters = AVMutableAudioMixInputParameters(track: musicTrack)
            parameters.setVolume(1, at: .zero)
            // Fundido suave en el último segundo.
            let totalSeconds = CMTimeGetSeconds(totalDuration)
            if totalSeconds > 2 {
                parameters.setVolumeRamp(
                    fromStartVolume: 1,
                    toEndVolume: 0,
                    timeRange: CMTimeRange(
                        start: CMTime(seconds: totalSeconds - 1, preferredTimescale: 600),
                        duration: CMTime(seconds: 1, preferredTimescale: 600)
                    )
                )
            }
            mixParameters.append(parameters)
        }
        audioMix.inputParameters = mixParameters

        try await export(composition, videoComposition: nil,
                         audioMix: audioMix, to: outputURL, progress: progress)
    }

    // MARK: - Exportación

    private static func export(
        _ asset: AVAsset,
        videoComposition: AVVideoComposition?,
        audioMix: AVAudioMix?,
        to outputURL: URL,
        progress: ((Double) -> Void)?
    ) async throws {
        try? FileManager.default.removeItem(at: outputURL)
        guard let session = AVAssetExportSession(
            asset: asset, presetName: AVAssetExportPresetHighestQuality)
        else { throw BuilderError.noSePudoCrear("La exportación no está disponible.") }

        session.outputURL = outputURL
        session.outputFileType = .mp4
        session.shouldOptimizeForNetworkUse = true
        session.videoComposition = videoComposition
        session.audioMix = audioMix

        let progressTask = Task {
            while !Task.isCancelled {
                progress?(Double(session.progress))
                try? await Task.sleep(nanoseconds: 200_000_000)
            }
        }
        defer { progressTask.cancel() }

        await withCheckedContinuation { continuation in
            session.exportAsynchronously { continuation.resume() }
        }

        guard session.status == .completed else {
            throw BuilderError.noSePudoCrear(session.error?.localizedDescription ?? "")
        }
    }
}
