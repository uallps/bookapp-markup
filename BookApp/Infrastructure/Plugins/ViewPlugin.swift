import Foundation
import SwiftUI

/// Sección o pantalla principal que un plugin de vista aporta a la navegación de la app
/// (pestaña en iOS, opción en la cabecera / popup en macOS, Linux y Windows).
struct PluginNavigationItem: Identifiable {
    let id: String
    let title: String
    let systemImage: String
    let makeView: () -> AnyView
}

/// Página o pestaña adicional que un plugin aporta en la página derecha de `BookDetailView`.
struct PluginDetailPage: Identifiable {
    let id: String
    let title: String
    let makeView: () -> AnyView
}

/// Sección compacta que un plugin aporta dentro de la página izquierda de `BookDetailView`.
struct PluginDetailSection: Identifiable {
    let id: String
    let makeView: () -> AnyView
}

/// Widget o barra opcional que un plugin inyecta bajo la cabecera de `BookListView` (p. ej. filtros).
struct PluginLibraryWidget: Identifiable {
    let id: String
    let makeView: () -> AnyView
}

/// Pequeña insignia opcional que un plugin muestra sobre el lomo de un libro en `BookRowView`.
struct PluginSpineBadge: Identifiable {
    let id: String
    let makeView: () -> AnyView
}

/// Descriptor genérico usado por `SettingsView` para activar/desactivar plugins sin `#if`.
struct PluginSettingDescriptor: Identifiable {
    let id: String
    let title: String
    let subtitle: String
}

/// Plugin que aporta vistas y filtros en puntos de extensión del núcleo
/// sin que el Core nombre ninguna feature concreta.
protocol ViewPlugin: FeaturePlugin {
    /// Indica si el plugin debe mostrarse según los ajustes actuales.
    @MainActor
    func isEnabled(in config: AppConfig) -> Bool

    /// Pantallas principales que el plugin inyecta en la navegación de la app.
    @MainActor
    var navigationItems: [PluginNavigationItem] { get }

    /// Widget opcional debajo de la cabecera de la biblioteca (por ejemplo, filtros).
    @MainActor
    func libraryHeaderWidget() -> PluginLibraryWidget?

    /// Permite a un plugin filtrar qué libros se muestran en la estantería.
    @MainActor
    func matchesBookFilter(_ book: Book) -> Bool

    /// Insignia opcional mostrada en el lomo de un libro.
    @MainActor
    func bookSpineBadge(for book: Book) -> PluginSpineBadge?

    /// Sección compacta opcional dentro de la ficha izquierda de `BookDetailView`.
    @MainActor
    func bookDetailInlineSection(for book: Book, accentColor: Color) -> PluginDetailSection?

    /// Páginas/pestañas que el plugin aporta a la página derecha de `BookDetailView`.
    @MainActor
    func bookDetailPages(
        for book: Book,
        accentColor: Color,
        pageSize: (width: Double, height: Double)?
    ) -> [PluginDetailPage]
}

extension ViewPlugin {
    @MainActor
    func isEnabled(in config: AppConfig) -> Bool {
        config.isPluginEnabled(id)
    }

    @MainActor
    var navigationItems: [PluginNavigationItem] { [] }

    @MainActor
    func libraryHeaderWidget() -> PluginLibraryWidget? { nil }

    @MainActor
    func matchesBookFilter(_ book: Book) -> Bool { true }

    @MainActor
    func bookSpineBadge(for book: Book) -> PluginSpineBadge? { nil }

    @MainActor
    func bookDetailInlineSection(for book: Book, accentColor: Color) -> PluginDetailSection? { nil }

    @MainActor
    func bookDetailPages(
        for book: Book,
        accentColor: Color,
        pageSize: (width: Double, height: Double)?
    ) -> [PluginDetailPage] {
        []
    }
}
