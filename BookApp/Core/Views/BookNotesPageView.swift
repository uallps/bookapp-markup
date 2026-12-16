import Foundation
import SwiftUI

/// Página derecha del libro abierto: cuaderno de notas preparado para el futuro módulo de anotaciones.
struct BookNotesPageView: View {
    let bookTitle: String
    let accentColor: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
#if os(Windows)
                Text("✎")
                    .font(.headline)
                    .foregroundColor(accentColor)
#else
                Image(systemName: "pencil")
                    .foregroundColor(accentColor)
#endif
                Text("Notas de lectura")
                    .font(.headline)
                    .foregroundColor(.bookInkDark)
                Spacer()
                Text("Diario")
                    .bookCaption(color: accentColor)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(accentColor.opacity(0.12))
                    .cornerRadius(6)
            }

            Rectangle()
                .fill(accentColor.opacity(0.45))
                .frame(height: 1.5)

            VStack(alignment: .leading, spacing: 10) {
                ruledLines(count: 3)

                VStack(alignment: .leading, spacing: 6) {
                    Text("Espacio reservado para «\(bookTitle)»")
                        .font(.subheadline)
                        .foregroundColor(.bookInkDark)
                    Text("Aquí podrás guardar citas favoritas, ideas clave y tus apuntes de lectura próximamente.")
                        .bookCaption(color: .bookInkDark.opacity(0.7))
                        .lineLimit(nil)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    Button("+ Añadir nota (próximamente)") {}
                        .disabled(true)
                        .padding(.top, 4)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.bookPaperEdge.opacity(0.55))
                .cornerRadius(8)

                ruledLines(count: 6)
            }

            Spacer(minLength: 0)

            HStack {
                Text("Ex Libris · BookApp")
                    .bookCaption(color: .bookInkDark.opacity(0.5))
                Spacer()
                Text("p. 2")
                    .bookCaption(color: .bookInkDark.opacity(0.5))
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color.bookPaper)
    }

    @ViewBuilder
    private func ruledLines(count: Int) -> some View {
        VStack(spacing: 18) {
            ForEach(0..<count, id: \.self) { _ in
                Rectangle()
                    .fill(Color.bookPaperRule.opacity(0.75))
                    .frame(height: 1)
            }
        }
        .padding(.vertical, 4)
    }
}

