#if Notas
import Foundation
import Observation
import SwiftUI

/// Plugin completo de Notas y Citas:
/// - `DataPlugin`: persiste en `notes.json` y borra en cascada al eliminar un libro.
/// - `ViewPlugin`: aporta `BookNotesPageView` como página derecha del libro abierto.
@Observable
final class NotesPlugin: DataPlugin, ViewPlugin {
    let id = "f2-notas"
    let name = "Notas y citas"
    let summary = "Habilita el cuaderno de notas y citas en la página derecha de cada libro."

    private(set) var notes: [BookNote] = [] {
        didSet {
            if !isLoading { save() }
        }
    }

    @ObservationIgnored private let storageProvider: NotesStorageProvider
    @ObservationIgnored private var loaded = false
    @ObservationIgnored private var isLoading = false

    init(storageProvider: NotesStorageProvider = JSONNotesStorageProvider()) {
        self.storageProvider = storageProvider
        Task { await loadNotes() }
    }

    /// Carga las notas guardadas una sola vez. Si no hay fichero aún, la lista queda vacía.
    func loadNotes() async {
        guard !loaded else { return }
        loaded = true
        do {
            let loadedNotes = try await storageProvider.loadNotes()
            isLoading = true
            defer { isLoading = false }
            notes = loadedNotes
        } catch {
            print("No se han cargado notas: \(error)")
        }
    }

    /// Notas y citas de un libro ordenadas de más reciente a más antigua.
    func notes(for bookID: UUID) -> [BookNote] {
        notes
            .filter { $0.bookID == bookID }
            .sorted { $0.createdAt > $1.createdAt }
    }

    func addNote(for bookID: UUID, content: String, kind: NoteKind, page: Int?) {
        let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let validPage = (page ?? 0) > 0 ? page : nil
        let note = BookNote(
            bookID: bookID,
            content: trimmed,
            kind: kind,
            page: validPage
        )
        notes.append(note)
    }

    func updateNote(_ updated: BookNote) {
        let trimmed = updated.content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        guard let index = notes.firstIndex(where: { $0.id == updated.id }) else { return }
        var copy = updated
        copy.content = trimmed
        copy.page = (updated.page ?? 0) > 0 ? updated.page : nil
        copy.updatedAt = Date()
        notes[index] = copy
    }

    func deleteNote(id: UUID) {
        notes.removeAll { $0.id == id }
    }

    func deleteNotes(for bookID: UUID) {
        let hadNotes = notes.contains { $0.bookID == bookID }
        guard hadNotes else { return }
        notes.removeAll { $0.bookID == bookID }
    }

    // MARK: - DataPlugin

    func willDeleteBook(_ book: Book) {
        let count = notes.filter { $0.bookID == book.id }.count
        guard count > 0 else { return }
        deleteNotes(for: book.id)
        print("\(name): borradas \(count) notas de «\(book.title)»")
    }

    func didDeleteBook(id: UUID) {
        print("\(name): el libro \(id) ya no existe")
    }

    // MARK: - ViewPlugin

    func bookDetailPages(
        for book: Book,
        accentColor: Color,
        pageSize: (width: Double, height: Double)?
    ) -> [PluginDetailPage] {
        [
            PluginDetailPage(
                id: id,
                title: "Notas",
                makeView: {
                    AnyView(
                        BookNotesPageView(
                            bookID: book.id,
                            bookTitle: book.title,
                            accentColor: accentColor,
                            pageSize: pageSize,
                            plugin: self
                        )
                    )
                }
            )
        ]
    }

    private func save() {
        let snapshot = notes
        Task {
            do {
                try await storageProvider.saveNotes(snapshot)
            } catch {
                print("No se han guardado las notas: \(error)")
            }
        }
    }
}
#endif

