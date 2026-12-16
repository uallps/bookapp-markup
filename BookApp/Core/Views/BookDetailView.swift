import Foundation
import SwiftUI

#if os(Windows)
/// Almacén mutable sin `@Observable` para que editar campos de texto en Win32
/// no dispare un `WM_SWIFTUI_REBUILD` en cada tecla ni destruya los controles.
final class BookDetailDraft {
    let bookID: UUID
    var title: String
    var author: String
    var totalPagesText: String
    var coverColor: BookColor
    var status: ReadingStatus
    var hasDueDate: Bool
    var dueDate: Date?
    var showTitleError: Bool = false

    init(book: Book, dueDate: Date?) {
        self.bookID = book.id
        self.title = book.title
        self.author = book.author ?? ""
        self.totalPagesText = book.totalPages.map(String.init) ?? ""
        self.coverColor = book.coverColor
        self.status = book.status
        self.hasDueDate = (dueDate != nil)
        self.dueDate = dueDate
    }
}
#endif

/// Detalle de un libro presentado como libro abierto a doble página tras una animación 3D de apertura:
/// - Página izquierda: ficha, selector visual de estado (`Pendiente`, `Leyendo`, `Terminado`) y edición.
/// - Página derecha: vista aportada por un `ViewPlugin` activo o `BookSummaryPageView` por defecto.
struct BookDetailView: View {
    @Binding var book: Book
    @Binding var dueDate: Date?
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
    @State private var totalPagesText: String
    @State private var coverColor: BookColor
    @State private var status: ReadingStatus
    @State private var draftDueDate: Date?
#endif

    @State private var hasOpened = false

#if os(Windows)
    init(
        book: Binding<Book>,
        dueDate: Binding<Date?>,
        draft: BookDetailDraft? = nil,
        popupWidth: Double? = nil,
        popupHeight: Double? = nil,
        onDelete: (() -> Void)? = nil,
        onDone: (() -> Void)? = nil
    ) {
        _book = book
        _dueDate = dueDate
        self.popupWidth = popupWidth
        self.popupHeight = popupHeight
        self.onDelete = onDelete
        self.onDone = onDone
        self.draft = draft ?? BookDetailDraft(book: book.wrappedValue, dueDate: dueDate.wrappedValue)
    }
#else
    init(
        book: Binding<Book>,
        dueDate: Binding<Date?>,
        popupWidth: Double? = nil,
        popupHeight: Double? = nil,
        onDelete: (() -> Void)? = nil,
        onDone: (() -> Void)? = nil
    ) {
        _book = book
        _dueDate = dueDate
        self.popupWidth = popupWidth
        self.popupHeight = popupHeight
        self.onDelete = onDelete
        self.onDone = onDone
        let current = book.wrappedValue
        _title = State(wrappedValue: current.title)
        _author = State(wrappedValue: current.author ?? "")
        _totalPagesText = State(wrappedValue: current.totalPages.map(String.init) ?? "")
        _coverColor = State(wrappedValue: current.coverColor)
        _status = State(wrappedValue: current.status)
        _draftDueDate = State(wrappedValue: dueDate.wrappedValue)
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

    private var currentPagesInt: Int? {
#if os(Windows)
        Int(draft.totalPagesText.trimmingCharacters(in: .whitespacesAndNewlines))
#else
        Int(totalPagesText.trimmingCharacters(in: .whitespacesAndNewlines))
#endif
    }

    private var estimatedReadingTimeText: String? {
        guard let pages = currentPagesInt, pages > 0 else { return nil }
        let totalMinutes = max(10, Int((Double(pages) / 45.0 * 60.0).rounded()))
        let hours = totalMinutes / 60
        let mins = totalMinutes % 60
        if hours > 0 && mins > 0 {
            return "~\(hours)h \(mins)m"
        } else if hours > 0 {
            return "~\(hours)h"
        }
        return "~\(mins) min"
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
            // Página izquierda: ficha, selector de estado y formulario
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

            // Página derecha: aportada por ViewPlugin (p. ej. Notas) o ficha resumen Ex Libris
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
    private func rightBookPage(
        displayTitle: String,
        displayAuthor: String,
        accent: Color,
        pageSize: (width: Double, height: Double)?
    ) -> some View {
        if let pluginPage = PluginRegistry.shared.bookDetailPageView(
            for: book,
            accentColor: accent,
            pageSize: pageSize,
            isEnabled: config.showNotes
        ) {
            pluginPage
        } else {
            BookSummaryPageView(
                title: displayTitle,
                author: displayAuthor,
                status: currentStatus,
                totalPages: currentPagesInt,
                estimatedReadingTime: estimatedReadingTimeText,
                accentColor: accent,
                pageSize: pageSize
            )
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

            HStack(spacing: 8) {
                if let pages = currentPagesInt, pages > 0 {
                    infoPill("\(pages) págs.", accent: accent)
                }
                if let timeText = estimatedReadingTimeText {
                    infoPill(timeText, accent: accent)
                }
#if Prioridades
                if let priority = book.priority {
                    infoPill("Prioridad: \(priority.rawValue)", accent: priority.color)
                }
#endif
                Spacer()
            }
        }
    }

    private func infoPill(_ text: String, accent: Color) -> some View {
        Text(text)
            .bookCaption(color: accent)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(accent.opacity(0.12))
            .cornerRadius(6)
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
            Toggle("Fecha de vencimiento", isOn: Binding(
                get: { draft.hasDueDate },
                set: { newValue in
                    draft.hasDueDate = newValue
                    draft.dueDate = newValue ? (draft.dueDate ?? Date()) : nil
                    uiRevision &+= 1
                }
            ))
            if draft.hasDueDate {
                DatePicker("Vence", selection: Binding(
                    get: { draft.dueDate ?? Date() },
                    set: { draft.dueDate = $0 }
                ))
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
            TextField("Total de páginas (opcional)", text: $totalPagesText)
            Picker("Color", selection: $coverColor) {
                ForEach(BookColor.allCases) { color in
                    Text(color.rawValue).tag(color)
                }
            }
            DueDateDetailView(dueDate: $draftDueDate)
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
        let pages = Int(draft.totalPagesText.trimmingCharacters(in: .whitespacesAndNewlines))
        var updated = book
        updated.title = titleToSave
        updated.author = trimmedAuthor.isEmpty ? nil : trimmedAuthor
        updated.totalPages = pages
        updated.coverColor = draft.coverColor
        updated.status = draft.status
        book = updated
        dueDate = draft.hasDueDate ? (draft.dueDate ?? Date()) : nil
        onDone?()
#else
        var updated = book
        updated.title = trimmedTitle
        let trimmedAuthor = author.trimmingCharacters(in: .whitespacesAndNewlines)
        updated.author = trimmedAuthor.isEmpty ? nil : trimmedAuthor
        let trimmedPages = totalPagesText.trimmingCharacters(in: .whitespacesAndNewlines)
        updated.totalPages = trimmedPages.isEmpty ? nil : Int(trimmedPages)
        updated.coverColor = coverColor
        updated.status = status

        book = updated
        dueDate = draftDueDate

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
