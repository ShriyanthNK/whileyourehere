import AVFoundation
import PhotosUI
import SwiftUI

/// The words, photo and voice clip of a find. Used right after a talk and by Edit.
struct FindFields: View {
    let findID: UUID
    var showDetails = false
    let person: Person
    @Environment(AppModel.self) private var model
    @State private var photoItem: PhotosPickerItem?
    /// What was picked on our sheet; Apple's screen opens once the sheet has gone.
    @State private var wantsCamera: Bool?
    @State private var choosingSource = false
    @State private var showLibrary = false
    @State private var showCamera = false
    @State private var showRecorder = false
    @State private var problem: MediaProblem?
    @State private var voice = VoiceClips()
    @FocusState private var typingTitle: Bool
    @Environment(\.shortScreen) private var short

    enum MediaProblem { case camera, microphone, photo }

    private var find: Find? { model.state.find(findID) }

    private func text(_ path: WritableKeyPath<Find, String>) -> Binding<String> {
        Binding(get: { find?[keyPath: path] ?? "" },
                set: { value in model.updateFind(findID) { $0[keyPath: path] = value } })
    }

    /// A return means "done", not a new line.
    private func oneParagraph(_ text: Binding<String>) -> Binding<String> {
        Binding(get: { text.wrappedValue }, set: { value in
            if value.contains("\n") { typingTitle = false }
            text.wrappedValue = value.replacing("\n", with: "")
        })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            field("In a few words", text: oneParagraph(text(\.title)), size: 21, lines: short ? 2 : 4)
                .focused($typingTitle)
            if showDetails {
                field("More details", text: text(\.details), size: 17, lines: 5).padding(.top, 14)
            }
            HStack(spacing: 12) {
                tile(find?.photoFile == nil ? "Add a photo" : "Change photo", art: "camera", width: 46, height: 38) {
                    if UIImagePickerController.isSourceTypeAvailable(.camera) { choosingSource = true } else { showLibrary = true }
                }
                tile(find?.audioFile == nil ? "Voice clip" : "New voice clip", art: "mic", width: 34, height: 42) {
                    startVoice()
                }
            }
            .padding(.top, 12)
            BodyText(text: "Recording \(person.name)? Ask if it’s okay first.").padding(.top, 12)
            if let problem { MediaNotice(problem: problem).padding(.top, 12) }
            if let file = find?.photoFile {
                FindPhoto(file: file).padding(.top, 12)
                LinkButton(title: "Remove photo") {
                    model.media.delete(file)
                    model.updateFind(findID) { $0.photoFile = nil }
                }
            }
            if let file = find?.audioFile {
                VoicePlayer(file: file, seconds: find?.audioSeconds ?? 0).padding(.top, 12)
                LinkButton(title: "Remove voice clip") {
                    model.media.delete(file)
                    model.updateFind(findID) { $0.audioFile = nil; $0.audioSeconds = 0 }
                }
            }
        }
        .sheet(isPresented: $choosingSource, onDismiss: openChosenSource) {
            ChoiceSheet(title: "Add a photo", world: model.currentPerson?.world ?? .fridge,
                        choices: [.init(title: "Take a photo") { wantsCamera = true },
                                  .init(title: "Choose from library", fill: .paleTeal, text: .ink) { wantsCamera = false }])
        }
        .photosPicker(isPresented: $showLibrary, selection: $photoItem, matching: .images)
        .onChange(of: photoItem) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) {
                    keep(image)
                } else {
                    problem = .photo
                }
                photoItem = nil
            }
        }
        .fullScreenCover(isPresented: $showCamera) {
            CameraPicker { image in
                showCamera = false
                if let image { keep(image) }
            }
            .ignoresSafeArea()
        }
        .sheet(isPresented: $showRecorder) {
            RecorderSheet { file, seconds in
                showRecorder = false
                guard let file else { return }
                model.media.delete(find?.audioFile)
                model.updateFind(findID) { $0.audioFile = file; $0.audioSeconds = seconds }
            }
        }
    }

    private func field(_ label: String, text: Binding<String>, size: CGFloat, lines: Int) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(label).font(.body(16, heavy: true))
            TextField("", text: text, axis: .vertical)
                .font(.body(size, heavy: true))
                .foregroundStyle(Color.ink)
                .lineLimit(lines, reservesSpace: true)
                .padding(.horizontal, 20).padding(.vertical, 18)
                .background(.white, in: .rect(cornerRadius: 24))
                .accessibilityLabel(label)
                .accessibilityIdentifier(label)
        }
    }

    private func tile(_ title: String, art: String, width: CGFloat, height: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Art(name: art, width: width, height: height)
                Text(title).font(.body(16, heavy: true))
            }
        }
        .buttonStyle(ChunkyButtonStyle(fill: .white, text: .ink, radius: 22, minHeight: short ? 80 : 96))
        .accessibilityIdentifier(title)
    }

    private func keep(_ image: UIImage) {
        guard let name = model.media.savePhoto(image) else {
            problem = .photo
            return
        }
        model.media.delete(find?.photoFile)
        model.updateFind(findID) { $0.photoFile = name }
        problem = nil
    }

    private func openChosenSource() {
        guard let camera = wantsCamera else { return }
        wantsCamera = nil
        if camera { openCamera() } else { showLibrary = true }
    }

    private func openCamera() {
        Task {
            if await AVCaptureDevice.requestAccess(for: .video) { showCamera = true } else { problem = .camera }
        }
    }

    private func startVoice() {
        Task {
            if await VoiceClips.requestPermission() {
                problem = nil
                showRecorder = true
            } else {
                problem = .microphone
            }
        }
    }
}

/// No camera or microphone permission, or a photo that wouldn't load.
struct MediaNotice: View {
    let problem: FindFields.MediaProblem
    @Environment(\.openURL) private var openURL
    @Environment(AppModel.self) private var model

    private var message: String {
        switch problem {
        case .camera: "The camera is off for this app. You can turn it on in iOS Settings."
        case .microphone: "The microphone is off for this app. You can turn it on in iOS Settings."
        case .photo: "That photo didn’t load. Try another one."
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            BodyText(text: message, heavy: true)
            if problem == .photo {
                TellUsLink()
                    .onAppear { model.somethingFailed() }
            } else {
                LinkButton(title: "Open iOS Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }
            }
        }
        .foregroundStyle(Color.ink)
        .padding(14)
        .background(.white, in: .rect(cornerRadius: 20))
    }
}

/// Their photo, framed like a snapshot taped up: white edge, deeper at the bottom.
struct FindPhoto: View {
    let file: String
    @Environment(AppModel.self) private var model

    var body: some View {
        if let image = UIImage(contentsOfFile: model.media.url(file).path) {
            let shape = image.size.width / max(image.size.height, 1)
            Image(uiImage: image).resizable()
                    .aspectRatio(shape, contentMode: .fit)
                    // At most this tall, however the photo was held.
                    .frame(maxWidth: 300 * shape)
                    .clipShape(.rect(cornerRadius: 4))
                    .accessibilityLabel("Your photo")
            .padding([.horizontal, .top], 12)
            .padding(.bottom, 30)
            .background(.white, in: .rect(cornerRadius: 8))
            .shadow(color: .black.opacity(0.18), radius: 8, y: 5)
            .overlay(alignment: .top) {
                Rectangle().fill(Color(hex: 0xFFE9A8).opacity(0.92)).frame(width: 74, height: 24)
                    .rotationEffect(.degrees(-4))
                    .offset(y: -11)
                    .accessibilityHidden(true)
            }
            .rotationEffect(.degrees(1.4))
            .padding(.horizontal, 6).padding(.vertical, 10)
            .frame(maxWidth: .infinity)
        } else {
            VStack(spacing: 4) {
                BodyText(text: "This photo couldn’t be loaded.", heavy: true, centered: true)
                TellUsLink()
            }
            .foregroundStyle(Color.ink)
            .padding(20)
            .background(.white, in: .rect(cornerRadius: 20))
            .onAppear { model.somethingFailed() }
        }
    }
}

struct VoicePlayer: View {
    let file: String
    let seconds: Double
    @Environment(AppModel.self) private var model
    @State private var voice = VoiceClips()
    @State private var failed = false

    var body: some View {
        HStack(spacing: 16) {
            Button {
                if voice.isPlaying { voice.stopPlaying() } else { Task {
                    failed = await !voice.play(model.media.url(file))
                    if failed { model.somethingFailed() }
                } }
            } label: {
                Image(systemName: voice.isPlaying ? "stop.fill" : "play.fill")
                    .font(.title3.weight(.black))
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    .foregroundStyle(.white)
                    .frame(width: 54, height: 54)
                    .background(Color.pink, in: .circle)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(voice.isPlaying ? "Stop voice clip" : "Play voice clip")
            if failed {
                Text("This clip couldn’t be played.").font(.body(16, heavy: true))
            } else {
                Waveform(progress: voice.isPlaying ? voice.progress : 0).frame(height: 40)
            }
            Text(VoiceClips.clock(seconds)).font(.body(16, heavy: true)).monospacedDigit().fixedSize()
        }
        .foregroundStyle(Color.ink)
        .padding(.horizontal, 18).padding(.vertical, 14)
        .background(.white, in: .rect(cornerRadius: 24))
        .onDisappear { voice.stopPlaying() }
        if failed { TellUsLink() }
    }
}

struct Waveform: View {
    let progress: Double
    private let heights: [CGFloat] = [8, 14, 24, 18, 30, 36, 22, 12, 26, 34, 28, 16, 10, 22, 32, 20, 14, 26, 18, 10, 16, 24, 12, 8]

    var body: some View {
        GeometryReader { space in
            HStack(spacing: 3) {
                ForEach(heights.indices, id: \.self) { i in
                    Capsule()
                        .fill(progress > 0 && Double(i) / Double(heights.count) > progress ? Color(hex: 0xA9B8B8) : .ink)
                        .frame(height: heights[i])
                }
            }
            .frame(width: space.size.width, height: space.size.height)
        }
        .accessibilityHidden(true)
    }
}

struct RecorderSheet: View {
    /// The file name and length, or nil if it was thrown away.
    let done: (String?, Double) -> Void
    @Environment(AppModel.self) private var model
    @State private var voice = VoiceClips()
    @State private var name = ""
    @State private var failed = false

    var body: some View {
        VStack(spacing: 18) {
            // Cancel sits up here, away from the button that keeps the clip.
            HStack {
                Color.clear.frame(width: 46, height: 46)
                Heading(text: voice.isRecording ? "Recording" : "Voice clip", size: 28, centered: true)
                CircleButton(kind: .close, label: "Cancel") {
                    if voice.isRecording { _ = voice.stopRecording() }
                    model.media.delete(name.isEmpty ? nil : name)
                    done(nil, 0)
                }
            }
            BodyText(text: "Ask if it’s okay first. Up to 5 minutes.", centered: true)
            Text(VoiceClips.clock(voice.seconds)).font(.head(56)).monospacedDigit()
            if failed {
                BodyText(text: "Recording couldn’t start. Try again.", heavy: true, centered: true)
                TellUsLink()
            }
            Spacer(minLength: 0)
            if voice.isRecording {
                BigButton(title: "Stop and keep it") { keep() }
            } else if voice.seconds > 0 {
                BigButton(title: "Keep it") { keep() }
            } else {
                BigButton(title: "Start recording", fill: .pink, text: .ink) {
                    // A second tap while it starts would begin a second file.
                    guard name.isEmpty || failed else { return }
                    name = model.media.newName("m4a")
                    failed = false
                    Task {
                        failed = await !voice.record(to: model.media.url(name))
                        if failed { model.somethingFailed() }
                    }
                }
            }
        }
        .foregroundStyle(Color.ink)
        .padding(20)
        .padding(.top, 12)
        .presentationDetents([.medium, .large])
        .presentationBackground(Color.paleTeal)
        .interactiveDismissDisabled()
    }

    private func keep() {
        let length = voice.isRecording ? voice.stopRecording() : voice.seconds
        model.media.protect(name)
        done(name, length)
    }
}

struct CameraPicker: UIViewControllerRepresentable {
    let done: (UIImage?) -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ picker: UIImagePickerController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(done: done) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let done: (UIImage?) -> Void
        init(done: @escaping (UIImage?) -> Void) { self.done = done }
        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            done(info[.originalImage] as? UIImage)
        }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { done(nil) }
    }
}

struct SaveFindScreen: View {
    let findID: UUID
    @Environment(AppModel.self) private var model

    var body: some View {
        if let find = model.state.find(findID), let person = model.state.person(find.personID) {
            let world = person.world
            Page(background: world == .fridge ? .yellow : world.background, ink: world.ink, scenery: world.theme.scenery) {
                HStack {
                    // The card already counts, so going back goes home and leaves the note up.
                    CircleButton(kind: .back, label: "Back", color: world.strong) { model.leaveFind() }
                    Spacer()
                }
                Heading(text: "Nice. What’d you find out?", size: 42, world: world).padding(.top, 22)
                BodyText(text: "It already counts. This part’s just for you.", size: 17).padding(.top, 10)
                FindFields(findID: findID, person: person).padding(.top, 22)
                Spacer(minLength: 12)
            } footer: {
                BigButton(title: world.theme.saveButton, fill: world.theme.primary, text: world.theme.onPrimary) {
                    model.go(.itsUp(find: findID))
                }
                LinkButton(title: "Skip, put up a blank note", color: world.ink) {
                    model.go(.itsUp(find: findID))
                }
                .padding(.top, 6)
            }
        }
    }
}

struct EditFindScreen: View {
    let findID: UUID
    @Environment(AppModel.self) private var model

    var body: some View {
        if let find = model.state.find(findID), let person = model.state.person(find.personID) {
            let world = person.world
            Page(background: world.background, ink: world.ink, scenery: world.theme.scenery) {
                HStack {
                    CircleButton(kind: .back, label: "Back", color: world.strong) { model.finishEditing(findID) }
                    Spacer()
                }
                Heading(text: "What’d you find out?", size: 34, world: world).padding(.top, 18)
                FindFields(findID: findID, showDetails: true, person: person).padding(.top, 18)
                Spacer(minLength: 12)
            } footer: {
                BigButton(title: "Save", fill: world.theme.primary, text: world.theme.onPrimary) { model.finishEditing(findID) }
            }
        }
    }
}
