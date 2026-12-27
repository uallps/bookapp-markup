#if Estadisticas
import Foundation

/// Resumen de estadísticas de lectura calculado a partir de la lista de libros.
struct ReadingStatistics: Equatable {
    let total: Int
    let pending: Int
    let reading: Int
    let completed: Int

    init(books: [Book]) {
        var pending = 0
        var reading = 0
        var completed = 0
        for book in books {
            switch book.effectiveStatus {
            case .pending:
                pending += 1
            case .reading:
                reading += 1
            case .completed:
                completed += 1
            }
        }
        self.total = books.count
        self.pending = pending
        self.reading = reading
        self.completed = completed
    }
}
#endif
