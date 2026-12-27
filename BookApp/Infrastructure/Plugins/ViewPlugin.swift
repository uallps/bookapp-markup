import SwiftUI

/// Sección o pantalla principal que un plugin de vista aporta a la navegación de la app
/// (pestaña en iOS, opción en la cabecera / popup en macOS, Linux y Windows).
struct PluginNavigationItem: Identifiable {
    let id: String
    let title: String
    let systemImage: String
    let makeView: () -> AnyView
}

/// Plugin que aporta vistas en puntos de extensión del núcleo
/// (pantallas principales o páginas de detalle de un libro) sin que el Core conozca la feature.
protocol ViewPlugin: FeaturePlugin {
    /// Indica si el plugin debe mostrarse según los ajustes actuales.
    @MainActor
    func isEnabled(in config: AppConfig) -> Bool

    /// Pantallas principales que el plugin inyecta en la navegación de la app.
    @MainActor
    var navigationItems: [PluginNavigationItem] { get }

    /// Vista para la página secundaria de detalle de un libro.
    /// Devuelve `nil` si el plugin está desactivado en tiempo de ejecución o no aplica.
    func bookDetailPageView(
        for book: Book,
        accentColor: Color,
        pageSize: (width: Double, height: Double)?,
        isEnabled: Bool
    ) -> AnyView?
}

extension ViewPlugin {
    @MainActor
    func isEnabled(in config: AppConfig) -> Bool { true }

    @MainActor
    var navigationItems: [PluginNavigationItem] { [] }

    func bookDetailPageView(
        for book: Book,
        accentColor: Color,
        pageSize: (width: Double, height: Double)?,
        isEnabled: Bool
    ) -> AnyView? {
        nil
    }
}
