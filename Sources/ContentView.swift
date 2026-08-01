import SwiftUI
import PhotosUI
import AppFactoryKit

// AI Headshot Generator — pick a selfie, get a studio headshot. The generation
// runs on-device (Vision + Core Image); premium unlocks all studio styles and
// full-resolution saving. Swap OnDeviceHeadshotService → RemoteHeadshotService
// to back it with a real generative model.
struct ContentView: View {
    @EnvironmentObject private var factory: AppFactory

    private let service: HeadshotGenerating = OnDeviceHeadshotService()

    @State private var pickerItem: PhotosPickerItem?
    @State private var inputImage: UIImage?
    @State private var outputImage: UIImage?
    @State private var style: HeadshotStyle = .all[0]
    @State private var isProcessing = false
    @State private var errorText: String?
    // Variable reward (../PLAYBOOK.md, pattern 5): reveal each result with a
    // spring scale+opacity, celebrate the first shot per selfie with a haptic.
    @State private var resultRevealed = false
    @State private var hasCelebrated = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    preview
                    stylePicker
                    actions
                    if let errorText {
                        Text(errorText).font(.footnote).foregroundStyle(.red)
                    }
                }
                .padding(20)
            }
            .navigationTitle("AI Headshot")
            .toolbar {
                if !factory.subscriptions.isSubscribed {
                    Button("Pro") { factory.presentPaywall(placement: "toolbar") }
                }
            }
        }
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            Task { await load(item) }
        }
    }

    private var preview: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18).fill(.quaternary)
            if let outputImage {
                Image(uiImage: outputImage).resizable().scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                    .scaleEffect(resultRevealed ? 1 : 0.9)
                    .opacity(resultRevealed ? 1 : 0)
                    .overlay(alignment: .top) {
                        if resultRevealed {
                            Label("Best shot", systemImage: "sparkles")
                                .font(.caption.bold())
                                .padding(.horizontal, 10).padding(.vertical, 5)
                                .background(.ultraThinMaterial, in: Capsule())
                                .padding(.top, 10)
                        }
                    }
            } else if let inputImage {
                Image(uiImage: inputImage).resizable().scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                    .opacity(0.85)
            } else {
                VStack(spacing: 10) {
                    Image(systemName: "person.crop.square.badge.camera")
                        .font(.system(size: 56)).foregroundStyle(.purple)
                    Text("Pick a selfie to start").foregroundStyle(.secondary)
                }
            }
            if isProcessing { ProgressView().controlSize(.large) }
        }
        .frame(height: 360)
    }

    private var stylePicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(HeadshotStyle.all) { s in
                    Button {
                        selectStyle(s)
                    } label: {
                        VStack(spacing: 6) {
                            LinearGradient(colors: [Color(s.top), Color(s.bottom)],
                                           startPoint: .top, endPoint: .bottom)
                                .frame(width: 54, height: 54)
                                .clipShape(Circle())
                                .overlay(Circle().strokeBorder(.white, lineWidth: style == s ? 3 : 0))
                                .overlay(alignment: .topTrailing) {
                                    if s.isPremium && !factory.subscriptions.isSubscribed {
                                        Image(systemName: "lock.fill").font(.system(size: 11))
                                            .padding(4).background(.ultraThinMaterial, in: Circle())
                                    }
                                }
                            Text(s.name).font(.caption2)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 4)
        }
    }

    private var actions: some View {
        VStack(spacing: 12) {
            PhotosPicker(selection: $pickerItem, matching: .images) {
                Label(inputImage == nil ? "Choose Selfie" : "Choose Another", systemImage: "photo")
                    .frame(maxWidth: .infinity, minHeight: 50)
            }
            .buttonStyle(.bordered)

            Button {
                Task { await generate() }
            } label: {
                Label("Generate Headshot", systemImage: "wand.and.stars")
                    .frame(maxWidth: .infinity, minHeight: 52)
            }
            .buttonStyle(.borderedProminent)
            .tint(.purple)
            .disabled(inputImage == nil || isProcessing)

            if outputImage != nil {
                Button {
                    factory.requirePremium(feature: "save_headshot") { saveToPhotos() }
                } label: {
                    Label("Save to Photos", systemImage: "square.and.arrow.down")
                        .frame(maxWidth: .infinity, minHeight: 50)
                }
                .buttonStyle(.bordered)
            }
        }
    }

    private func selectStyle(_ s: HeadshotStyle) {
        if s.isPremium && !factory.subscriptions.isSubscribed {
            factory.presentPaywall(placement: "style_\(s.id)")
            return
        }
        style = s
        if inputImage != nil { Task { await generate() } }
    }

    private func load(_ item: PhotosPickerItem) async {
        errorText = nil
        if let data = try? await item.loadTransferable(type: Data.self), let img = UIImage(data: data) {
            inputImage = img
            outputImage = nil
            resultRevealed = false
            hasCelebrated = false
        } else {
            errorText = "Couldn't load that photo."
        }
    }

    private func generate() async {
        guard let inputImage else { return }
        isProcessing = true; errorText = nil
        defer { isProcessing = false }
        do {
            resultRevealed = false
            outputImage = try await service.generate(from: inputImage, style: style)
            // Progressive reveal; success haptic when the best shot lands
            // (../PLAYBOOK.md, pattern 5 — anticipation, not loss aversion).
            withAnimation(.spring(duration: 0.55).delay(0.15), completionCriteria: .logicallyComplete) {
                resultRevealed = true
            } completion: {
                if !hasCelebrated {
                    hasCelebrated = true
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                }
            }
        } catch HeadshotError.noPerson {
            errorText = "No person detected — try a clear selfie."
        } catch {
            errorText = "Generation failed. Try another photo."
        }
    }

    private func saveToPhotos() {
        guard let outputImage else { return }
        UIImageWriteToSavedPhotosAlbum(outputImage, nil, nil, nil)
    }
}
