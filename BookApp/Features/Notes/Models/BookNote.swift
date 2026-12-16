#if Notas
import Foundation

/// Clasificación de una entrada en el cuaderno del libro.
enum NoteKind: String, Codable, CaseIterable, Identifiable {
    case note = "Nota"
    case quote = "Cita"

    var id: String { rawValue }
}

/// Nota o cita asociada a un libro concreto.
struct BookNote: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    let bookID: UUID
    var content: String
    var kind: NoteKind = .note
    var page: Int? = nil
    var createdAt: Date = Date()
    var updatedAt: Date = Date()
}
#endif

