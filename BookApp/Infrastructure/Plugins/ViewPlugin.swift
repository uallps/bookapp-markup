import SwiftUI

/// Sección o pantalla principal que un plugin de vista aporta a la navegación de la app
/// (pestaña en iOS, opción de la barra lateral en macOS, Linux y Windows).
struct PluginNavigationItem: Identifiable {
    let id: String
    let title: String
    let systemImage: String
    let makeView: () -> AnyView
}

/// Plugin que aporta pantallas a la interfaz sin que el núcleo conozca qué plugin concreto es.
protocol ViewPlugin: FeaturePlugin {
    /// Indica si el plugin debe mostrarse según los ajustes actuales.
    @MainActor
    func isEnabled(in config: AppConfig) -> Bool

    /// Pantallas principales que el plugin inyecta en la navegación de la app.
    @MainActor
    var navigationItems: [PluginNavigationItem] { get }
}

extension ViewPlugin {
    @MainActor
    func isEnabled(in config: AppConfig) -> Bool { true }
}
