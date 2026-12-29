#if Estadisticas
import SwiftUI

/// Plugin de estadísticas de lectura. Aporta la pantalla de estadísticas vía `ViewPlugin`
/// sin que el núcleo conozca la característica concreta.
final class StatisticsPlugin: ViewPlugin {
    let name = "Estadísticas de lectura"

    @MainActor
    func isEnabled(in config: AppConfig) -> Bool {
        config.showStatistics
    }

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
