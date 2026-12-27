import Foundation
import SwiftUI

#if os(Windows)
/// Almacén mutable sin `@Observable` para que editar campos en Win32
/// no dispare un `WM_SWIFTUI_REBUILD` en cada tecla ni destruya los controles.
final class BookDetailDraft {
    let bookID: UUID
    var title: String
    var author: String
    var totalPagesText: String
    var coverColor: BookColor
    var isRead: Bool
    var readingStatus: ReadingStatus
    var hasDueDate: Bool
    var dueDate: Date?
    var showTitleError: Bool = false

    init(book: Book, dueDate: Date?) {
        self.bookID = book.id
        self.title = book.title
        self.author = book.author ?? ""
        self.totalPagesText = book.totalPages.map(String.init) ?? ""
        self.coverColor = book.coverColor
        self.isRead = book.isRead
        self.readingStatus = book.effectiveStatus
        self.hasDueDate = (dueDate != nil)
        self.dueDate = dueDate
    }
}
#endif

/// Detalle de un libro. Recibe un enlace (@Binding) al libro de la lista:
/// lo que se edita aquí cambia el libro del ViewModel, sin copias.
/// La fecha la edita la vista del plugin de fechas, que el detalle conoce directamente.
struct BookDetailView: View {
    @Binding var book: Book
    @Binding var dueDate: Date?
#if os(Windows)
    let draft: BookDetailDraft
    var onDone: (() -> Void)? = nil
    @State private var uiRevision: Int = 0

    init(
        book: Binding<Book>,
        dueDate: Binding<Date?>,
        draft: BookDetailDraft? = nil,
        onDone: (() -> Void)? = nil
    ) {
        _book = book
        _dueDate = dueDate
        self.onDone = onDone
        self.draft = draft ?? BookDetailDraft(book: book.wrappedValue, dueDate: dueDate.wrappedValue)
    }
#endif

    var body: some View {
#if os(Windows)
        let _ = uiRevision
        VStack(alignment: .leading, spacing: 10) {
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
                set: { draft.coverColor = $0 }
            )) {
                ForEach(BookColor.allCases) { color in
                    Text(color.rawValue).tag(color)
                }
            }
            Picker("Estado", selection: Binding(
                get: { draft.readingStatus },
                set: { newStatus in
                    draft.readingStatus = newStatus
                    draft.isRead = (newStatus == .completed)
                    uiRevision &+= 1
                }
            )) {
                ForEach(ReadingStatus.allCases) { status in
                    Text(status.rawValue).tag(status)
                }
            }
            Toggle("Leído", isOn: Binding(
                get: { draft.isRead },
                set: { newValue in
                    draft.isRead = newValue
                    draft.readingStatus = newValue ? .completed : .pending
                    uiRevision &+= 1
                }
            ))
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

            Spacer(minLength: 0)

            HStack {
                Spacer()
                Button("Guardar") {
                    let trimmedTitle = draft.title.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmedTitle.isEmpty else {
                        draft.showTitleError = true
                        uiRevision &+= 1
                        return
                    }
                    draft.showTitleError = false
                    let trimmedAuthor = draft.author.trimmingCharacters(in: .whitespacesAndNewlines)
                    let pages = Int(draft.totalPagesText.trimmingCharacters(in: .whitespacesAndNewlines))
                    var updated = book
                    updated.title = trimmedTitle
                    updated.author = trimmedAuthor.isEmpty ? nil : trimmedAuthor
                    updated.totalPages = pages
                    updated.coverColor = draft.coverColor
                    updated.effectiveStatus = draft.readingStatus
                    book = updated
                    dueDate = draft.hasDueDate ? (draft.dueDate ?? Date()) : nil
                    onDone?()
                }
            }
        }
        .padding(16)
#else
        Form {
            TextField("Título del libro", text: $book.title)
            TextField("Autor (opcional)", text: authorBinding)
            TextField("Total de páginas (opcional)", text: totalPagesBinding)
            Picker("Color", selection: $book.coverColor) {
                ForEach(BookColor.allCases) { color in
                    Text(color.rawValue).tag(color)
                }
            }
            Picker("Estado", selection: $book.effectiveStatus) {
                ForEach(ReadingStatus.allCases) { status in
                    Text(status.rawValue).tag(status)
                }
            }
            Toggle("Leído", isOn: isReadBinding)
            DueDateDetailView(dueDate: $dueDate)
        }
        .navigationTitle(book.title)
#endif
    }

    private var isReadBinding: Binding<Bool> {
        Binding(
            get: { book.isRead },
            set: { book.effectiveStatus = $0 ? .completed : .pending }
        )
    }

    private var authorBinding: Binding<String> {
        Binding(
            get: { book.author ?? "" },
            set: {
                let trimmed = $0.trimmingCharacters(in: .whitespacesAndNewlines)
                book.author = trimmed.isEmpty ? nil : $0
            }
        )
    }

    private var totalPagesBinding: Binding<String> {
        Binding(
            get: { book.totalPages.map(String.init) ?? "" },
            set: {
                let trimmed = $0.trimmingCharacters(in: .whitespacesAndNewlines)
                book.totalPages = trimmed.isEmpty ? nil : Int(trimmed)
            }
        )
    }
}
