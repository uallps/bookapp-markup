#if Notas
import Foundation

/// Dónde guarda el plugin sus notas y citas. Mismo patrón que `StorageProvider`.
protocol NotesStorageProvider {
    func loadNotes() async throws -> [BookNote]
    func saveNotes(_ notes: [BookNote]) async throws
}

/// Guarda las notas en su propio fichero, `notes.json`, junto a `books.json`.
final class JSONNotesStorageProvider: NotesStorageProvider {
    private let fileURL: URL

    init(filename: String = "notes.json") {
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        fileURL = documents.appendingPathComponent(filename)
    }

    func loadNotes() async throws -> [BookNote] {
        let data = try Data(contentsOf: fileURL)
        return try JSONDecoder().decode([BookNote].self, from: data)
    }

    func saveNotes(_ notes: [BookNote]) async throws {
        let data = try JSONEncoder().encode(notes)
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try data.write(to: fileURL)
    }
}
#endif

