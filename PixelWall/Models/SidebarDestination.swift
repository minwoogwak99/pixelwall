import Foundation

enum SidebarDestination: String, CaseIterable, Identifiable {
    case home
    case library

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: return "Home"
        case .library: return "Library"
        }
    }

    var systemImage: String {
        switch self {
        case .home: return "house"
        case .library: return "photo.on.rectangle.angled"
        }
    }
}
