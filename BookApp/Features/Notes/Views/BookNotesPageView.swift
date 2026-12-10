#if Notas
import Foundation
import SwiftUI

#if os(Windows)
/// Almacén mutable sin `@Observable` para que editar campos de texto en Win32
/// no dispare un `WM_SWIFTUI_REBUILD` en cada tecla ni destruya los controles.
private final class NoteEditorDraft {
    var editingNoteID: UUID? = nil
    var content: String = ""
    var kind: NoteKind = .note
    var pageText: String = ""
    var showContentError: Bool = false

    func resetForCreate() {
        editingNoteID = nil
        content = ""
        kind = .note
        pageText = ""
        showContentError = false
    }

    func load(from note: BookNote) {
        editingNoteID = note.id
        content = note.content
        kind = note.kind
        pageText = note.page.map(String.init) ?? ""
        showContentError = false
    }
}
#endif

/// Página derecha del libro abierto cuando la feature de Notas está activa:
/// permite crear, listar, editar y eliminar notas y citas de un libro.
struct BookNotesPageView: View {
    let bookID: UUID
    let bookTitle: String
    let accentColor: Color
    var pageSize: (width: Double, height: Double)? = nil
    let plugin: NotesPlugin

    @State private var isEditorVisible = false

#if os(Windows)
    @State private var draft = NoteEditorDraft()
    @State private var uiRevision: Int = 0
#else
    @State private var editingNoteID: UUID? = nil
    @State private var contentText: String = ""
    @State private var selectedKind: NoteKind = .note
    @State private var pageText: String = ""
    @State private var showContentError: Bool = false
#endif

    private var bookNotes: [BookNote] {
        plugin.notes(for: bookID)
    }

    private var currentKind: NoteKind {
#if os(Windows)
        draft.kind
#else
        selectedKind
#endif
    }

    private var isEditingExisting: Bool {
#if os(Windows)
        draft.editingNoteID != nil
#else
        editingNoteID != nil
#endif
    }

    private var trimmedContent: String {
#if os(Windows)
        draft.content.trimmingCharacters(in: .whitespacesAndNewlines)
#else
        contentText.trimmingCharacters(in: .whitespacesAndNewlines)
#endif
    }

    var body: some View {
#if os(Windows)
        let _ = uiRevision
#endif
        let items = bookNotes

        return Group {
            if let size = pageSize {
                pageContent(items: items)
                    .shelfFrame(width: size.width, height: size.height)
            } else {
                pageContent(items: items)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
        }
    }

    private func pageContent(items: [BookNote]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            headerBar(count: items.count)

            Rectangle()
                .fill(accentColor.opacity(0.45))
                .frame(height: 1.5)

            if isEditorVisible {
                editorCard
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    if items.isEmpty && !isEditorVisible {
                        emptyStateCard
                    } else {
                        ForEach(items) { note in
                            noteCard(note)
                        }
                    }
                }
                .padding(.vertical, 2)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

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

    // MARK: - Cabecera

    private func headerBar(count: Int) -> some View {
        HStack(spacing: 8) {
#if os(Windows)
            Text("✎")
                .font(.headline)
                .foregroundColor(accentColor)
#else
            Image(systemName: "pencil")
                .foregroundColor(accentColor)
#endif
            Text("Notas y citas")
                .font(.headline)
                .foregroundColor(.bookInkDark)

            if count > 0 {
                Text("\(count)")
                    .bookCaption(color: accentColor)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(accentColor.opacity(0.12))
                    .cornerRadius(6)
            }

            Spacer()

            if !isEditorVisible {
                Button("+ Añadir") {
                    openCreateEditor()
                }
                .buttonStyle(.borderedProminent)
            }
        }
    }

    // MARK: - Editor inline (crear / editar)

    private var editorCard: some View {
#if os(Windows)
        let _ = uiRevision
#endif
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Text(isEditingExisting ? "Editar entrada" : "Nueva entrada")
                    .bookCaption(color: .bookInkDark.opacity(0.75))

                Spacer()

                ForEach(NoteKind.allCases) { item in
                    let isSelected = currentKind == item
                    Button(item.rawValue) {
#if os(Windows)
                        draft.kind = item
                        uiRevision &+= 1
#else
                        selectedKind = item
#endif
                    }
                    .buttonStyle(isSelected ? .borderedProminent : .bordered)
                }
            }

#if os(Windows)
            TextField("Escribe tu nota o cita…", text: Binding(
                get: { draft.content },
                set: { draft.content = $0 }
            ))
            TextField("Página (opcional)", text: Binding(
                get: { draft.pageText },
                set: { draft.pageText = $0 }
            ))
            if draft.showContentError {
                Text("Escribe el contenido antes de guardar.")
                    .bookCaption(color: .red)
            }
#else
            TextField("Escribe tu nota o cita…", text: $contentText)
            TextField("Página (opcional)", text: $pageText)
            if showContentError {
                Text("Escribe el contenido antes de guardar.")
                    .bookCaption(color: .red)
            }
#endif

            HStack(spacing: 8) {
                Spacer()
                Button("Cancelar") {
                    closeEditor()
                }
                .buttonStyle(.bordered)

                Button(isEditingExisting ? "Actualizar" : "Guardar") {
                    saveEditor()
                }
                .buttonStyle(.borderedProminent)
#if !os(Windows)
                .disabled(trimmedContent.isEmpty)
#endif
            }
        }
        .padding(10)
        .background(Color.bookPaperEdge.opacity(0.65))
        .cornerRadius(8)
    }

    // MARK: - Listado y estado vacío

    private var emptyStateCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            ruledLines(count: 2)

            VStack(alignment: .leading, spacing: 4) {
                Text("Cuaderno de «\(bookTitle)»")
                    .font(.subheadline)
                    .foregroundColor(.bookInkDark)
                Text("Guarda tus citas favoritas, ideas clave y apuntes de lectura.")
                    .bookCaption(color: .bookInkDark.opacity(0.7))
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.bookPaperEdge.opacity(0.5))
            .cornerRadius(8)

            ruledLines(count: 4)
        }
    }

    private func noteCard(_ note: BookNote) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Text(note.kind.rawValue)
                    .bookCaption(color: accentColor)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(accentColor.opacity(0.14))
                    .cornerRadius(5)

                if let page = note.page {
                    Text("pág. \(page)")
                        .bookCaption(color: .bookInkDark.opacity(0.65))
                }

                Spacer()

                Text(Self.compactDate(note.createdAt))
                    .bookCaption(color: .bookInkDark.opacity(0.55))
            }

            if note.kind == .quote {
                HStack(alignment: .top, spacing: 8) {
                    Rectangle()
                        .fill(accentColor)
                        .frame(width: 3, height: 18)
                        .cornerRadius(1.5)
                    Text("«\(note.content)»")
                        .font(.body)
                        .foregroundColor(.bookInkDark)
                }
            } else {
                Text(note.content)
                    .font(.body)
                    .foregroundColor(.bookInkDark)
            }

            HStack(spacing: 6) {
                Spacer()
                Button("Editar") {
                    openEditEditor(for: note)
                }
                .buttonStyle(.bordered)

                Button("Eliminar") {
                    deleteNote(note)
                }
                .buttonStyle(.bordered)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.bookPaperEdge.opacity(0.45))
        .cornerRadius(8)
    }

    @ViewBuilder
    private func ruledLines(count: Int) -> some View {
        VStack(spacing: 16) {
            ForEach(0..<count, id: \.self) { _ in
                Rectangle()
                    .fill(Color.bookPaperRule.opacity(0.75))
                    .frame(height: 1)
            }
        }
        .padding(.vertical, 2)
    }

    // MARK: - Acciones CRUD

    private func openCreateEditor() {
#if os(Windows)
        draft.resetForCreate()
        uiRevision &+= 1
#else
        editingNoteID = nil
        contentText = ""
        selectedKind = .note
        pageText = ""
        showContentError = false
#endif
        isEditorVisible = true
    }

    private func openEditEditor(for note: BookNote) {
#if os(Windows)
        draft.load(from: note)
        uiRevision &+= 1
#else
        editingNoteID = note.id
        contentText = note.content
        selectedKind = note.kind
        pageText = note.page.map(String.init) ?? ""
        showContentError = false
#endif
        isEditorVisible = true
    }

    private func closeEditor() {
        isEditorVisible = false
#if os(Windows)
        draft.resetForCreate()
        uiRevision &+= 1
#else
        editingNoteID = nil
        contentText = ""
        pageText = ""
        showContentError = false
#endif
    }

    private func saveEditor() {
#if os(Windows)
        let trimmed = draft.content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            draft.showContentError = true
            uiRevision &+= 1
            return
        }
        let parsedPage = Int(draft.pageText.trimmingCharacters(in: .whitespacesAndNewlines))
        if let id = draft.editingNoteID,
           var existing = bookNotes.first(where: { $0.id == id }) {
            existing.content = trimmed
            existing.kind = draft.kind
            existing.page = parsedPage
            plugin.updateNote(existing)
        } else {
            plugin.addNote(for: bookID, content: trimmed, kind: draft.kind, page: parsedPage)
        }
#else
        let trimmed = contentText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            showContentError = true
            return
        }
        let parsedPage = Int(pageText.trimmingCharacters(in: .whitespacesAndNewlines))
        if let id = editingNoteID,
           var existing = bookNotes.first(where: { $0.id == id }) {
            existing.content = trimmed
            existing.kind = selectedKind
            existing.page = parsedPage
            plugin.updateNote(existing)
        } else {
            plugin.addNote(for: bookID, content: trimmed, kind: selectedKind, page: parsedPage)
        }
#endif
        closeEditor()
    }

    private func deleteNote(_ note: BookNote) {
#if os(Windows)
        if draft.editingNoteID == note.id {
            closeEditor()
        }
#else
        if editingNoteID == note.id {
            closeEditor()
        }
#endif
        plugin.deleteNote(id: note.id)
    }

    private static func compactDate(_ date: Date) -> String {
        let c = Calendar.current.dateComponents([.day, .month, .year], from: date)
        let d = c.day ?? 1
        let m = c.month ?? 1
        let y = (c.year ?? 0) % 100
        return "\(d < 10 ? "0" : "")\(d)/\(m < 10 ? "0" : "")\(m)/\(y < 10 ? "0" : "")\(y)"
    }
}
#endif

