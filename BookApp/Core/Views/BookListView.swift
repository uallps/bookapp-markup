import Foundation
import SwiftUI

private struct ShelfSegment: Identifiable {
    enum Kind {
        case book(Book)
        case gap(count: Int)
    }

    let id: String
    let kind: Kind
}

private struct ShelfRow: Identifiable {
    let id: Int
    let segments: [ShelfSegment]
}

private enum ActivePopup: Equatable {
    case book(UUID)
    case addBook
    case settings
    case plugin(String)
}

/// Contenido interior de la estantería, aislado dentro del `ScrollView` para que
/// al mover o añadir libros no se reconstruya el `ScrollView` ni se pierda el scroll en Linux.
private struct ShelfGridContentView: View {
    let viewModel: BookListViewModel
    let isReordering: Bool
    let cellWidth: Double
    let cellHeight: Double
    let woodHeight: Double
    let rowWidth: Double
    var onSelectBook: ((UUID) -> Void)? = nil

    @Environment(AppConfig.self) private var config
    @Environment(DueDatePlugin.self) private var dueDates

    private let fixedColumns = BookListViewModel.booksPerShelf
    private let fixedRows = BookListViewModel.fixedShelves

    private var shelves: [ShelfRow] {
        (0..<fixedRows).map { row in
            var segments: [ShelfSegment] = []
            var emptyRun = 0
            var runStart = 0

            for col in 0..<fixedColumns {
                if let book = viewModel.book(atRow: row, col: col) {
                    if emptyRun > 0 {
                        segments.append(ShelfSegment(id: "g-\(row)-\(runStart)", kind: .gap(count: emptyRun)))
                        emptyRun = 0
                    }
                    segments.append(ShelfSegment(id: "b-\(book.id.uuidString)", kind: .book(book)))
                } else {
                    if emptyRun == 0 { runStart = col }
                    emptyRun += 1
                }
            }
            if emptyRun > 0 {
                segments.append(ShelfSegment(id: "g-\(row)-\(runStart)", kind: .gap(count: emptyRun)))
            }
            return ShelfRow(id: row, segments: segments)
        }
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(shelves) { shelf in
                    VStack(alignment: .leading, spacing: 0) {
                        HStack(alignment: .bottom, spacing: 1) {
                            ForEach(shelf.segments) { segment in
                                switch segment.kind {
                                case .book(let book):
                                    bookItem(book: book)
                                case .gap(let count):
                                    let gapWidth = Double(count) * cellWidth + Double(max(0, count - 1))
                                    Spacer(minLength: 0)
                                        .shelfFrame(width: gapWidth, height: cellHeight)
                                }
                            }
                        }
                        .shelfFrame(width: rowWidth, height: cellHeight)

                        shelfPlank
                    }
                }
            }

            if isReordering {
                ShelfDragOverlayView(
                    books: viewModel.books,
                    columns: fixedColumns,
                    rows: fixedRows,
                    slotWidth: cellWidth,
                    slotHeight: cellHeight,
                    woodHeight: woodHeight,
                    backgroundRGB: config.shelfBgRGB,
                    onMove: { bookID, targetRow, targetCol in
                        viewModel.moveBook(id: bookID, toRow: targetRow, toCol: targetCol)
                    }
                )
            }
        }
    }

    @ViewBuilder
    private var shelfPlank: some View {
#if os(Windows)
        Rectangle()
            .fill(config.shelfWoodColor)
            .shelfFrame(width: rowWidth, height: woodHeight)
#else
        Rectangle()
            .fill(config.shelfWoodColor)
            .shelfFrame(width: rowWidth, height: woodHeight)
            .cornerRadius(5)
            .shadow(radius: 3, y: 2)
#endif
    }

    @ViewBuilder
    private func bookItem(book: Book) -> some View {
        if isReordering {
            BookRowView(
                book: book,
                cellWidth: cellWidth,
                cellHeight: cellHeight,
                dueDate: dueDates.dueDate(for: book.id),
                showDueDates: config.showDueDates,
                showPriorities: config.showPriorities,
                isReordering: true
            )
        } else {
#if os(iOS)
            NavigationLink(destination: BookDetailView(book: binding(for: book), dueDate: dueDateBinding(for: book))) {
                BookRowView(
                    book: book,
                    cellWidth: cellWidth,
                    cellHeight: cellHeight,
                    dueDate: dueDates.dueDate(for: book.id),
                    showDueDates: config.showDueDates,
                    showPriorities: config.showPriorities
                )
                .contextMenu {
                    Button("Eliminar libro") {
                        viewModel.removeBook(id: book.id)
                    }
                }
            }
            .buttonStyle(.plain)
            .shelfFrame(width: cellWidth, height: cellHeight)
#elseif os(Windows)
            BookRowView(
                book: book,
                cellWidth: cellWidth,
                cellHeight: cellHeight,
                dueDate: dueDates.dueDate(for: book.id),
                showDueDates: config.showDueDates,
                showPriorities: config.showPriorities
            )
            .onTapGesture(count: 2) {
                onSelectBook?(book.id)
            }
            .contextMenu {
                Button("Eliminar libro") {
                    viewModel.removeBook(id: book.id)
                }
            }
            .shelfFrame(width: cellWidth, height: cellHeight)
#else
            BookRowView(
                book: book,
                cellWidth: cellWidth,
                cellHeight: cellHeight,
                dueDate: dueDates.dueDate(for: book.id),
                showDueDates: config.showDueDates,
                showPriorities: config.showPriorities,
                onSelect: { onSelectBook?(book.id) }
            )
            .contextMenu {
                Button("Eliminar libro") {
                    viewModel.removeBook(id: book.id)
                }
            }
            .shelfFrame(width: cellWidth, height: cellHeight)
#endif
        }
    }

#if os(iOS)
    private func binding(for book: Book) -> Binding<Book> {
        Binding(
            get: { viewModel.book(id: book.id) ?? book },
            set: { viewModel.updateBook($0) }
        )
    }

    private func dueDateBinding(for book: Book) -> Binding<Date?> {
        let plugin = dueDates
        return Binding(
            get: { plugin.dueDate(for: book.id) },
            set: { plugin.setDueDate($0, for: book.id) }
        )
    }
#endif
}

struct BookListView: View {
    @Environment(BookListViewModel.self) private var viewModel
    @State private var isReordering = false
#if os(iOS)
    @State private var showingAddBook = false
#else
    @State private var activePopup: ActivePopup? = nil
#endif
#if os(Windows)
    @State private var editingDraft: BookDetailDraft?
    @State private var addingDraft: AddBookDraft?
    @State private var containerWidth: Double = 760
    @State private var containerHeight: Double = 560
#else
    @State private var containerWidth: Double = 650
    @State private var containerHeight: Double = 560
#endif
    /// La configuración la crea la app y llega por el entorno: es la misma que edita Ajustes.
    @Environment(AppConfig.self) private var config
    @Environment(DueDatePlugin.self) private var dueDates

    private let fixedColumns = BookListViewModel.booksPerShelf

    /// Ancho dinámico de cada celda para rellenar la anchura, manteniendo proporción de lomo de libro (~1 : 2.55).
    private var cellWidth: Double {
        let gaps = Double(fixedColumns - 1)
        return max(32.0, ((containerWidth - gaps - 2.0) / Double(fixedColumns)).rounded(.down))
    }

    /// Alto proporcional al ancho de la celda para que los libros nunca se deformen.
    private var cellHeight: Double {
        (cellWidth * 2.55).rounded()
    }

    /// Grosor estilizado y moderno de cada balda flotante.
    private var woodHeight: Double {
        max(8.0, (cellWidth * 0.16).rounded())
    }

    private var rowTotalWidth: Double {
        cellWidth * Double(fixedColumns) + Double(fixedColumns - 1)
    }

    var body: some View {
        let currentCellWidth = cellWidth
        let currentCellHeight = cellHeight
        let currentWoodHeight = woodHeight
        let currentRowWidth = rowTotalWidth

#if os(iOS)
        NavigationStack {
            ZStack(alignment: .topLeading) {
                GeometryReader { geo in
                    let measured = Double(geo.size.width)
                    let _ = updateWidthIfNeeded(measured)
                    Color.clear
                }

                ScrollView {
                    ShelfGridContentView(
                        viewModel: viewModel,
                        isReordering: isReordering,
                        cellWidth: currentCellWidth,
                        cellHeight: currentCellHeight,
                        woodHeight: currentWoodHeight,
                        rowWidth: currentRowWidth
                    )
                }
                .frame(minWidth: 0, maxWidth: .infinity)
            }
            .frame(minWidth: 0, maxWidth: .infinity)
            .background(config.shelfBackgroundColor)
            .toolbar {
                Button {
                    isReordering.toggle()
                } label: {
                    Image(systemName: isReordering ? "checkmark.circle.fill" : "arrow.up.arrow.down")
                }
                Button {
                    showingAddBook = true
                } label: {
                    Image(systemName: "plus.circle.fill")
                }
            }
            .sheet(isPresented: $showingAddBook) {
                AddBookView(
                    onCreate: { newBook in
                        showingAddBook = false
                        viewModel.addBook(newBook)
                    },
                    onCancel: {
                        showingAddBook = false
                    }
                )
            }
            .navigationTitle("Libros")
        }
#else
        ZStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 0) {
                shelfHeader

                if isReordering {
                    reorderBanner
                }

                ZStack(alignment: .topLeading) {
                    GeometryReader { geo in
                        let measuredW = Double(geo.size.width)
                        let measuredH = Double(geo.size.height)
                        let _ = updateSizeIfNeeded(width: measuredW, height: measuredH)
                        Color.clear
                    }

                    ScrollView {
                        ShelfGridContentView(
                            viewModel: viewModel,
                            isReordering: isReordering,
                            cellWidth: currentCellWidth,
                            cellHeight: currentCellHeight,
                            woodHeight: currentWoodHeight,
                            rowWidth: currentRowWidth,
                            onSelectBook: { id in
#if os(Windows)
                                if let book = viewModel.book(id: id) {
                                    editingDraft = BookDetailDraft(book: book, dueDate: dueDates.dueDate(for: id))
                                }
#endif
                                activePopup = .book(id)
                            }
                        )
#if os(Windows)
                        .background(config.shelfBackgroundColor)
#endif
                    }
                    .frame(minWidth: 0, maxWidth: .infinity)
                }
                .frame(minWidth: 0, maxWidth: .infinity)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(config.shelfBackgroundColor)

            if let popup = activePopup {
                ZStack(alignment: .center) {
                    VStack(spacing: 0) {
                        Color.black
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .opacity(0.45)
                    .onTapGesture {
                        closePopup()
                    }

                    popupContent(for: popup, width: popupWidth, height: popupHeight)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
#endif
    }

#if !os(iOS)
    // MARK: - Cabecera orgánica de la biblioteca

    private var shelfHeader: some View {
        let totalCount = viewModel.books.count
        let readingCount = viewModel.books.filter { $0.status == .reading }.count
        let finishedCount = viewModel.books.filter { $0.status == .finished }.count

        return HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Mi Biblioteca")
                    .font(.title2)
                    .foregroundColor(.bookInkDark)

                HStack(spacing: 6) {
                    headerStatPill("\(totalCount) \(totalCount == 1 ? "libro" : "libros")")
                    if readingCount > 0 {
                        headerStatPill("\(readingCount) leyendo")
                    }
                    if finishedCount > 0 {
                        headerStatPill("\(finishedCount) \(finishedCount == 1 ? "terminado" : "terminados")")
                    }
                }
            }

            Spacer(minLength: 8)

            HStack(spacing: 6) {
                Button(isReordering ? "✓ Listo" : "⇄ Ordenar") {
                    isReordering.toggle()
                }
                .buttonStyle(isReordering ? .borderedProminent : .bordered)

                Button("+ Nuevo") {
#if os(iOS)
                    showingAddBook = true
#else
                    isReordering = false
#if os(Windows)
                    addingDraft = AddBookDraft()
#endif
                    activePopup = .addBook
#endif
                }
                .buttonStyle(.borderedProminent)

#if os(Windows)
                ForEach(PluginRegistry.shared.navigationItems(for: config)) { item in
                    Button(item.title) {
                        isReordering = false
                        activePopup = .plugin(item.id)
                    }
                    .buttonStyle(.bordered)
                }

                Button("⚙") {
                    isReordering = false
                    activePopup = .settings
                }
                .buttonStyle(.bordered)
#else
                ForEach(PluginRegistry.shared.navigationItems(for: config)) { item in
                    Button {
                        isReordering = false
                        activePopup = .plugin(item.id)
                    } label: {
                        Label(item.title, systemImage: item.systemImage)
                    }
                    .buttonStyle(.bordered)
                }

                Button {
                    isReordering = false
                    activePopup = .settings
                } label: {
                    Image(systemName: "gearshape")
                }
                .buttonStyle(.bordered)
#endif
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private func headerStatPill(_ text: String) -> some View {
        Text(text)
            .bookCaption(color: Color.bookInkDark.opacity(0.75))
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(Color.bookPaper)
            .cornerRadius(6)
    }

    private var reorderBanner: some View {
        HStack(spacing: 8) {
            Text("Arrastra cualquier libro para moverlo o intercambiarlo de hueco en la estantería.")
                .bookCaption(color: Color.bookInkDark.opacity(0.85))
            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Color.bookPaper)
        .cornerRadius(8)
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }

    private var popupWidth: Double {
        let maxAllowed = max(520.0, containerWidth - 32.0)
        return min(860.0, min(maxAllowed, max(640.0, (containerWidth * 0.86).rounded())))
    }

    private var popupHeight: Double {
        let maxAllowed = max(400.0, containerHeight - 32.0)
        return min(600.0, min(maxAllowed, max(440.0, (containerHeight * 0.88).rounded())))
    }

    @ViewBuilder
    private func popupContent(for popup: ActivePopup, width: Double, height: Double) -> some View {
        switch popup {
        case .book(let bookID):
            if let selectedBook = viewModel.book(id: bookID) {
#if os(Windows)
                BookDetailView(
                    book: Binding(
                        get: { viewModel.book(id: bookID) ?? selectedBook },
                        set: { viewModel.updateBook($0) }
                    ),
                    dueDate: Binding(
                        get: { dueDates.dueDate(for: bookID) },
                        set: { dueDates.setDueDate($0, for: bookID) }
                    ),
                    draft: editingDraft,
                    popupWidth: width,
                    popupHeight: height,
                    onDelete: {
                        closePopup()
                        viewModel.removeBook(id: bookID)
                    },
                    onDone: {
                        closePopup()
                    }
                )
#else
                BookDetailView(
                    book: Binding(
                        get: { viewModel.book(id: bookID) ?? selectedBook },
                        set: { viewModel.updateBook($0) }
                    ),
                    dueDate: Binding(
                        get: { dueDates.dueDate(for: bookID) },
                        set: { dueDates.setDueDate($0, for: bookID) }
                    ),
                    popupWidth: width,
                    popupHeight: height,
                    onDelete: {
                        closePopup()
                        viewModel.removeBook(id: bookID)
                    },
                    onDone: {
                        closePopup()
                    }
                )
#endif
            } else {
                VStack(spacing: 12) {
                    Text("Libro no encontrado")
                        .font(.headline)
                        .foregroundColor(.bookInkDark)
                    Button("Cerrar") {
                        closePopup()
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding(24)
                .background(Color.bookPaper)
                .cornerRadius(12)
            }

        case .addBook:
#if os(Windows)
            AddBookView(
                draft: addingDraft,
                popupWidth: width,
                popupHeight: height,
                onCreate: { newBook in
                    closePopup()
                    viewModel.addBook(newBook)
                },
                onCancel: {
                    closePopup()
                }
            )
#else
            AddBookView(
                popupWidth: width,
                popupHeight: height,
                onCreate: { newBook in
                    closePopup()
                    viewModel.addBook(newBook)
                },
                onCancel: {
                    closePopup()
                }
            )
#endif

        case .settings:
            SettingsView(
                popupWidth: width,
                popupHeight: height
            )

        case .plugin(let pluginID):
            if let item = PluginRegistry.shared.navigationItems(for: config).first(where: { $0.id == pluginID }) {
                pluginPopupCard(item: item, width: width, height: height)
            }
        }
    }

    @ViewBuilder
    private func pluginPopupCard(item: PluginNavigationItem, width: Double, height: Double) -> some View {
        let cardWidth = min(560.0, max(320.0, width - 48.0))
        let cardHeight = min(460.0, max(260.0, height - 48.0))

        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(item.title)
                    .font(.headline)
                    .foregroundColor(Color.bookInkDark)
                Spacer()
                Button("Cerrar") {
                    closePopup()
                }
                .buttonStyle(.bordered)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Color.bookPaper)

            item.makeView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .shelfFrame(width: cardWidth, height: cardHeight)
        .background(Color.bookPaper)
        .cornerRadius(12)
    }

    private func closePopup() {
#if os(Windows)
        editingDraft = nil
        addingDraft = nil
#endif
        activePopup = nil
    }

    private func updateSizeIfNeeded(width: Double, height: Double) {
        guard activePopup == nil else { return }
        let widthChanged = width > 100 && abs(width - containerWidth) >= 4.0
        let heightChanged = height > 100 && abs(height - containerHeight) >= 4.0
        guard widthChanged || heightChanged else { return }
        DispatchQueue.main.async {
            guard activePopup == nil else { return }
            if width > 100 && abs(width - containerWidth) >= 4.0 {
                containerWidth = width
            }
            if height > 100 && abs(height - containerHeight) >= 4.0 {
                containerHeight = height
            }
        }
    }
#endif

    private func updateWidthIfNeeded(_ measured: Double) {
        guard measured > 100, abs(measured - containerWidth) >= 2.0 else { return }
        DispatchQueue.main.async {
            if abs(measured - containerWidth) >= 2.0 {
                containerWidth = measured
            }
        }
    }
}
