import AVKit
import Photos
import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @State private var clips: [ClipItem] = []
    @State private var secondsPerClip: Double = 1.0
    @State private var useFullLive = false
    @State private var format: VideoFormat = .vertical

    @State private var musicURL: URL?
    @State private var musicName: String?

    @State private var showingPhotoPicker = false
    @State private var showingMusicImporter = false
    @State private var isImporting = false
    @State private var isBuilding = false
    @State private var buildProgress: Double = 0
    @State private var outputURL: URL?
    @State private var player: AVPlayer?
    @State private var errorMessage: String?
    @State private var savedMessage: String?

    private var estimatedSeconds: Double {
        clips.reduce(0) { $0 + $1.duration(secondsPerClip: secondsPerClip, useFullLive: useFullLive) }
    }

    var body: some View {
        NavigationStack {
            List {
                if clips.isEmpty {
                    Section {
                        VStack(alignment: .leading, spacing: 8) {
                            Label("Crea un vídeo con tus fotos", systemImage: "wand.and.stars")
                                .font(.headline)
                            Text("Elige fotos de tu galería y, en cada una, decide si entra la foto fija o el movimiento Live. La app recorta y monta el vídeo sola, sin que guardes antes el vídeo de la Live Photo.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 4)
                    }
                } else {
                    Section {
                        ForEach($clips) { $clip in
                            clipRow(clip: $clip)
                        }
                        .onMove { clips.move(fromOffsets: $0, toOffset: $1) }
                        .onDelete { clips.remove(atOffsets: $0) }
                    } header: {
                        Text("Tus fotos · vídeo de unos \(estimatedSeconds, specifier: "%.1f") s")
                    } footer: {
                        Text("Arrastra con Editar para cambiar el orden. Desliza para quitar una foto.")
                    }
                }

                Section {
                    Button {
                        showingPhotoPicker = true
                    } label: {
                        Label(clips.isEmpty ? "Elegir fotos de la galería" : "Añadir más fotos",
                              systemImage: "photo.on.rectangle.angled")
                    }
                }

                Section("Montaje automático") {
                    Picker("Segundos por foto", selection: $secondsPerClip) {
                        Text("0,5 s").tag(0.5)
                        Text("1 s").tag(1.0)
                        Text("1,5 s").tag(1.5)
                        Text("2 s").tag(2.0)
                        Text("3 s").tag(3.0)
                    }
                    Toggle("Usar el movimiento Live completo", isOn: $useFullLive)
                    Picker("Formato", selection: $format) {
                        ForEach(VideoFormat.allCases) { format in
                            Text(format.rawValue).tag(format)
                        }
                    }
                }

                Section {
                    if let musicName {
                        HStack {
                            Label(musicName, systemImage: "music.note")
                                .lineLimit(1)
                            Spacer()
                            Button("Quitar", role: .destructive) {
                                musicURL = nil
                                self.musicName = nil
                            }
                        }
                    }
                    Button {
                        showingMusicImporter = true
                    } label: {
                        Label(musicName == nil ? "Añadir música" : "Cambiar música",
                              systemImage: "music.note.list")
                    }
                } header: {
                    Text("Música")
                } footer: {
                    Text("Elige una canción de tus archivos. Si prefieres una de Instagram o TikTok, crea el vídeo sin música y añádela allí al publicarlo.")
                }

                Section {
                    Button {
                        createVideo()
                    } label: {
                        if isBuilding {
                            HStack {
                                ProgressView()
                                Text("Creando tu vídeo… \(Int(buildProgress * 100)) %")
                            }
                        } else {
                            Label("Crear vídeo", systemImage: "film")
                                .font(.headline)
                        }
                    }
                    .disabled(clips.isEmpty || isBuilding || isImporting)

                    if isBuilding {
                        ProgressView(value: buildProgress)
                    }
                }

                if let outputURL {
                    Section("Tu vídeo") {
                        if let player {
                            VideoPlayer(player: player)
                                .aspectRatio(9 / 16, contentMode: .fit)
                                .frame(maxHeight: 420)
                        }
                        Button {
                            saveToPhotos(outputURL)
                        } label: {
                            Label("Guardar en Fotos", systemImage: "square.and.arrow.down")
                        }
                        ShareLink(item: outputURL) {
                            Label("Compartir", systemImage: "square.and.arrow.up")
                        }
                        if let savedMessage {
                            Text(savedMessage)
                                .font(.subheadline)
                                .foregroundStyle(.green)
                        }
                    }
                }
            }
            .navigationTitle("LiveReel")
            .toolbar {
                if !clips.isEmpty {
                    EditButton()
                }
            }
            .overlay {
                if isImporting {
                    ProgressView("Preparando tus fotos…")
                        .padding()
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
                }
            }
            .sheet(isPresented: $showingPhotoPicker) {
                PhotoPicker(
                    onStart: { isImporting = true },
                    onPick: { newClips in
                        clips.append(contentsOf: newClips)
                        isImporting = false
                        outputURL = nil
                        savedMessage = nil
                    }
                )
                .ignoresSafeArea()
            }
            .fileImporter(
                isPresented: $showingMusicImporter,
                allowedContentTypes: [.audio],
                allowsMultipleSelection: false
            ) { result in
                importMusic(result)
            }
            .alert("Algo no salió bien", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("Vale", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    // MARK: - Fila de cada foto

    @ViewBuilder
    private func clipRow(clip: Binding<ClipItem>) -> some View {
        HStack(spacing: 12) {
            ZStack(alignment: .topLeading) {
                Image(uiImage: clip.wrappedValue.image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 54, height: 72)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                if clip.wrappedValue.isLive {
                    Text("LIVE")
                        .font(.caption2.bold())
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(.black.opacity(0.65), in: Capsule())
                        .foregroundStyle(.white)
                        .padding(4)
                }
            }

            VStack(alignment: .leading, spacing: 6) {
                if clip.wrappedValue.isLive {
                    Picker("Qué entra en el vídeo", selection: clip.mode) {
                        ForEach(ClipMode.allCases) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    Text(clip.wrappedValue.mode == .live
                         ? "Entra el movimiento, recortado solo."
                         : "Entra solo la foto fija.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    Text("Foto fija")
                        .font(.subheadline)
                    Text("Esta foto no tiene movimiento Live.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 2)
    }

    // MARK: - Acciones

    private func importMusic(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            let needsAccess = url.startAccessingSecurityScopedResource()
            defer { if needsAccess { url.stopAccessingSecurityScopedResource() } }

            let destination = FileManager.default.temporaryDirectory
                .appendingPathComponent("musica-\(UUID().uuidString)-\(url.lastPathComponent)")
            do {
                try FileManager.default.copyItem(at: url, to: destination)
                musicURL = destination
                musicName = url.deletingPathExtension().lastPathComponent
            } catch {
                errorMessage = "No se pudo leer esa canción."
            }
        case .failure:
            errorMessage = "No se pudo leer esa canción."
        }
    }

    private func createVideo() {
        isBuilding = true
        buildProgress = 0
        outputURL = nil
        player = nil
        savedMessage = nil

        let settings = VideoBuilder.Settings(
            secondsPerClip: secondsPerClip,
            useFullLive: useFullLive,
            renderSize: format.renderSize,
            musicURL: musicURL
        )
        let clipsToBuild = clips

        Task {
            do {
                let url = try await VideoBuilder.build(clips: clipsToBuild, settings: settings) { value in
                    Task { @MainActor in buildProgress = value }
                }
                await MainActor.run {
                    outputURL = url
                    player = AVPlayer(url: url)
                    isBuilding = false
                }
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    isBuilding = false
                }
            }
        }
    }

    private func saveToPhotos(_ url: URL) {
        Task {
            let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
            guard status == .authorized || status == .limited else {
                await MainActor.run {
                    errorMessage = "LiveReel necesita permiso para guardar el vídeo en Fotos. Puedes darlo en Ajustes."
                }
                return
            }
            do {
                try await PHPhotoLibrary.shared().performChanges {
                    PHAssetCreationRequest.creationRequestForAssetFromVideo(atFileURL: url)
                }
                await MainActor.run { savedMessage = "Guardado en tu galería de Fotos." }
            } catch {
                await MainActor.run {
                    errorMessage = "No se pudo guardar en Fotos."
                }
            }
        }
    }
}

#Preview {
    ContentView()
}
