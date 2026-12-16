import SwiftUI

/// Plugin que aporta una vista acoplable a un punto de extensión del núcleo
/// (por ejemplo, la página derecha del libro abierto) sin que el Core conozca la feature.
protocol ViewPlugin: FeaturePlugin {
    /// Vista para la página secundaria de detalle de un libro.
    /// Devuelve `nil` si el plugin está desactivado en tiempo de ejecución o no aplica.
    func bookDetailPageView(
        for book: Book,
        accentColor: Color,
        pageSize: (width: Double, height: Double)?,
        isEnabled: Bool
    ) -> AnyView?
}

