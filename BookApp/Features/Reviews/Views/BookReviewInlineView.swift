#if Valoraciones
import Foundation
import SwiftUI

#if os(Windows)
/// Almacén mutable sin `@Observable` para que teclear la reseña en Win32
/// no dispare un `WM_SWIFTUI_REBUILD` en cada tecla ni destruya los controles.
private final class ReviewEditorDraft {
    var stars: Int = 0
    var text: String = ""
    var showStarsError: Bool = false

    func reset() {
        stars = 0
        text = ""
        showStarsError = false
    }

    func load(from review: BookReview) {
        stars = review.stars
        text = review.text
        showStarsError = false
    }
}
#endif

/// Sección compacta de la página izquierda del libro abierto: consulta, crea, edita
/// y elimina la valoración (1–5 estrellas y reseña breve) del libro.
struct BookReviewInlineView: View {
    let bookID: UUID
    let accentColor: Color
    let plugin: ReviewsPlugin

    @State private var isEditing = false

#if os(Windows)
    @State private var draft = ReviewEditorDraft()
    @State private var uiRevision: Int = 0
#else
    @State private var editingStars: Int = 0
    @State private var reviewText: String = ""
    @State private var showStarsError: Bool = false
#endif

    private var review: BookReview? {
        plugin.review(for: bookID)
    }

    private var currentStars: Int {
#if os(Windows)
        draft.stars
#else
        editingStars
#endif
    }

    var body: some View {
#if os(Windows)
        let _ = uiRevision
#endif
        let existing = review

        return VStack(alignment: .leading, spacing: 8) {
            headerRow(hasReview: existing != nil)

            if isEditing {
                editorCard
            } else if let existing {
                reviewSummary(existing)
            } else {
                emptyState
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.bookPaperEdge.opacity(0.5))
        .cornerRadius(8)
    }

    // MARK: - Cabecera

    private func headerRow(hasReview: Bool) -> some View {
        HStack(spacing: 6) {
            Rectangle()
                .fill(accentColor)
                .frame(width: 3, height: 12)

            Text("Valoración")
                .bookCaption(color: .bookInkDark.opacity(0.75))

            Spacer()

            if hasReview && !isEditing {
                Button("Editar") {
                    openEditor()
                }
                .buttonStyle(.bordered)

                Button("Eliminar") {
                    deleteReview()
                }
                .buttonStyle(.bordered)
            }
        }
    }

    // MARK: - Consulta

    private func reviewSummary(_ existing: BookReview) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Text(Self.starGlyphs(filled: existing.stars))
                    .font(.headline)
                    .foregroundColor(.bookStar)

                Text("\(existing.stars)/5")
                    .bookCaption(color: .bookInkDark.opacity(0.65))
            }

            if existing.text.isEmpty {
                Text("Sin reseña")
                    .bookCaption(color: .bookInkDark.opacity(0.55))
            } else {
                Text(existing.text)
                    .font(.body)
                    .foregroundColor(.bookInkDark)
            }
        }
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Este libro aún no tiene valoración.")
                .bookCaption(color: .bookInkDark.opacity(0.7))

            Button("★ Añadir valoración") {
                openEditor()
            }
            .buttonStyle(.borderedProminent)
        }
    }

    // MARK: - Editor inline (crear / editar)

    private var editorCard: some View {
#if os(Windows)
        let _ = uiRevision
#endif
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 4) {
                ForEach(0..<5, id: \.self) { index in
                    let star = index + 1
                    let isSelected = star <= currentStars
                    Button(Self.starGlyph(star, selected: isSelected)) {
                        selectStars(star)
                    }
                    .buttonStyle(.plain)
                    .foregroundColor(isSelected ? .bookStar : .bookInkDark.opacity(0.4))
                }

                Spacer(minLength: 0)

                if currentStars > 0 {
                    Text("\(currentStars)/5")
                        .bookCaption(color: .bookInkDark.opacity(0.7))
                }
            }

#if os(Windows)
            TextField("Reseña breve (opcional)", text: Binding(
                get: { draft.text },
                set: { draft.text = $0 }
            ))
            if draft.showStarsError {
                Text("Elige de 1 a 5 estrellas.")
                    .bookCaption(color: .red)
            }
#else
            TextField("Reseña breve (opcional)", text: $reviewText)
            if showStarsError {
                Text("Elige de 1 a 5 estrellas.")
                    .bookCaption(color: .red)
            }
#endif

            HStack(spacing: 8) {
                Spacer()

                Button("Cancelar") {
                    closeEditor()
                }
                .buttonStyle(.bordered)

                Button("Guardar") {
                    saveEditor()
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(8)
        .background(Color.bookPaperEdge.opacity(0.65))
        .cornerRadius(6)
    }

    // MARK: - Acciones

    private func openEditor() {
#if os(Windows)
        if let existing = review {
            draft.load(from: existing)
        } else {
            draft.reset()
        }
        uiRevision &+= 1
#else
        if let existing = review {
            editingStars = existing.stars
            reviewText = existing.text
        } else {
            editingStars = 0
            reviewText = ""
        }
        showStarsError = false
#endif
        isEditing = true
    }

    private func closeEditor() {
        isEditing = false
#if os(Windows)
        draft.reset()
        uiRevision &+= 1
#else
        editingStars = 0
        reviewText = ""
        showStarsError = false
#endif
    }

    private func selectStars(_ stars: Int) {
#if os(Windows)
        draft.stars = stars
        draft.showStarsError = false
        uiRevision &+= 1
#else
        editingStars = stars
        showStarsError = false
#endif
    }

    private func saveEditor() {
#if os(Windows)
        let stars = draft.stars
        guard (1...5).contains(stars) else {
            draft.showStarsError = true
            uiRevision &+= 1
            return
        }
        let text = draft.text
#else
        let stars = editingStars
        guard (1...5).contains(stars) else {
            showStarsError = true
            return
        }
        let text = reviewText
#endif
        plugin.saveReview(for: bookID, stars: stars, text: text)
        closeEditor()
    }

    private func deleteReview() {
        plugin.deleteReview(for: bookID)
    }

    // MARK: - Glifos

    private static func starGlyph(_ star: Int, selected: Bool) -> String {
        selected ? "★" : "☆"
    }

    private static func starGlyphs(filled: Int) -> String {
        let count = max(0, min(5, filled))
        return String(repeating: "★", count: count) + String(repeating: "☆", count: 5 - count)
    }
}
#endif
