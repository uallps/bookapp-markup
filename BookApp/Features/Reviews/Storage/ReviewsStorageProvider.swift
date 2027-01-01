#if Valoraciones
import Foundation

/// Dónde guarda el plugin sus valoraciones y reseñas. Mismo patrón que `StorageProvider`.
protocol ReviewsStorageProvider {
    func loadReviews() async throws -> [BookReview]
    func saveReviews(_ reviews: [BookReview]) async throws
}

/// Guarda las valoraciones en su propio fichero, `reviews.json`, junto a `books.json`.
final class JSONReviewsStorageProvider: ReviewsStorageProvider {
    private let fileURL: URL

    init(filename: String = "reviews.json") {
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        fileURL = documents.appendingPathComponent(filename)
    }

    func loadReviews() async throws -> [BookReview] {
        let data = try Data(contentsOf: fileURL)
        return try JSONDecoder().decode([BookReview].self, from: data)
    }

    func saveReviews(_ reviews: [BookReview]) async throws {
        let data = try JSONEncoder().encode(reviews)
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try data.write(to: fileURL)
    }
}
#endif
