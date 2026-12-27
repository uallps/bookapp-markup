#if Estadisticas
import Foundation

/// Resumen de estadísticas de lectura calculado a partir de la lista de libros.
struct ReadingStatistics: Equatable {
    let total: Int
    let pending: Int
    let reading: Int
    let finished: Int

    init(books: [Book]) {
        var pending = 0
        var reading = 0
        var finished = 0
        for book in books {
            switch book.status {
            case .pending:
                pending += 1
            case .reading:
                reading += 1
            case .finished:
                finished += 1
            }
        }
        self.total = books.count
        self.pending = pending
        self.reading = reading
        self.finished = finished
    }
}
#endif
