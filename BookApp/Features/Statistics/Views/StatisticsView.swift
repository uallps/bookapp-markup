#if Estadisticas
import SwiftUI

/// Pantalla de estadísticas de lectura: muestra el total de libros y el desglose
/// por estado (`Pendiente`, `Leyendo`, `Terminado`), actualizado en tiempo real.
struct StatisticsView: View {
    @Environment(BookListViewModel.self) private var viewModel

    private var stats: ReadingStatistics {
        ReadingStatistics(books: viewModel.books)
    }

    var body: some View {
        let current = stats
#if os(iOS)
        Form {
            Section(header: Text("Resumen")) {
                statRow(title: "Total de libros", count: current.total)
            }

            Section(header: Text("Por estado")) {
                statRow(title: ReadingStatus.pending.rawValue, count: current.pending)
                statRow(title: ReadingStatus.reading.rawValue, count: current.reading)
                statRow(title: ReadingStatus.finished.rawValue, count: current.finished)
            }
        }
        .navigationTitle("Estadísticas")
#else
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Resumen")
                    .bookCaption(color: Color.bookInkDark.opacity(0.65))
                statRow(title: "Total de libros", count: current.total)
            }
            .padding(12)
            .background(Color.bookPaperEdge.opacity(0.45))
            .cornerRadius(8)

            VStack(alignment: .leading, spacing: 8) {
                Text("Por estado")
                    .bookCaption(color: Color.bookInkDark.opacity(0.65))
                statRow(title: ReadingStatus.pending.rawValue, count: current.pending)
                statRow(title: ReadingStatus.reading.rawValue, count: current.reading)
                statRow(title: ReadingStatus.finished.rawValue, count: current.finished)
            }
            .padding(12)
            .background(Color.bookPaperEdge.opacity(0.45))
            .cornerRadius(8)

            Spacer()
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color.bookPaper)
#endif
    }

    private func statRow(title: String, count: Int) -> some View {
        HStack {
            Text(title)
                .foregroundColor(Color.bookInkDark)
            Spacer()
            Text("\(count)")
                .font(.headline)
                .foregroundColor(Color.bookInkDark)
        }
    }
}
#endif
