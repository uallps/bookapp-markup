#if Valoraciones
import Foundation
import Observation
import SwiftUI

/// Plugin completo de Valoraciones y Reseñas (F4):
/// - `DataPlugin`: persiste en `reviews.json` y borra en cascada al eliminar un libro.
/// - `ViewPlugin`: aporta la sección inline de la página izquierda del libro abierto
///   y la insignia `★N` en el lomo de la estantería.
@Observable
final class ReviewsPlugin: DataPlugin, ViewPlugin {
    let id = "f4-valoraciones"
    let name = "Valoraciones y reseñas"
    let summary = "Habilita la puntuación de 1 a 5 estrellas y la reseña breve de cada libro."

    private(set) var reviews: [BookReview] = [] {
        didSet {
            if !isLoading { save() }
        }
    }

    @ObservationIgnored private let storageProvider: ReviewsStorageProvider
    @ObservationIgnored private var loaded = false
    @ObservationIgnored private var isLoading = false

    init(storageProvider: ReviewsStorageProvider = JSONReviewsStorageProvider()) {
        self.storageProvider = storageProvider
        Task { await loadReviews() }
    }

    /// Carga las valoraciones guardadas una sola vez. Si no hay fichero aún, la lista queda vacía.
    func loadReviews() async {
        guard !loaded else { return }
        loaded = true
        do {
            let loadedReviews = try await storageProvider.loadReviews()
            isLoading = true
            defer { isLoading = false }
            reviews = loadedReviews
        } catch {
            print("No se han cargado las valoraciones: \(error)")
        }
    }

    /// Valoración del libro indicado, si ya existe.
    func review(for bookID: UUID) -> BookReview? {
        reviews.first { $0.bookID == bookID }
    }

    /// Crea o modifica la valoración de un libro. Las estrellas se ajustan siempre a 1...5
    /// y la reseña se guarda sin espacios sobrantes.
    func saveReview(for bookID: UUID, stars: Int, text: String) {
        let clampedStars = max(1, min(5, stars))
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if let index = reviews.firstIndex(where: { $0.bookID == bookID }) {
            var updated = reviews[index]
            updated.stars = clampedStars
            updated.text = trimmed
            updated.updatedAt = Date()
            reviews[index] = updated
        } else {
            reviews.append(BookReview(bookID: bookID, stars: clampedStars, text: trimmed))
        }
    }

    func deleteReview(for bookID: UUID) {
        guard reviews.contains(where: { $0.bookID == bookID }) else { return }
        reviews.removeAll { $0.bookID == bookID }
    }

    // MARK: - DataPlugin

    func willDeleteBook(_ book: Book) {
        guard let review = review(for: book.id) else { return }
        deleteReview(for: book.id)
        print("\(name): borrada la valoración de \(review.stars)★ de «\(book.title)»")
    }

    func didDeleteBook(id: UUID) {
        print("\(name): el libro \(id) ya no existe")
    }

    // MARK: - ViewPlugin

    func bookSpineBadge(for book: Book) -> PluginSpineBadge? {
        guard let review = review(for: book.id) else { return nil }
        return PluginSpineBadge(id: id) {
            AnyView(ReviewSpineBadgeView(stars: review.stars))
        }
    }

    func bookDetailInlineSection(for book: Book, accentColor: Color) -> PluginDetailSection? {
        PluginDetailSection(id: id) {
            AnyView(
                BookReviewInlineView(
                    bookID: book.id,
                    accentColor: accentColor,
                    plugin: self
                )
            )
        }
    }

    private func save() {
        let snapshot = reviews
        Task {
            do {
                try await storageProvider.saveReviews(snapshot)
            } catch {
                print("No se han guardado las valoraciones: \(error)")
            }
        }
    }
}
#endif
