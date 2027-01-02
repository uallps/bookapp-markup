import Foundation
import SwiftUI

/// Lomo de un libro en la estantería con diseño moderno minimalista.
struct BookRowView: View {
    let book: Book
    let cellWidth: Double
    let cellHeight: Double
    /// Insignias opcionales aportadas por plugins de vista activos.
    var pluginBadges: [PluginSpineBadge] = []
    /// En modo edición es `true`: muestra `⇄` en lugar del indicador de estado.
    var isReordering: Bool = false
    /// Acción al pulsar el lomo del libro (usada en SwiftOpenUI para abrir el libro).
    var onSelect: (() -> Void)? = nil

    private var statusSymbolName: String {
        switch book.status {
        case .pending: return "circle"
        case .reading: return "bookmark"
        case .finished: return "checkmark.circle.fill"
        }
    }

    var body: some View {
        let maxCardWidth = max(24.0, cellWidth - 2.0)
        let cardWidth = min(maxCardWidth, max(24.0, (cellWidth * book.spineThicknessFactor).rounded()))
        let innerWidth = max(16.0, cardWidth - 8.0)
        let titleLines = cardWidth < 38.0 ? 1 : 2
        let cardHeight = max(60.0, cellHeight - 4.0)
        let titleLength = max(46.0, cardHeight - 54.0 - Double(pluginBadges.count) * 16.0)

        ZStack(alignment: .bottom) {
            VStack(spacing: 2) {
                if isReordering {
                    Text("⇄")
                        .bookCaption(color: .white.opacity(0.9))
                        .padding(.top, 7)
                } else {
                    Image(systemName: statusSymbolName)
                        .foregroundColor(.white.opacity(0.92))
                        .padding(.top, 7)
                }

                Spacer(minLength: 0)

                Text(book.title)
                    .font(.caption)
                    .foregroundColor(.bookInk)
                    .strikethrough(book.status == .finished)
                    .multilineTextAlignment(.center)
                    .lineLimit(titleLines)
                    .shelfFrame(width: titleLength, height: innerWidth)
                    .rotationEffect(.degrees(-90))

                Spacer(minLength: 0)

                if !pluginBadges.isEmpty {
                    VStack(spacing: 2) {
                        ForEach(pluginBadges) { badge in
                            badge.makeView()
                        }
                    }
                }
            }
            .padding(.bottom, 6)
            .shelfFrame(width: cardWidth, height: cardHeight)
            .background(book.coverColor.color)
            .cornerRadius(8)
            .shadow(radius: 2, y: 1)
            .clipped()
        }
#if !os(iOS)
        .onTapGesture {
            if !isReordering {
                onSelect?()
            }
        }
#endif
        .shelfFrame(width: cellWidth, height: cellHeight)
    }
}
