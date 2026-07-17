import Combine
import Foundation

/// Persists piles, the pile index, and the Section 711 spec notes as JSON
/// files in the app's Documents directory. All data is local to this device.
@MainActor
final class PileStore: ObservableObject {
    @Published private(set) var index: [PileMeta] = []
    @Published var specNotes: [SpecNote] = []

    private let fm = FileManager.default

    private var docsURL: URL {
        fm.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }
    private var pilesDir: URL { docsURL.appendingPathComponent("piles", isDirectory: true) }
    private var indexURL: URL { docsURL.appendingPathComponent("pile-index.json") }
    private var notesURL: URL { docsURL.appendingPathComponent("spec-711-notes.json") }

    init() {
        try? fm.createDirectory(at: pilesDir, withIntermediateDirectories: true)
        if let data = try? Data(contentsOf: indexURL),
           let decoded = try? JSONDecoder().decode([PileMeta].self, from: data) {
            index = decoded
        }
        if let data = try? Data(contentsOf: notesURL),
           let decoded = try? JSONDecoder().decode([SpecNote].self, from: data) {
            specNotes = decoded
        } else {
            specNotes = SpecNote.seed
        }
        #if DEBUG
        seedDemoDataIfRequested()
        #endif
    }

    private func pileURL(_ id: String) -> URL {
        pilesDir.appendingPathComponent("\(id).json")
    }

    func loadPile(id: String) -> Pile? {
        guard let data = try? Data(contentsOf: pileURL(id)) else { return nil }
        return try? JSONDecoder().decode(Pile.self, from: data)
    }

    func save(_ pile: Pile) {
        if let data = try? JSONEncoder().encode(pile) {
            try? data.write(to: pileURL(pile.id), options: .atomic)
        }
        let meta = PileMeta(pile)
        if let i = index.firstIndex(where: { $0.id == pile.id }) {
            index[i] = meta
        } else {
            index.insert(meta, at: 0)
        }
        saveIndex()
    }

    func delete(id: String) {
        try? fm.removeItem(at: pileURL(id))
        index.removeAll { $0.id == id }
        saveIndex()
    }

    private func saveIndex() {
        if let data = try? JSONEncoder().encode(index) {
            try? data.write(to: indexURL, options: .atomic)
        }
    }

    func saveSpecNotes() {
        if let data = try? JSONEncoder().encode(specNotes) {
            try? data.write(to: notesURL, options: .atomic)
        }
    }
}
