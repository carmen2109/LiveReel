import SwiftUI

/// Qué parte de cada elemento entra en el vídeo: la foto fija o el movimiento Live.
enum ClipMode: String, CaseIterable, Identifiable {
    case foto = "Foto"
    case live = "Live"

    var id: String { rawValue }
}

/// Formato del vídeo final.
enum VideoFormat: String, CaseIterable, Identifiable {
    case vertical = "Vertical 9:16"
    case retrato = "Retrato 4:5"
    case cuadrado = "Cuadrado 1:1"

    var id: String { rawValue }

    var renderSize: CGSize {
        switch self {
        case .vertical: return CGSize(width: 1080, height: 1920)
        case .retrato: return CGSize(width: 1080, height: 1350)
        case .cuadrado: return CGSize(width: 1080, height: 1080)
        }
    }
}

/// Un elemento elegido de la galería.
struct ClipItem: Identifiable {
    let id = UUID()
    /// Foto fija (también sirve como miniatura).
    let image: UIImage
    /// Vídeo de la Live Photo ya extraído por la app, sin que la usuaria
    /// tenga que guardarlo antes. Es nil si la foto no es Live.
    let liveVideoURL: URL?
    /// Duración real del movimiento Live, en segundos.
    let liveDuration: Double
    /// Elección de la usuaria para este elemento.
    var mode: ClipMode

    var isLive: Bool { liveVideoURL != nil }

    /// Duración que ocupará en el vídeo según los ajustes actuales.
    func duration(secondsPerClip: Double, useFullLive: Bool) -> Double {
        if mode == .live, isLive {
            return useFullLive ? liveDuration : min(secondsPerClip, liveDuration)
        }
        return secondsPerClip
    }
}
