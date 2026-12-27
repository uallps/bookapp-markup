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
        Form {
            Section(header: Text("Resumen")) {
                statRow(title: "Total de libros", count: current.total)
            }

            Section(header: Text("Por estado")) {
                statRow(title: ReadingStatus.pending.rawValue, count: current.pending)
                statRow(title: ReadingStatus.reading.rawValue, count: current.reading)
                statRow(title: ReadingStatus.completed.rawValue, count: current.completed)
            }
        }
        .navigationTitle("Estadísticas")
    }

    private func statRow(title: String, count: Int) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text("\(count)")
                .font(.headline)
        }
    }
}
#endif
