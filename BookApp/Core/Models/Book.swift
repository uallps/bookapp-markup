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

/// Modelo del núcleo (Base) de un libro. Codable: se puede guardar y leer en JSON.
struct Book: Identifiable, Codable {
    var id = UUID()
    var title: String
    var author: String?
    var coverColor: BookColor = .blue
    var status: ReadingStatus = .pending
    /// Posición libre en la cuadrícula 2D de la estantería (balda y columna).
    var shelfRow: Int?
    var shelfCol: Int?

    init(
        id: UUID = UUID(),
        title: String,
        author: String? = nil,
        coverColor: BookColor = .blue,
        status: ReadingStatus = .pending,
        shelfRow: Int? = nil,
        shelfCol: Int? = nil
    ) {
        self.id = id
        self.title = title
        self.author = author
        self.coverColor = coverColor
        self.status = status
        self.shelfRow = shelfRow
        self.shelfCol = shelfCol
    }

    private enum CodingKeys: String, CodingKey {
        case id, title, author, coverColor, status, shelfRow, shelfCol
    }

    private enum LegacyCodingKeys: String, CodingKey {
        case isRead
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        title = try container.decode(String.self, forKey: .title)
        author = try container.decodeIfPresent(String.self, forKey: .author)
        coverColor = try container.decodeIfPresent(BookColor.self, forKey: .coverColor) ?? .blue
        if let decodedStatus = try container.decodeIfPresent(ReadingStatus.self, forKey: .status) {
            status = decodedStatus
        } else {
            let legacy = try decoder.container(keyedBy: LegacyCodingKeys.self)
            let wasRead = try legacy.decodeIfPresent(Bool.self, forKey: .isRead) ?? false
            status = wasRead ? .finished : .pending
        }
        shelfRow = try container.decodeIfPresent(Int.self, forKey: .shelfRow)
        shelfCol = try container.decodeIfPresent(Int.self, forKey: .shelfCol)
    }

    /// Factor neutro de grosor visual del lomo en el producto Base (independiente de páginas).
    var spineThicknessFactor: Double { 0.72 }
}
