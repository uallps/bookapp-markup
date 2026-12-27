import Foundation

/// Color identificativo del libro (sustituye a una portada obligatoria).
enum BookColor: String, CaseIterable, Codable, Identifiable {
    case blue = "Azul"
    case red = "Rojo"
    case green = "Verde"
    case orange = "Naranja"
    case purple = "Morado"

    var id: String { rawValue }
}

/// Estado de lectura de un libro.
enum ReadingStatus: String, CaseIterable, Codable, Identifiable {
    case pending = "Pendiente"
    case reading = "Leyendo"
    case finished = "Terminado"

    var id: String { rawValue }

    var next: ReadingStatus {
        switch self {
        case .pending: return .reading
        case .reading: return .finished
        case .finished: return .pending
        }
    }
}

/// Codable: el libro se puede guardar y leer en JSON.
/// La fecha de vencimiento ya no está aquí: es un dato del plugin DueDate.
struct Book: Identifiable, Codable {
    var id = UUID()
    var title: String
    var author: String?
    var totalPages: Int?
    var coverColor: BookColor = .blue
    var status: ReadingStatus = .pending
    var priority: Priority?
    /// Posición libre en la cuadrícula 2D de la estantería (balda y columna).
    var shelfRow: Int?
    var shelfCol: Int?

    init(
        id: UUID = UUID(),
        title: String,
        author: String? = nil,
        totalPages: Int? = nil,
        coverColor: BookColor = .blue,
        status: ReadingStatus = .pending,
        priority: Priority? = nil,
        shelfRow: Int? = nil,
        shelfCol: Int? = nil
    ) {
        self.id = id
        self.title = title
        self.author = author
        self.totalPages = totalPages
        self.coverColor = coverColor
        self.status = status
        self.priority = priority
        self.shelfRow = shelfRow
        self.shelfCol = shelfCol
    }

    private enum CodingKeys: String, CodingKey {
        case id, title, author, totalPages, coverColor, status, priority, shelfRow, shelfCol
    }

    private enum LegacyCodingKeys: String, CodingKey {
        case isRead
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        title = try container.decode(String.self, forKey: .title)
        author = try container.decodeIfPresent(String.self, forKey: .author)
        totalPages = try container.decodeIfPresent(Int.self, forKey: .totalPages)
        coverColor = try container.decodeIfPresent(BookColor.self, forKey: .coverColor) ?? .blue
        if let decodedStatus = try container.decodeIfPresent(ReadingStatus.self, forKey: .status) {
            status = decodedStatus
        } else {
            let legacy = try decoder.container(keyedBy: LegacyCodingKeys.self)
            let wasRead = try legacy.decodeIfPresent(Bool.self, forKey: .isRead) ?? false
            status = wasRead ? .finished : .pending
        }
        priority = try container.decodeIfPresent(Priority.self, forKey: .priority)
        shelfRow = try container.decodeIfPresent(Int.self, forKey: .shelfRow)
        shelfCol = try container.decodeIfPresent(Int.self, forKey: .shelfCol)
    }

    /// Factor de grosor visual del lomo `[0.54, 0.96]` según el número de páginas.
    var spineThicknessFactor: Double {
        guard let pages = totalPages, pages > 0 else { return 0.72 }
        let minPages = 80.0
        let maxPages = 1000.0
        let normalized = max(0.0, min(1.0, (Double(pages) - minPages) / (maxPages - minPages)))
        return 0.54 + normalized * (0.96 - 0.54)
    }
}
