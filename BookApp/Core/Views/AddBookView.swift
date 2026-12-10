import Foundation
import SwiftUI

/// Formulario para crear un libro nuevo: en iOS como hoja modal y en escritorio
/// como popup de libro abierto a doble página con animación de apertura.
struct AddBookView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var title: String = ""
    @State private var author: String = ""
    @State private var totalPagesText: String = ""
    @State private var coverColor: BookColor = .blue
    @State private var status: ReadingStatus = .pending
#if !os(iOS)
    @State private var hasOpened = false
#endif

    var popupWidth: Double? = nil
    var popupHeight: Double? = nil
    let onCreate: (Book) -> Void
    var onCancel: () -> Void = {}

    private var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var trimmedAuthor: String {
        author.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var parsedPages: Int? {
        Int(totalPagesText.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    var body: some View {
#if os(iOS)
        NavigationStack {
            formContent
            .navigationTitle("Nuevo libro")
            .toolbar {
                Button("Cancelar") {
                    onCancel()
                    dismiss()
                }
                Button("Guardar") {
                    saveBook()
                }
                .disabled(trimmedTitle.isEmpty)
            }
        }
#else
        Group {
            if !hasOpened {
                BookOpeningAnimationView(
                    subtitle: "Preparando nuevo libro…",
                    coverRGB: coverColor.rgb,
                    darkCoverRGB: coverColor.darkRGB,
                    ribbonColor: coverColor.color,
                    spineThicknessFactor: 0.72,
                    emblem: .book,
                    canvasWidth: min(500.0, max(320.0, (popupWidth ?? 540.0) - 40.0)),
                    canvasHeight: min(320.0, max(240.0, (popupHeight ?? 400.0) - 80.0))
                ) {
                    hasOpened = true
                }
            } else {
                openAddBookSpread
            }
        }
#endif
    }

#if !os(iOS)
    private var openAddBookSpread: some View {
        let accent = coverColor.color
        let displayTitle = trimmedTitle.isEmpty ? "Título del libro" : trimmedTitle
        let displayAuthor = trimmedAuthor.isEmpty ? "Autor desconocido" : trimmedAuthor
        let totalW = popupWidth ?? 760.0
        let totalH = popupHeight ?? 520.0
        let innerH = max(300.0, totalH - 16.0)
        let pageW = max(240.0, ((totalW - 16.0 - 10.0) / 2.0).rounded(.down))

        return HStack(alignment: .top, spacing: 0) {
            // Página izquierda: formulario del nuevo libro
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 8) {
                        Rectangle()
                            .fill(accent)
                            .frame(width: 4, height: 28)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Nuevo libro")
                                .font(.headline)
                                .foregroundColor(.bookInkDark)
                            Text("Añade un ejemplar a tu biblioteca")
                                .bookCaption(color: Color.bookInkDark.opacity(0.7))
                        }
                        Spacer()
                    }

                    Rectangle()
                        .fill(Color.bookPaperRule.opacity(0.8))
                        .frame(height: 1)

                    VStack(alignment: .leading, spacing: 8) {
                        TextField("Título del libro", text: $title)
                        TextField("Autor (opcional)", text: $author)
                        TextField("Total de páginas (opcional)", text: $totalPagesText)
                        Picker("Color", selection: $coverColor) {
                            ForEach(BookColor.allCases) { color in
                                Text(color.rawValue).tag(color)
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Estado inicial")
                            .bookCaption(color: Color.bookInkDark.opacity(0.75))

                        HStack(spacing: 6) {
                            ForEach(ReadingStatus.allCases) { item in
                                let isSelected = status == item
                                Button(statusButtonLabel(for: item)) {
                                    status = item
                                }
                                .buttonStyle(isSelected ? .borderedProminent : .bordered)
                            }
                        }
                    }

                    Spacer(minLength: 8)

                    HStack(spacing: 8) {
                        Text("p. 1")
                            .bookCaption(color: Color.bookInkDark.opacity(0.5))
                        Spacer()
                        Button("Cancelar") {
                            onCancel()
                        }
                        .buttonStyle(.bordered)
                        Button("Crear libro") {
                            saveBook()
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(trimmedTitle.isEmpty)
                    }
                }
                .padding(16)
            }
            .shelfFrame(width: pageW, height: innerH)
            .background(Color.bookPaper)

            // Pliegue central del lomo
            VStack(spacing: 0) {
                Rectangle()
                    .fill(accent)
                    .frame(width: 8, height: 28)
                Spacer(minLength: 0)
            }
            .frame(width: 10)
            .frame(maxHeight: .infinity)
            .background(Color.bookGutterShadow.opacity(0.18))

            // Página derecha: vista previa en vivo de la portada y ficha
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Text("Vista previa")
                        .font(.headline)
                        .foregroundColor(.bookInkDark)
                    Spacer()
                    Text("En vivo")
                        .bookCaption(color: accent)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(accent.opacity(0.12))
                        .cornerRadius(6)
                }

                Rectangle()
                    .fill(accent.opacity(0.45))
                    .frame(height: 1.5)

                Spacer(minLength: 0)

                // Tarjeta de portada en vivo
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 12) {
                        Rectangle()
                            .fill(accent)
                            .frame(width: 12, height: 110)
                            .cornerRadius(3)

                        VStack(alignment: .leading, spacing: 6) {
                            Text(displayTitle)
                                .font(.headline)
                                .foregroundColor(trimmedTitle.isEmpty ? Color.bookInkDark.opacity(0.45) : .bookInkDark)
                                .lineLimit(2)

                            Text(displayAuthor)
                                .bookCaption(color: Color.bookInkDark.opacity(0.7))
                                .lineLimit(1)

                            HStack(spacing: 6) {
                                Text(statusButtonLabel(for: status))
                                    .bookCaption(color: accent)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(accent.opacity(0.12))
                                    .cornerRadius(6)

                                if let pages = parsedPages, pages > 0 {
                                    Text("\(pages) págs.")
                                        .bookCaption(color: accent)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(accent.opacity(0.12))
                                        .cornerRadius(6)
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
                        .bookCaption(color: Color.bookInkDark.opacity(0.5))
                    Spacer()
                    Text("p. 2")
                        .bookCaption(color: Color.bookInkDark.opacity(0.5))
                }
            }
            .padding(16)
            .shelfFrame(width: pageW, height: innerH)
            .background(Color.bookPaper)
        }
        .padding(8)
        .background(accent)
        .cornerRadius(12)
    }

    private func statusButtonLabel(for item: ReadingStatus) -> String {
        switch item {
        case .pending:  return "○ Pendiente"
        case .reading:  return "◐ Leyendo"
        case .finished: return "✓ Terminado"
        }
    }
#endif

#if os(iOS)
    private var formContent: some View {
        Form {
            Section(header: Text("Datos del libro")) {
                TextField("Título", text: $title)
                TextField("Autor (opcional)", text: $author)
                TextField("Total de páginas (opcional)", text: $totalPagesText)
            }

            Section(header: Text("Identificación")) {
                Picker("Color", selection: $coverColor) {
                    ForEach(BookColor.allCases) { color in
                        Text(color.rawValue).tag(color)
                    }
                }
                Picker("Estado", selection: $status) {
                    ForEach(ReadingStatus.allCases) { item in
                        Text(item.rawValue).tag(item)
                    }
                }
            }
        }
    }
#endif

    private func saveBook() {
        let trimmedAuthor = author.trimmingCharacters(in: .whitespacesAndNewlines)
        let book = Book(
            title: trimmedTitle,
            author: trimmedAuthor.isEmpty ? nil : trimmedAuthor,
            totalPages: parsedPages,
            coverColor: coverColor,
            status: status
        )
        onCreate(book)
#if os(iOS)
        dismiss()
#endif
    }
}

