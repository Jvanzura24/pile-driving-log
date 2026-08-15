import Foundation
import Observation
#if os(Android)
import SkipFuse
#endif

/// Persists piles, the pile index, and DOT reference notes as JSON
/// files in the app's Documents directory. All data is local to this device.
@MainActor
@Observable
final class PileStore {
    private(set) var index: [PileMeta] = []
    var specNotesByAgency: [DOTAgency: [SpecNote]] = [:]
    private(set) var lastPersistenceError: String?

    let fm = FileManager.default

    var docsURL: URL {
        fm.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }
    var pilesDir: URL { docsURL.appendingPathComponent("piles", isDirectory: true) }
    var indexURL: URL { docsURL.appendingPathComponent("pile-index.json") }
    var notesURL: URL { docsURL.appendingPathComponent("spec-notes.json") }
    var legacyNotesURL: URL { docsURL.appendingPathComponent("spec-711-notes.json") }

    init() {
        do {
            try fm.createDirectory(at: pilesDir, withIntermediateDirectories: true)
        } catch {
            reportPersistenceError("The local storage folder could not be created.", error: error)
        }
        if let data = try? Data(contentsOf: indexURL),
           let decoded = try? JSONDecoder().decode([PileMeta].self, from: data) {
            index = decoded
        }
        if let data = try? Data(contentsOf: notesURL),
           let decoded = try? JSONDecoder().decode([DOTAgency: [SpecNote]].self, from: data) {
            specNotesByAgency = decoded
        } else if let data = try? Data(contentsOf: legacyNotesURL),
                  let decoded = try? JSONDecoder().decode([SpecNote].self, from: data) {
            specNotesByAgency[.scdot] = decoded
        } else {
            specNotesByAgency[.scdot] = SpecNote.seed(for: .scdot)
        }
        #if DEBUG && canImport(UIKit)
        seedDemoDataIfRequested()
        #endif
    }

    func pileURL(_ id: String) -> URL {
        pilesDir.appendingPathComponent("\(id).json")
    }

    func loadPile(id: String) -> Pile? {
        guard let data = try? Data(contentsOf: pileURL(id)) else { return nil }
        guard var pile = try? JSONDecoder().decode(Pile.self, from: data) else { return nil }
        if pile.dotAgency == .tdot, pile.formData.tdot.isEmpty {
            pile.formData.tdot = pile.formData.gdot
        }
        return pile
    }

    @discardableResult
    func save(_ pile: Pile) -> Bool {
        let url = pileURL(pile.id)
        let originalData: Data?
        do {
            originalData = fm.fileExists(atPath: url.path) ? try Data(contentsOf: url) : nil
        } catch {
            reportPersistenceError("The previous local copy could not be read, so it was not overwritten.", error: error)
            return false
        }
        var updatedIndex = index
        let meta = PileMeta(pile)
        if let i = updatedIndex.firstIndex(where: { $0.id == pile.id }) {
            updatedIndex[i] = meta
        } else {
            updatedIndex.insert(meta, at: 0)
        }

        do {
            let pileData = try JSONEncoder().encode(pile)
            let indexData = try JSONEncoder().encode(updatedIndex)
            try pileData.write(to: url, options: .atomic)
            try indexData.write(to: indexURL, options: .atomic)
            index = updatedIndex
            lastPersistenceError = nil
            return true
        } catch {
            // Keep the pile file and its index in the same logical state. If the
            // index write fails, restore the previous record (or remove a newly
            // created record) before reporting the failed save.
            do {
                if let originalData {
                    try originalData.write(to: url, options: .atomic)
                } else if fm.fileExists(atPath: url.path) {
                    try fm.removeItem(at: url)
                }
            } catch {
                reportPersistenceError("This pile could not be saved, and its previous local copy could not be restored.", error: error)
                return false
            }
            reportPersistenceError("This pile could not be saved. Your latest changes may not be on disk.", error: error)
            return false
        }
    }

    @discardableResult
    func delete(id: String) -> Bool {
        let url = pileURL(id)
        let originalData: Data?
        do {
            originalData = fm.fileExists(atPath: url.path) ? try Data(contentsOf: url) : nil
        } catch {
            reportPersistenceError("This pile could not be read, so it was not deleted.", error: error)
            return false
        }
        var updatedIndex = index
        updatedIndex.removeAll { $0.id == id }

        do {
            if fm.fileExists(atPath: url.path) {
                try fm.removeItem(at: url)
            }
            let indexData = try JSONEncoder().encode(updatedIndex)
            try indexData.write(to: indexURL, options: .atomic)
            index = updatedIndex
            lastPersistenceError = nil
            return true
        } catch {
            // If deleting the index fails after removing the record, restore the
            // record so the on-disk index never points at a missing pile.
            if !fm.fileExists(atPath: url.path), let originalData {
                do {
                    try originalData.write(to: url, options: .atomic)
                } catch {
                    reportPersistenceError("This pile could not be deleted, and its local backup could not be restored.", error: error)
                    return false
                }
            }
            reportPersistenceError("This pile could not be deleted.", error: error)
            return false
        }
    }

    func clearPersistenceError() {
        lastPersistenceError = nil
    }

    private func reportPersistenceError(_ message: String, error: Error) {
        lastPersistenceError = message
        print("PileStore persistence error: \(error)")
    }

    func specNotes(for agency: DOTAgency) -> [SpecNote] {
        specNotesByAgency[agency] ?? SpecNote.seed(for: agency)
    }

    func addSpecNote(_ text: String, for agency: DOTAgency) {
        var notes = specNotes(for: agency)
        notes.append(SpecNote(text: text))
        specNotesByAgency[agency] = notes
        saveSpecNotes()
    }

    func updateSpecNote(id: String, text: String, for agency: DOTAgency) {
        var notes = specNotes(for: agency)
        guard let i = notes.firstIndex(where: { $0.id == id }) else { return }
        notes[i].text = text
        specNotesByAgency[agency] = notes
        saveSpecNotes()
    }

    func deleteSpecNote(id: String, for agency: DOTAgency) {
        var notes = specNotes(for: agency)
        notes.removeAll { $0.id == id }
        specNotesByAgency[agency] = notes
        saveSpecNotes()
    }

    func saveSpecNotes() {
        if let data = try? JSONEncoder().encode(specNotesByAgency) {
            try? data.write(to: notesURL, options: .atomic)
        }
    }
}
