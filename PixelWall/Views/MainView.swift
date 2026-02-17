import SwiftUI

struct MainView: View {
    @EnvironmentObject private var viewModel: GenerationViewModel
    @EnvironmentObject private var libraryVM: LibraryViewModel
    @State private var showExamples = false
    @State private var savedToLibrary = false

    private let examplePromptTexts = [
        "A cozy cabin in snowy mountains at sunset",
        "Underwater city with glowing coral and fish",
        "Floating islands with waterfalls in a pastel sky",
        "A neon-lit cyberpunk alley on a rainy night",
        "Enchanted forest with mushrooms and fireflies",
    ]

    var body: some View {
        ZStack {
            // Background
            Color(nsColor: .windowBackgroundColor)
                .ignoresSafeArea()

            if let image = viewModel.previewImage {
                // --- Image preview mode ---
                previewMode(image: image)
            } else {
                // --- Prompt input mode ---
                inputMode
            }
        }
        .frame(minWidth: 600, minHeight: 480)
        .onAppear {
            viewModel.loadModelOnLaunch()
        }
        .onChange(of: viewModel.latestResult) {
            savedToLibrary = false
        }
    }

    // MARK: - Input Mode (centered prompt)

    private var inputMode: some View {
        VStack(spacing: 24) {
            Spacer()

            Text("PixelWall")
                .font(.system(size: 42, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)

            promptBar

            examplePrompts

            statusLine

            Spacer()
        }
        .padding(40)
    }

    // MARK: - Example Prompts

    private var examplePrompts: some View {
        FlowLayout(spacing: 8) {
            ForEach(Array(examplePromptTexts.enumerated()), id: \.offset) { index, text in
                Button {
                    viewModel.prompt = text
                } label: {
                    Text(text)
                        .font(.caption)
                        .lineLimit(1)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(.ultraThinMaterial, in: Capsule())
                        .overlay(Capsule().stroke(Color.primary.opacity(0.08)))
                }
                .buttonStyle(.plain)
                .opacity(showExamples ? 1 : 0)
                .offset(y: showExamples ? 0 : 8)
                .animation(
                    .spring(response: 0.4, dampingFraction: 0.7).delay(Double(index) * 0.06),
                    value: showExamples
                )
            }
        }
        .frame(maxWidth: 560)
        .onAppear { showExamples = true }
    }

    // MARK: - Status Line

    private var statusLine: some View {
        Group {
            if !viewModel.modelReady && viewModel.modelError == nil {
                VStack(spacing: 4) {
                    HStack(spacing: 8) {
                        ProgressView()
                            .controlSize(.small)
                        Text("Loading model...")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                    Text("This may take longer on lower-spec machines")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            } else if let error = viewModel.modelError {
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.red)
                    Text(error)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            } else {
                Text(" ")
                    .font(.callout)
            }
        }
        .frame(height: 20)
    }

    // MARK: - Prompt Bar

    private var promptBar: some View {
        HStack(spacing: 0) {
            TextField("Describe your wallpaper...", text: $viewModel.prompt)
                .textFieldStyle(.plain)
                .font(.title3)
                .padding(.leading, 20)
                .onSubmit {
                    viewModel.generateWallpaper()
                }

            Spacer(minLength: 8)

            if viewModel.status.isBusy {
                ProgressView()
                    .controlSize(.small)
                    .frame(width: 36, height: 36)
                    .padding(.trailing, 6)
            } else {
                Button {
                    viewModel.generateWallpaper()
                } label: {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 36, height: 36)
                        .background(
                            Circle()
                                .fill(viewModel.canGenerate ? Color.accentColor : Color.gray.opacity(0.3))
                        )
                }
                .buttonStyle(.plain)
                .disabled(!viewModel.canGenerate)
                .padding(.trailing, 6)
            }
        }
        .frame(height: 48)
        .background {
            Capsule().fill(.ultraThinMaterial)
                .overlay {
                    if viewModel.status.isBusy {
                        GeometryReader { geo in
                            Capsule()
                                .fill(Color.accentColor.opacity(0.2))
                                .frame(width: geo.size.width * viewModel.status.progress)
                                .animation(.easeInOut(duration: 0.3), value: viewModel.status.progress)
                        }
                        .clipShape(Capsule())
                    }
                }
        }
        .shadow(color: .black.opacity(0.08), radius: 12, y: 4)
        .frame(maxWidth: 560)
    }

    // MARK: - Preview Mode (image + floating controls)

    private func previewMode(image: NSImage) -> some View {
        VStack(spacing: 0) {
            // Image preview with new button overlay
            ZStack(alignment: .topTrailing) {
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .shadow(color: .black.opacity(0.15), radius: 16, y: 6)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                Button {
                    withAnimation(.easeInOut(duration: 0.25)) {
                        viewModel.startFresh()
                    }
                } label: {
                    Label("New", systemImage: "plus")
                        .font(.callout.weight(.medium))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(.ultraThinMaterial, in: Capsule())
                }
                .buttonStyle(.plain)
                .padding(8)
            }
            .padding(.horizontal, 24)
            .padding(.top, 24)
            .padding(.bottom, 16)

            // Bottom bar: prompt + pixel control
            HStack(spacing: 12) {
                // Prompt input
                promptBar

                // Pixel stepper
                pixelControl

                // Action buttons
                actionButtons
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
    }

    // MARK: - Pixel Control

    private var pixelControl: some View {
        HStack(spacing: 6) {
            Image(systemName: "square.grid.3x3.fill")
                .font(.caption)
                .foregroundStyle(.secondary)
            Slider(
                value: Binding(
                    get: { Double(viewModel.pixelBlockSize) },
                    set: {
                        viewModel.pixelBlockSize = Float($0)
                        viewModel.rerenderPixelStyle()
                    }
                ),
                in: Double(WallpaperGenConfig.minBlockSize)...Double(WallpaperGenConfig.maxBlockSize),
                step: 1
            )
            .frame(width: 80)
            Text("\(Int(viewModel.pixelBlockSize))")
                .font(.callout.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 18)
        }
        .padding(.horizontal, 14)
        .frame(height: 48)
        .background(.ultraThinMaterial, in: Capsule())
        .shadow(color: .black.opacity(0.08), radius: 8, y: 2)
    }

    // MARK: - Save to Library

    private func saveToLibrary() {
        guard let image = viewModel.previewImage,
              let result = viewModel.latestResult else { return }
        libraryVM.saveToLibrary(
            image: image,
            prompt: result.request.prompt,
            pixelBlockSize: result.pixelBlockSize
        )
        withAnimation { savedToLibrary = true }
    }

    // MARK: - Action Buttons

    private var actionButtons: some View {
        HStack(spacing: 12) {
            Button { saveToLibrary() } label: {
                Image(systemName: savedToLibrary ? "checkmark" : "bookmark")
            }
            .buttonStyle(.plain)
            .disabled(savedToLibrary)
            .help(savedToLibrary ? "Saved to Library" : "Save to Library")

            Button { viewModel.copyPreviewToClipboard() } label: {
                Image(systemName: "doc.on.doc")
            }
            .buttonStyle(.plain)
            .help("Copy to clipboard")

            Button { viewModel.saveCurrentImage() } label: {
                Image(systemName: "square.and.arrow.down")
            }
            .buttonStyle(.plain)
            .help("Save image")

            Button { viewModel.setAsWallpaper() } label: {
                Image(systemName: "desktopcomputer")
            }
            .buttonStyle(.plain)
            .help("Set as wallpaper")
        }
        .padding(.horizontal, 14)
        .frame(height: 48)
        .background(.ultraThinMaterial, in: Capsule())
        .shadow(color: .black.opacity(0.08), radius: 8, y: 2)
    }
}
