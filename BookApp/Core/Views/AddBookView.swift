import Foundation
import SwiftUI

#if os(Windows)
/// Almacén mutable sin `@Observable` para que editar campos de texto en Win32
/// no dispare un `WM_SWIFTUI_REBUILD` en cada tecla ni destruya los controles.
final class AddBookDraft {
    var title: String = ""
    var author: String = ""
    var totalPagesText: String = ""
    var coverColor: BookColor = .blue
    var status: ReadingStatus = .pending
    var showTitleError: Bool = false
}
#endif

/// Formulario para crear un libro nuevo: en iOS como hoja modal y en escritorio
/// como popup de libro abierto a doble página con animación de apertura.
struct AddBookView: View {
    @Environment(\.dismiss) private var dismiss

#if os(Windows)
    let draft: AddBookDraft
    @State private var uiRevision: Int = 0
#else
    @State private var title: String = ""
    @State private var author: String = ""
    @State private var totalPagesText: String = ""
    @State private var coverColor: BookColor = .blue
    @State private var status: ReadingStatus = .pending
#endif
#if !os(iOS)
    @State private var hasOpened = false
#endif

    var popupWidth: Double? = nil
    var popupHeight: Double? = nil
    let onCreate: (Book) -> Void
    var onCancel: () -> Void = {}

#if os(Windows)
    init(
        draft: AddBookDraft? = nil,
        popupWidth: Double? = nil,
        popupHeight: Double? = nil,
        onCreate: @escaping (Book) -> Void,
        onCancel: @escaping () -> Void = {}
    ) {
        self.draft = draft ?? AddBookDraft()
        self.popupWidth = popupWidth
        self.popupHeight = popupHeight
        self.onCreate = onCreate
        self.onCancel = onCancel
    }
#endif

    private var currentTitle: String {
#if os(Windows)
        draft.title
#else
        title
#endif
    }

    private var currentAuthor: String {
#if os(Windows)
        draft.author
#else
        author
#endif
    }

    private var currentTotalPagesText: String {
#if os(Windows)
        draft.totalPagesText
#else
        totalPagesText
#endif
    }

    private var currentCoverColor: BookColor {
#if os(Windows)
        draft.coverColor
#else
        coverColor
#endif
    }

    private var currentStatus: ReadingStatus {
#if os(Windows)
        draft.status
#else
        status
#endif
    }

    private var trimmedTitle: String {
        currentTitle.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var trimmedAuthor: String {
        currentAuthor.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var parsedPages: Int? {
        Int(currentTotalPagesText.trimmingCharacters(in: .whitespacesAndNewlines))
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
                    coverRGB: currentCoverColor.rgb,
                    darkCoverRGB: currentCoverColor.darkRGB,
                    ribbonColor: currentCoverColor.color,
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
#if os(Windows)
        let _ = uiRevision
#endif
        let accent = currentCoverColor.color
        let displayTitle = trimmedTitle.isEmpty ? "Título del libro" : trimmedTitle
        let displayAuthor = trimmedAuthor.isEmpty ? "Autor desconocido" : trimmedAuthor
        let totalW = popupWidth ?? 760.0
        let totalH = popupHeight ?? 520.0
        let innerH = max(300.0, totalH - 16.0)
        let pageW = max(240.0, ((totalW - 16.0 - 10.0) / 2.0).rounded(.down))

        return HStack(spacing: 0) {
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

#if os(Windows)
                    VStack(alignment: .leading, spacing: 8) {
                        TextField("Título del libro", text: Binding(
                            get: { draft.title },
                            set: { draft.title = $0 }
                        ))
                        TextField("Autor (opcional)", text: Binding(
                            get: { draft.author },
                            set: { draft.author = $0 }
                        ))
                        TextField("Total de páginas (opcional)", text: Binding(
                            get: { draft.totalPagesText },
                            set: { draft.totalPagesText = $0 }
                        ))
                        Picker("Color", selection: Binding(
                            get: { draft.coverColor },
                            set: { newValue in
                                draft.coverColor = newValue
                                uiRevision &+= 1
                            }
                        )) {
                            ForEach(BookColor.allCases) { color in
                                Text(color.rawValue).tag(color)
                            }
                        }
                        if draft.showTitleError {
                            Text("Introduce un título para crear el libro.")
                                .bookCaption(color: .red)
                        }
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Estado inicial")
                            .bookCaption(color: Color.bookInkDark.opacity(0.75))

                        HStack(spacing: 4) {
                            ForEach(ReadingStatus.allCases) { item in
                                let isSelected = currentStatus == item
                                Button(statusButtonLabel(for: item)) {
                                    draft.status = item
                                    uiRevision &+= 1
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
                    }
#else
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
#endif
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
            .shelfFrame(width: 10.0, height: innerH)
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
                                Text(statusButtonLabel(for: currentStatus))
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
        .shelfFrame(width: totalW, height: totalH)
        .cornerRadius(12)
    }

    private func statusButtonLabel(for item: ReadingStatus) -> String {
#if os(Windows)
        switch item {
        case .pending:  return "Pendiente"
        case .reading:  return "Leyendo"
        case .finished: return "Terminado"
        }
#else
        switch item {
        case .pending:  return "○ Pendiente"
        case .reading:  return "◐ Leyendo"
        case .finished: return "✓ Terminado"
        }
#endif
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
#if os(Windows)
        let titleToSave = draft.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !titleToSave.isEmpty else {
            draft.showTitleError = true
            uiRevision &+= 1
            return
        }
        draft.showTitleError = false
        let trimmedAuthor = draft.author.trimmingCharacters(in: .whitespacesAndNewlines)
        let book = Book(
            title: titleToSave,
            author: trimmedAuthor.isEmpty ? nil : trimmedAuthor,
            totalPages: parsedPages,
            coverColor: draft.coverColor,
            status: draft.status
        )
        onCreate(book)
#else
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
#endif
    }
}

