import Foundation
import SwiftUI

#if os(Windows)
/// Almacén mutable sin `@Observable` para que editar campos de texto en Win32
/// no dispare un `WM_SWIFTUI_REBUILD` en cada tecla ni destruya los controles.
final class BookDetailDraft {
    let bookID: UUID
    var title: String
    var author: String
    var coverColor: BookColor
    var status: ReadingStatus
    var showTitleError: Bool = false

    init(book: Book) {
        self.bookID = book.id
        self.title = book.title
        self.author = book.author ?? ""
        self.coverColor = book.coverColor
        self.status = book.status
    }
}
#endif

/// Detalle de un libro presentado como libro abierto a doble página tras una animación 3D de apertura:
/// - Página izquierda: ficha, selector visual de estado (`Pendiente`, `Leyendo`, `Terminado`), edición
///   y secciones opcionales inyectadas por `ViewPlugin`.
/// - Página derecha: páginas/pestañas aportadas por `ViewPlugin` activos o `BookSummaryPageView` por defecto.
struct BookDetailView: View {
    @Binding var book: Book
    var popupWidth: Double? = nil
    var popupHeight: Double? = nil
    var onDelete: (() -> Void)? = nil
    var onDone: (() -> Void)? = nil

    @Environment(AppConfig.self) private var config

#if os(Windows)
    let draft: BookDetailDraft
    @State private var uiRevision: Int = 0
#else
#if canImport(SwiftOpenUI)
    @Environment(\.navigate) private var navigate
#else
    @Environment(\.dismiss) private var dismiss
#endif

    @State private var title: String
    @State private var author: String
    @State private var coverColor: BookColor
    @State private var status: ReadingStatus
#endif

    @State private var hasOpened = false
    @State private var selectedPluginPageID: String? = nil

#if os(Windows)
    init(
        book: Binding<Book>,
        draft: BookDetailDraft? = nil,
        popupWidth: Double? = nil,
        popupHeight: Double? = nil,
        onDelete: (() -> Void)? = nil,
        onDone: (() -> Void)? = nil
    ) {
        _book = book
        self.popupWidth = popupWidth
        self.popupHeight = popupHeight
        self.onDelete = onDelete
        self.onDone = onDone
        self.draft = draft ?? BookDetailDraft(book: book.wrappedValue)
    }
#else
    init(
        book: Binding<Book>,
        popupWidth: Double? = nil,
        popupHeight: Double? = nil,
        onDelete: (() -> Void)? = nil,
        onDone: (() -> Void)? = nil
    ) {
        _book = book
        self.popupWidth = popupWidth
        self.popupHeight = popupHeight
        self.onDelete = onDelete
        self.onDone = onDone
        let current = book.wrappedValue
        _title = State(wrappedValue: current.title)
        _author = State(wrappedValue: current.author ?? "")
        _coverColor = State(wrappedValue: current.coverColor)
        _status = State(wrappedValue: current.status)
    }
#endif

    private var currentTitle: String {
#if os(Windows)
        draft.title
#else
        title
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

    private var currentAuthorText: String {
#if os(Windows)
        draft.author
#else
        author
#endif
    }

    var body: some View {
        Group {
            if !hasOpened {
                BookOpeningAnimationView(
                    book: book,
                    canvasWidth: min(500.0, max(320.0, (popupWidth ?? 540.0) - 40.0)),
                    canvasHeight: min(320.0, max(240.0, (popupHeight ?? 400.0) - 80.0))
                ) {
                    hasOpened = true
                }
            } else {
                openBookSpread
            }
        }
#if os(iOS)
        .navigationTitle(trimmedTitle.isEmpty ? book.title : trimmedTitle)
#endif
    }

    // MARK: - Libro abierto a doble página

    private var openBookSpread: some View {
#if os(Windows)
        let _ = uiRevision
#endif
        let accent = currentCoverColor.color
        let displayTitle = trimmedTitle.isEmpty ? book.title : trimmedTitle
        let trimmedAuthor = currentAuthorText.trimmingCharacters(in: .whitespacesAndNewlines)
        let totalW = popupWidth ?? 760.0
        let totalH = popupHeight ?? 520.0
        let innerH = max(300.0, totalH - 16.0)
        let pageW = max(240.0, ((totalW - 16.0 - 10.0) / 2.0).rounded(.down))

        return HStack(alignment: .top, spacing: 0) {
            // Página izquierda: ficha, selector de estado, formulario y secciones inline de plugins
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    leftPageHeader(
                        title: displayTitle,
                        author: trimmedAuthor.isEmpty ? "Autor desconocido" : trimmedAuthor,
                        accent: accent
                    )

                    statusSelector(accent: accent)

                    Rectangle()
                        .fill(Color.bookPaperRule.opacity(0.8))
                        .frame(height: 1)

                    fieldsSection

                    inlinePluginSections(accent: accent)

                    Spacer(minLength: 8)

                    HStack(spacing: 8) {
                        Text("p. 1")
                            .bookCaption(color: Color.bookInkDark.opacity(0.5))
                        Spacer()
                        if let onDelete {
                            Button("Eliminar") {
                                onDelete()
                            }
                            .buttonStyle(.bordered)
                        }
                        Button("Guardar") {
                            saveChanges()
                        }
                        .buttonStyle(.borderedProminent)
#if !os(Windows)
                        .disabled(trimmedTitle.isEmpty)
#endif
                    }
                }
                .padding(16)
            }
#if os(iOS)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
#else
            .shelfFrame(width: pageW, height: innerH)
#endif
            .background(Color.bookPaper)

            // Pliegue central del lomo (gutter)
            bookGutter(accent: accent)

            // Página derecha: aportada por ViewPlugin (una o varias pestañas) o ficha resumen Ex Libris
#if os(iOS)
            rightBookPage(
                displayTitle: displayTitle,
                displayAuthor: trimmedAuthor.isEmpty ? "Autor desconocido" : trimmedAuthor,
                accent: accent,
                pageSize: nil
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
#else
            rightBookPage(
                displayTitle: displayTitle,
                displayAuthor: trimmedAuthor.isEmpty ? "Autor desconocido" : trimmedAuthor,
                accent: accent,
                pageSize: (width: pageW, height: innerH)
            )
#endif
        }
        .padding(8)
        .background(accent)
        .cornerRadius(12)
#if os(iOS)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
#endif
    }

    @ViewBuilder
    private func inlinePluginSections(accent: Color) -> some View {
        let sections = PluginRegistry.shared.bookDetailInlineSections(
            for: book,
            accentColor: accent,
            config: config
        )
        if !sections.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                ForEach(sections) { section in
                    section.makeView()
                }
            }
        }
    }

    @ViewBuilder
    private func rightBookPage(
        displayTitle: String,
        displayAuthor: String,
        accent: Color,
        pageSize: (width: Double, height: Double)?
    ) -> some View {
        let pluginPages = PluginRegistry.shared.bookDetailPages(
            for: book,
            accentColor: accent,
            pageSize: pageSize,
            config: config
        )

        if pluginPages.isEmpty {
            BookSummaryPageView(
                title: displayTitle,
                author: displayAuthor,
                status: currentStatus,
                accentColor: accent,
                pageSize: pageSize
            )
        } else if pluginPages.count == 1 {
            pluginPages[0].makeView()
        } else {
            let tabBarHeight: Double = 42.0
            let contentSize: (width: Double, height: Double)? = pageSize.map {
                (width: $0.width, height: max(200.0, $0.height - tabBarHeight))
            }
            let adjustedPages = PluginRegistry.shared.bookDetailPages(
                for: book,
                accentColor: accent,
                pageSize: contentSize,
                config: config
            )
            let activePage = adjustedPages.first(where: { $0.id == selectedPluginPageID }) ?? adjustedPages[0]

            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 6) {
                    ForEach(adjustedPages) { page in
                        let isSelected = page.id == activePage.id
                        Button(page.title) {
                            selectedPluginPageID = page.id
                        }
                        .buttonStyle(isSelected ? .borderedProminent : .bordered)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.bookPaperEdge.opacity(0.6))

                activePage.makeView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
#if !os(iOS)
            .shelfFrame(width: pageSize?.width ?? 360.0, height: pageSize?.height ?? 504.0)
#endif
            .background(Color.bookPaper)
        }
    }

    private func leftPageHeader(title: String, author: String, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Rectangle()
                    .fill(accent)
                    .frame(width: 4, height: 28)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.headline)
                        .foregroundColor(.bookInkDark)
                    Text(author)
                        .bookCaption(color: Color.bookInkDark.opacity(0.7))
                }
                Spacer()
            }
        }
    }

    private func statusSelector(accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Estado de lectura")
                .bookCaption(color: Color.bookInkDark.opacity(0.75))

            HStack(spacing: 4) {
                ForEach(ReadingStatus.allCases) { item in
                    let isSelected = currentStatus == item
                    Button(statusButtonLabel(for: item)) {
#if os(Windows)
                        draft.status = item
                        uiRevision &+= 1
#else
                        status = item
#endif
                    }
                    .buttonStyle(isSelected ? .borderedProminent : .bordered)
                }
            }
        }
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

    @ViewBuilder
    private var fieldsSection: some View {
#if os(Windows)
        let _ = uiRevision
        VStack(alignment: .leading, spacing: 8) {
            TextField("Título del libro", text: Binding(
                get: { draft.title },
                set: { draft.title = $0 }
            ))
            TextField("Autor (opcional)", text: Binding(
                get: { draft.author },
                set: { draft.author = $0 }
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
                Text("Introduce un título para guardar.")
                    .bookCaption(color: .red)
            }
        }
#else
        VStack(alignment: .leading, spacing: 8) {
            TextField("Título del libro", text: $title)
            TextField("Autor (opcional)", text: $author)
            Picker("Color", selection: $coverColor) {
                ForEach(BookColor.allCases) { color in
                    Text(color.rawValue).tag(color)
                }
            }
        }
#endif
    }

    private func bookGutter(accent: Color) -> some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(accent)
                .frame(width: 8, height: 28)
            Spacer(minLength: 0)
        }
        .frame(width: 10)
        .frame(maxHeight: .infinity)
        .background(Color.bookGutterShadow.opacity(0.18))
    }

    private func saveChanges() {
#if os(Windows)
        let titleToSave = draft.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !titleToSave.isEmpty else {
            draft.showTitleError = true
            uiRevision &+= 1
            return
        }
        draft.showTitleError = false
        let trimmedAuthor = draft.author.trimmingCharacters(in: .whitespacesAndNewlines)
        var updated = book
        updated.title = titleToSave
        updated.author = trimmedAuthor.isEmpty ? nil : trimmedAuthor
        updated.coverColor = draft.coverColor
        updated.status = draft.status
        book = updated
        onDone?()
#else
        var updated = book
        updated.title = trimmedTitle
        let trimmedAuthor = author.trimmingCharacters(in: .whitespacesAndNewlines)
        updated.author = trimmedAuthor.isEmpty ? nil : trimmedAuthor
        updated.coverColor = coverColor
        updated.status = status
        book = updated

        if let onDone {
            onDone()
        } else {
#if canImport(SwiftOpenUI)
            navigate.pop()
#else
            dismiss()
#endif
        }
#endif
    }
}
