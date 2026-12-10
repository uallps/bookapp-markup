import Foundation
import SwiftUI

/// Página derecha por defecto del Core (producto Base o cuando las features de página están desactivadas):
/// muestra una ficha editorial *Ex Libris* con el resumen del libro, sin referencias a plugins opcionales.
struct BookSummaryPageView: View {
    let title: String
    let author: String
    let status: ReadingStatus
    let totalPages: Int?
    let estimatedReadingTime: String?
    let accentColor: Color
    var pageSize: (width: Double, height: Double)? = nil

    private var statusText: String {
        switch status {
        case .pending:  return "○ Pendiente"
        case .reading:  return "◐ Leyendo"
        case .finished: return "✓ Terminado"
        }
    }

    var body: some View {
        Group {
            if let size = pageSize {
                pageContent
                    .shelfFrame(width: size.width, height: size.height)
            } else {
                pageContent
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
        }
    }

    private var pageContent: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
#if os(Windows)
                Text("❦")
                    .font(.headline)
                    .foregroundColor(accentColor)
#else
                Image(systemName: "book.closed")
                    .foregroundColor(accentColor)
#endif
                Text("Ex Libris")
                    .font(.headline)
                    .foregroundColor(.bookInkDark)
                Spacer()
                Text("Ficha")
                    .bookCaption(color: accentColor)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(accentColor.opacity(0.12))
                    .cornerRadius(6)
            }

            Rectangle()
                .fill(accentColor.opacity(0.45))
                .frame(height: 1.5)

            Spacer(minLength: 0)

            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    Rectangle()
                        .fill(accentColor)
                        .frame(width: 12, height: 110)
                        .cornerRadius(3)

                    VStack(alignment: .leading, spacing: 6) {
                        Text(title)
                            .font(.headline)
                            .foregroundColor(.bookInkDark)
                            .lineLimit(2)

                        Text(author)
                            .bookCaption(color: Color.bookInkDark.opacity(0.7))
                            .lineLimit(1)

                        HStack(spacing: 6) {
                            summaryPill(statusText)
                            if let pages = totalPages, pages > 0 {
                                summaryPill("\(pages) págs.")
                            }
                            if let time = estimatedReadingTime {
                                summaryPill(time)
                            }
                        }
                    }
                    Spacer(minLength: 0)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.bookPaperEdge.opacity(0.55))
            .cornerRadius(10)

            Spacer(minLength: 0)

            HStack {
                Text("Ex Libris · BookApp")
                    .bookCaption(color: .bookInkDark.opacity(0.5))
                Spacer()
                Text("p. 2")
                    .bookCaption(color: .bookInkDark.opacity(0.5))
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color.bookPaper)
    }

    private func summaryPill(_ text: String) -> some View {
        Text(text)
            .bookCaption(color: accentColor)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(accentColor.opacity(0.12))
            .cornerRadius(6)
    }
}

