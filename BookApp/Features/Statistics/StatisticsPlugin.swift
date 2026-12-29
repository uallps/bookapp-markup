#if Estadisticas
import SwiftUI

/// Plugin de estadísticas de lectura. Aporta la pantalla de estadísticas vía `ViewPlugin`
/// sin que el núcleo conozca la característica concreta.
final class StatisticsPlugin: ViewPlugin {
    let id = "f5-estadisticas"
    let name = "Estadísticas de lectura"
    let summary = "Muestra el total de libros y el desglose por estado de lectura."

    @MainActor
    var navigationItems: [PluginNavigationItem] {
        [
            PluginNavigationItem(
                id: "estadisticas",
                title: "Estadísticas",
                systemImage: "chart.bar",
                makeView: { AnyView(StatisticsView()) }
            )
        ]
    }
}
#endif
