import AVFoundation
import Photos
import PhotosUI
import SwiftUI
import UIKit

/// Selector de fotos del sistema. Muestra fotos y Live Photos, permite
/// elegir varias en orden y entrega cada elemento ya preparado:
/// foto fija + (si es Live) el vídeo del movimiento extraído por la app.
struct PhotoPicker: UIViewControllerRepresentable {
    var onStart: () -> Void
    var onPick: ([ClipItem]) -> Void

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var configuration = PHPickerConfiguration(photoLibrary: .shared())
        configuration.filter = .any(of: [.images, .livePhotos])
        configuration.selection = .ordered
        configuration.selectionLimit = 0 // sin límite
        configuration.preferredAssetRepresentationMode = .current

        let picker = PHPickerViewController(configuration: configuration)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(onStart: onStart, onPick: onPick)
    }

    final class Coordinator: NSObject, PHPickerViewControllerDelegate {
        private let onStart: () -> Void
        private let onPick: ([ClipItem]) -> Void

        init(onStart: @escaping () -> Void, onPick: @escaping ([ClipItem]) -> Void) {
            self.onStart = onStart
            self.onPick = onPick
        }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            picker.dismiss(animated: true)
            guard !results.isEmpty else { return }
            onStart()

            Task {
                var items: [ClipItem] = []
                // En orden, para respetar el orden elegido en la galería.
                for result in results {
                    if let item = await Self.loadItem(from: result) {
                        items.append(item)
                    }
                }
                let loaded = items
                await MainActor.run { onPick(loaded) }
            }
        }

        // MARK: - Carga de cada elemento

        private static func loadItem(from result: PHPickerResult) async -> ClipItem? {
            let provider = result.itemProvider

            guard let image = await loadImage(from: provider) else { return nil }

            var liveVideoURL: URL?
            var liveDuration: Double = 0

            // Si es una Live Photo, el sistema entrega el objeto Live completo:
            // de ahí extraemos su vídeo sin que la usuaria guarde nada antes.
            if provider.canLoadObject(ofClass: PHLivePhoto.self),
               let livePhoto = await loadLivePhoto(from: provider),
               let url = await extractPairedVideo(from: livePhoto) {
                liveVideoURL = url
                let asset = AVURLAsset(url: url)
                if let duration = try? await asset.load(.duration) {
                    liveDuration = CMTimeGetSeconds(duration)
                }
            }

            return ClipItem(
                image: image,
                liveVideoURL: liveVideoURL,
                liveDuration: liveDuration,
                mode: liveVideoURL != nil ? .live : .foto
            )
        }

        private static func loadImage(from provider: NSItemProvider) async -> UIImage? {
            await withCheckedContinuation { continuation in
                provider.loadObject(ofClass: UIImage.self) { object, _ in
                    continuation.resume(returning: object as? UIImage)
                }
            }
        }

        private static func loadLivePhoto(from provider: NSItemProvider) async -> PHLivePhoto? {
            await withCheckedContinuation { continuation in
                provider.loadObject(ofClass: PHLivePhoto.self) { object, _ in
                    continuation.resume(returning: object as? PHLivePhoto)
                }
            }
        }

        /// Escribe el vídeo que acompaña a la Live Photo en un archivo temporal.
        private static func extractPairedVideo(from livePhoto: PHLivePhoto) async -> URL? {
            let resources = PHAssetResource.assetResources(for: livePhoto)
            guard let videoResource = resources.first(where: { $0.type == .fullSizePairedVideo })
                    ?? resources.first(where: { $0.type == .pairedVideo })
            else { return nil }

            let fileURL = FileManager.default.temporaryDirectory
                .appendingPathComponent("live-\(UUID().uuidString).mov")

            let options = PHAssetResourceRequestOptions()
            options.isNetworkAccessAllowed = true // por si está en iCloud

            return await withCheckedContinuation { continuation in
                PHAssetResourceManager.default().writeData(
                    for: videoResource,
                    toFile: fileURL,
                    options: options
                ) { error in
                    continuation.resume(returning: error == nil ? fileURL : nil)
                }
            }
        }
    }
}
