// swift-tools-version: 6.2
// Paquete para Linux y Windows. Compila la MISMA carpeta BookApp/ que usa Xcode
// (en Mac se abre BookApp.xcodeproj y se usa el SwiftUI de Apple).
import PackageDescription

#if os(Linux)
let backend: Target.Dependency = .product(name: "BackendGTK4", package: "SwiftOpenUI")
#elseif os(Windows)
let backend: Target.Dependency = .product(name: "BackendWin32", package: "SwiftOpenUI")
#else
let backend: Target.Dependency? = nil
#endif

let package = Package(
    name: "BookApp",
    // Productos de la línea: cada trait activo define una variable de compilación (#if <Trait>).
    // Sin traits se compila el producto Base (solo Core).
    // En Xcode, el mismo papel lo cumplen los targets «BookApp», «BookApp Comun» y «BookApp Premium».
    traits: [
        .trait(name: "Progreso", description: "F1: progreso de lectura (páginas y porcentaje)"),
        .trait(name: "Notas", description: "F2: notas y citas por libro"),
        .trait(name: "Categorias", description: "F3: categorías y filtrado de biblioteca"),
        .trait(name: "Valoraciones", description: "F4: valoraciones y reseñas"),
        .trait(name: "Estadisticas", description: "F5: estadísticas de lectura"),
        .trait(
            name: "Comun",
            description: "Producto Común: Core + las 5 features comunes (F1–F5)",
            enabledTraits: ["Progreso", "Notas", "Categorias", "Valoraciones", "Estadisticas"]
        ),
        .trait(
            name: "Premium",
            description: "Producto Premium: Core + F1–F5 + features originales del equipo",
            enabledTraits: ["Comun"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/ualacg019/SwiftOpenUI.git", branch: "develop"),
    ],
    targets: [
        // Sustituye al SwiftUI de Apple: `import SwiftUI` trae SwiftOpenUI y su backend.
        .target(
            name: "SwiftUI",
            dependencies: [.product(name: "SwiftOpenUI", package: "SwiftOpenUI")] + [backend].compactMap { $0 },
            path: "Compat/SwiftUI"
        ),
        // Mismos ajustes de Swift que el proyecto de Xcode.
        .executableTarget(
            name: "BookApp",
            dependencies: ["SwiftUI"],
            path: "BookApp",
            exclude: ["Assets.xcassets"],
            swiftSettings: [
                .swiftLanguageMode(.v5),
                .defaultIsolation(MainActor.self),
                .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
                .enableUpcomingFeature("InferIsolatedConformances"),
                .enableUpcomingFeature("MemberImportVisibility"),
            ]
        ),
    ]
)
