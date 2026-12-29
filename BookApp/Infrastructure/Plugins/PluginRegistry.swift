import Foundation
import SwiftUI

/// Registro de plugins. El núcleo habla con el registro, nunca con un plugin concreto.
final class PluginRegistry {
    /// Un único registro para toda la app (patrón Singleton).
    static let shared = PluginRegistry()

    /// Los plugins registrados, en el orden en que se registraron.
    private(set) var plugins: [FeaturePlugin] = []

    private init() {}

    /// Añade un plugin. Registrar dos veces el mismo no hace nada.
    func register(_ plugin: FeaturePlugin) {
        guard !plugins.contains(where: { $0 === plugin }) else { return }
        plugins.append(plugin)
        print("Plugin registrado: \(plugin.name)")
    }

    /// Los plugins que quieren saber cuándo se borra un libro.
    private var dataPlugins: [DataPlugin] {
        plugins.compactMap { $0 as? DataPlugin }
    }

    /// Los plugins que aportan vistas en puntos de extensión del núcleo.
    private var viewPlugins: [ViewPlugin] {
        plugins.compactMap { $0 as? ViewPlugin }
    }

    /// Pantallas principales aportadas por los plugins de vista activos para la configuración actual.
    @MainActor
    func navigationItems(for config: AppConfig) -> [PluginNavigationItem] {
        viewPlugins
            .filter { $0.isEnabled(in: config) }
            .flatMap(\.navigationItems)
    }

    /// Devuelve la primera vista aportada por los plugins para el detalle de un libro.
    func bookDetailPageView(
        for book: Book,
        accentColor: Color,
        pageSize: (width: Double, height: Double)? = nil,
        isEnabled: Bool
    ) -> AnyView? {
        for plugin in viewPlugins {
            if let view = plugin.bookDetailPageView(
                for: book,
                accentColor: accentColor,
                pageSize: pageSize,
                isEnabled: isEnabled
            ) {
                return view
            }
        }
        return nil
    }

    /// Avisa a los plugins de datos de que un libro se va a borrar.
    func notifyBookWillBeDeleted(_ book: Book) {
        for plugin in dataPlugins {
            plugin.willDeleteBook(book)
        }
    }

    /// Avisa a los plugins de datos de que un libro se ha borrado.
    func notifyBookDidDelete(id: UUID) {
        for plugin in dataPlugins {
            plugin.didDeleteBook(id: id)
        }
    }
}
