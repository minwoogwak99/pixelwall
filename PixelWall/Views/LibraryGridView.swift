import SwiftUI

struct LibraryGridView: View {
    @EnvironmentObject private var libraryVM: LibraryViewModel
    @State private var selectedItem: LibraryItem?

    private let columns = [
        GridItem(.adaptive(minimum: 180, maximum: 280), spacing: 16)
    ]

    var body: some View {
        Group {
            if libraryVM.items.isEmpty {
                emptyState
            } else {
                ScrollView {
                    LazyVGrid(columns: columns, spacing: 16) {
                        ForEach(libraryVM.items) { item in
                            libraryCard(for: item)
                                .onTapGesture { selectedItem = item }
                                .contextMenu {
                                    Button("Delete", role: .destructive) {
                                        libraryVM.delete(item)
                                    }
                                }
                        }
                    }
                    .padding(20)
                }
            }
        }
        .sheet(item: $selectedItem) { item in
            LibraryDetailView(item: item)
        }
        .onAppear {
            libraryVM.load()
        }
    }

    // MARK: - Card

    private func libraryCard(for item: LibraryItem) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            if let image = libraryVM.thumbnail(for: item) {
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(minHeight: 120, maxHeight: 180)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            } else {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.gray.opacity(0.2))
                    .frame(minHeight: 120, maxHeight: 180)
                    .overlay {
                        Image(systemName: "photo")
                            .foregroundStyle(.secondary)
                    }
            }

            Text(item.prompt)
                .font(.caption)
                .lineLimit(2)
                .foregroundStyle(.primary)

            Text(item.savedAt, style: .date)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(8)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 10))
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "photo.on.rectangle.angled")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)
            Text("No saved wallpapers yet")
                .font(.title3)
                .foregroundStyle(.secondary)
            Text("Generate a wallpaper and save it to see it here.")
                .font(.callout)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
