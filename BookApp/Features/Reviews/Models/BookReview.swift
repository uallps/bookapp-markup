#if Valoraciones
import Foundation

/// Valoración de un libro: de 1 a 5 estrellas y una reseña breve opcional.
/// Hay como máximo una valoración por libro (`bookID` actúa también como identidad).
struct BookReview: Identifiable, Codable, Equatable {
    let bookID: UUID
    var stars: Int
    var text: String
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    var id: UUID { bookID }
}
#endif
