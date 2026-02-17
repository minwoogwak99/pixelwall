import SwiftUI

struct LibraryDetailView: View {
    let item: LibraryItem
    @EnvironmentObject private var libraryVM: LibraryViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 16) {
            if let image = libraryVM.thumbnail(for: item) {
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .shadow(color: .black.opacity(0.15), radius: 16, y: 6)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text(item.prompt)
                    .font(.body)
                LabeledContent("Pixel Size", value: "\(Int(item.pixelBlockSize))")
                LabeledContent("Saved", value: item.savedAt.formatted())
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            HStack {
                Button("Set as Wallpaper") {
                    setAsWallpaper()
                }

                Spacer()

                Button("Close") { dismiss() }
            }
        }
        .padding(24)
        .frame(minWidth: 400, minHeight: 300)
    }

    private func setAsWallpaper() {
        let url = item.imageURL(in: WallpaperGenConfig.libraryDirectory)
        Task {
            try? await WallpaperService().setWallpaper(from: url)
        }
    }
}
