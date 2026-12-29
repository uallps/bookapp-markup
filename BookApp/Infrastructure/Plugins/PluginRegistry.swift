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

    /// Descriptores de todos los plugins registrados para renderizar Ajustes de forma genérica.
    var settingDescriptors: [PluginSettingDescriptor] {
        plugins.map {
            PluginSettingDescriptor(id: $0.id, title: $0.name, subtitle: $0.summary)
        }
    }

    /// Pantallas principales aportadas por los plugins de vista activos para la configuración actual.
    @MainActor
    func navigationItems(for config: AppConfig) -> [PluginNavigationItem] {
        viewPlugins
            .filter { $0.isEnabled(in: config) }
            .flatMap(\.navigationItems)
    }

    /// Widgets opcionales para la barra superior de la biblioteca.
    @MainActor
    func libraryHeaderWidgets(for config: AppConfig) -> [PluginLibraryWidget] {
        viewPlugins
            .filter { $0.isEnabled(in: config) }
            .compactMap { $0.libraryHeaderWidget() }
    }

    /// Filtra la biblioteca usando las reglas de todos los plugins activos.
    @MainActor
    func filterBooks(_ books: [Book], config: AppConfig) -> [Book] {
        let activePlugins = viewPlugins.filter { $0.isEnabled(in: config) }
        guard !activePlugins.isEmpty else { return books }
        return books.filter { book in
            activePlugins.allSatisfy { $0.matchesBookFilter(book) }
        }
    }

    /// Insignias aportadas por los plugins activos para el lomo de un libro.
    @MainActor
    func bookSpineBadges(for book: Book, config: AppConfig) -> [PluginSpineBadge] {
        viewPlugins
            .filter { $0.isEnabled(in: config) }
            .compactMap { $0.bookSpineBadge(for: book) }
    }

    /// Secciones compactas aportadas por los plugins activos para la ficha izquierda del libro.
    @MainActor
    func bookDetailInlineSections(
        for book: Book,
        accentColor: Color,
        config: AppConfig
    ) -> [PluginDetailSection] {
        viewPlugins
            .filter { $0.isEnabled(in: config) }
            .compactMap { $0.bookDetailInlineSection(for: book, accentColor: accentColor) }
    }

    /// Todas las páginas/pestañas aportadas por los plugins activos para la página derecha del libro.
    @MainActor
    func bookDetailPages(
        for book: Book,
        accentColor: Color,
        pageSize: (width: Double, height: Double)? = nil,
        config: AppConfig
    ) -> [PluginDetailPage] {
        viewPlugins
            .filter { $0.isEnabled(in: config) }
            .flatMap {
                $0.bookDetailPages(
                    for: book,
                    accentColor: accentColor,
                    pageSize: pageSize
                )
            }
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
