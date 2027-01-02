import SwiftUI
#if !canImport(SwiftOpenUI) && canImport(CoreGraphics)
import CoreGraphics
#endif

// El tema de la app: estilo moderno, limpio y minimalista.
// Para cambiar el aspecto se toca este fichero, no las vistas.

extension Color {
    /// Color de acento principal de BookApp (azul cobalto moderno).
    static let bookAccent = Color(red: 0.22, green: 0.45, blue: 0.92)
    /// Colores por defecto de las baldas y el fondo minimalista.
    static let shelfWood = Color(red: 0.84, green: 0.85, blue: 0.89)
    static let shelfBackground = Color(red: 0.96, green: 0.96, blue: 0.98)
    /// Texto blanco limpio sobre los lomos.
    static let bookInk = Color.white
    /// Papel marfil cálido para las páginas del libro abierto.
    static let bookPaper = Color(red: 0.98, green: 0.96, blue: 0.91)
    /// Tono secundario del papel para tarjetas y bordes de hojas apiladas.
    static let bookPaperEdge = Color(red: 0.91, green: 0.87, blue: 0.79)
    /// Líneas tenues de libreta en la página de notas.
    static let bookPaperRule = Color(red: 0.85, green: 0.81, blue: 0.73)
    /// Sombra cálida para el pliegue central (gutter) del libro.
    static let bookGutterShadow = Color(red: 0.22, green: 0.17, blue: 0.12)
    /// Tinta oscura cálida para texto sobre papel.
    static let bookInkDark = Color(red: 0.18, green: 0.16, blue: 0.14)
    /// Dorado cálido para las estrellas de valoración.
    static let bookStar = Color(red: 0.93, green: 0.67, blue: 0.16)
    /// Cubierta pizarra editorial para el libro de Ajustes.
    static let settingsCoverRGB: (r: Double, g: Double, b: Double) = (0.24, 0.27, 0.34)
    static let settingsCoverDarkRGB: (r: Double, g: Double, b: Double) = (0.17, 0.19, 0.25)
    static let settingsCover = Color(
        red: settingsCoverRGB.r,
        green: settingsCoverRGB.g,
        blue: settingsCoverRGB.b
    )
}

/// Estilo del texto secundario de las filas y tarjetas.
struct CaptionStyle: ViewModifier {
    var color: Color = .secondary

    func body(content: Content) -> some View {
        content
            .font(.caption)
            .foregroundColor(color)
    }
}

extension View {
    /// Aplica el estilo de texto secundario: `Text("…").bookCaption()`,
    /// o con otro color: `.bookCaption(color: .red)`.
    func bookCaption(color: Color = .secondary) -> some View {
        modifier(CaptionStyle(color: color))
    }

    /// Frame con dimensiones en `Double` compatible tanto con SwiftUI de Apple (`CGFloat`) como con SwiftOpenUI (`Double`).
    func shelfFrame(width: Double, height: Double) -> some View {
#if !canImport(SwiftOpenUI)
        self.frame(width: CGFloat(width), height: CGFloat(height))
#else
        self.frame(width: width, height: height)
#endif
    }

    /// Alterna entre `.borderedProminent` y `.bordered` evitando el operador ternario,
    /// ya que en SwiftUI de Apple son tipos concretos distintos.
    @ViewBuilder
    func selectableButtonStyle(_ isSelected: Bool) -> some View {
        if isSelected {
            self.buttonStyle(.borderedProminent)
        } else {
            self.buttonStyle(.bordered)
        }
    }
}

extension AppConfig {
    /// Color principal de las baldas configurado por el usuario.
    var shelfWoodColor: Color {
        Color(red: shelfWoodRed, green: shelfWoodGreen, blue: shelfWoodBlue)
    }

    /// Color principal del fondo de la estantería configurado por el usuario.
    var shelfBackgroundColor: Color {
        Color(red: shelfBgRed, green: shelfBgGreen, blue: shelfBgBlue)
    }

    /// Color de tinta con alto contraste frente al fondo de la estantería (claro u oscuro).
    var shelfHeaderInkColor: Color {
        let luminance = 0.2126 * shelfBgRed + 0.7152 * shelfBgGreen + 0.0722 * shelfBgBlue
        return luminance < 0.45 ? .white : .bookInkDark
    }
}

extension BookColor {
    /// Paleta moderna y equilibrada para los libros.
    var color: Color {
        let c = rgb
        return Color(red: c.r, green: c.g, blue: c.b)
    }

    /// Componentes RGB (0...1) oscurecidos para marcos, tapas y relieves del libro.
    var darkRGB: (r: Double, g: Double, b: Double) {
        let c = rgb
        return (c.r * 0.72, c.g * 0.72, c.b * 0.72)
    }

    /// Componentes RGB (0...1) compartidos entre el lomo y el Canvas de arrastre.
    var rgb: (r: Double, g: Double, b: Double) {
        switch self {
        case .blue:   return (0.22, 0.45, 0.92) // Cobalto moderno
        case .red:    return (0.90, 0.28, 0.34) // Coral carmesí
        case .green:  return (0.14, 0.68, 0.50) // Esmeralda
        case .orange: return (0.95, 0.55, 0.18) // Ámbar cálido
        case .purple: return (0.52, 0.34, 0.88) // Violeta vivo
        }
    }
}
