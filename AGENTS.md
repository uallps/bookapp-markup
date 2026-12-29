# AGENTS.md

## Propósito y stack
BookApp 2026 es una app multiplataforma de gestión de libros con interfaz de estantería 2D (arquitectura de Líneas de Productos Software, UAL).
El mismo código en `BookApp/` compila en macOS/iOS (`BookApp.xcodeproj` con SwiftUI de Apple y SwiftData opcional, deployment target 26.0), Linux (SwiftPM + `SwiftOpenUI`/GTK4) y Windows (SwiftPM + `SwiftOpenUI`/Win32).
Usa `swift-tools-version: 6.2` (CI en Swift 6.3 / `macos-26`; verificado localmente en Swift 6.4) con modo de lenguaje Swift 5, `MainActor` por defecto y upcoming features (`MemberImportVisibility`, `NonisolatedNonsendingByDefault`, `InferIsolatedConformances`).
Variabilidad en compilación mediante traits SPM (`Progreso`, `Notas`, `Categorias`, `Valoraciones`, `Estadisticas`, `Comun`, `Premium`) y targets equivalentes en Xcode (`BookApp`, `BookApp Comun`, `BookApp Premium`, `BookApp Estadisticas`). Sin traits se compila el producto **Base** (solo Core).

## Comandos verificados
- **Dependencias:** `swift package resolve` (en Linux instalar antes `libgtk-4-dev` y `libfontconfig-dev`; en macOS usar `BookApp.xcodeproj`, sin SPM).
- **Compilar y typecheck (Windows/Linux):**
  - Base: `swift build --product BookApp`
  - Común (F1–F5): `swift build --product BookApp --traits Comun`
  - Premium (F1–F5 + originales): `swift build --product BookApp --traits Premium`
- **Compilar (macOS, igual que CI):**
  - `xcodebuild -project BookApp.xcodeproj -scheme "BookApp" -destination 'platform=macOS' build CODE_SIGNING_ALLOWED=NO`
  - Repetir con `-scheme "BookApp Comun"`, `"BookApp Premium"` y `"BookApp Estadisticas"`.
- **Ejecutar (Linux/Windows):** `swift run BookApp`, `swift run --traits Comun BookApp` o `swift run --traits Premium BookApp` (en macOS ejecutar siempre desde Xcode).
- **Tests (suite y test único):** aún no hay `.testTarget` en `Package.swift` ni target XCTest en Xcode (`swift test` falla sin targets; se añadirán en el futuro usando `MockStorageProvider` como base). CI ejecuta smoke tests de UI (`.github/scripts/windows-ui.ps1` y `bash .github/scripts/linux-ui.sh [Prioridades]`), actualmente pendientes de actualización. Si se añade un `.testTarget`, ejecutar un test único con `swift test --filter <NombreTest>`.
- **Linter / formateador:** sin configuración ni comprobación en CI (no hay `.swiftlint.yml` ni `.swift-format`).

## Mapa de arquitectura
- `BookApp/Application/`: entrada `@main` (`BookApp`), estado global persistido en `UserDefaults` (`AppConfig`) y estilos/colores centralizados (`Theme.swift`). Cambios visuales/paleta van en `Theme.swift`, no dispersos en vistas.
- `BookApp/Core/`: dominio base (`Book` solo con `id`, `title`, `author`, `coverColor`, `status`, `shelfRow`, `shelfCol`), `BookListViewModel` (cuadrícula fija `4×10`) y vistas de estantería/edición/arrastre. El código nuevo del núcleo vive aquí y **no** debe nombrar features concretas.
- `BookApp/Features/`: características modulares (`Notes` F2, `Statistics` F5 y `Settings` genérico que lista todos los plugins registrados). Cada nueva feature/plugin va en su subcarpeta aquí.
- `BookApp/Infrastructure/`: contratos y proveedores en `Persistence/` (`StorageProvider`, `StorageType`, JSON, SwiftData, Mock) y `Plugins/` (`FeaturePlugin`, `DataPlugin`, `ViewPlugin`, `PluginRegistry.shared`).
- `Compat/SwiftUI/`: shim solo para Linux/Windows que define el módulo `SwiftUI` reexportando `SwiftOpenUI`, `Foundation` y el backend (`BackendGTK4`/`BackendWin32`) más `App.main()`.

## Convenciones y restricciones
- **Imports explícitos (`MemberImportVisibility`):** importa explícitamente `Foundation`, `Observation`, `CoreGraphics` (`#if !canImport(SwiftOpenUI) && canImport(CoreGraphics)`) y `Darwin`/`Glibc`/`ucrt` donde se usen sus símbolos; no asumas imports transitivos.
- **Concurrencia:** `MainActor` es el aislamiento por defecto; evita añadir `@MainActor` redundante salvo en código `nonisolated`.
- **Divergencia Apple vs SwiftOpenUI:**
  - Ramifica con `#if canImport(SwiftOpenUI)` / `#if !canImport(SwiftOpenUI)` (no solo `#if os(...)`) cuando difiera la API (`Canvas` + `GraphicsContext` + `DragGesture` en Apple vs `Canvas(width:height:)` + `DrawingContext` + `.onDrag` en SwiftOpenUI).
  - Usa `.shelfFrame(width:height:)` para frames con `Double` (Apple usa `CGFloat`, SwiftOpenUI usa `Double`).
- **Reglas obligatorias para Win32 (`#if os(Windows)`):**
  - **Prohibido** enlazar `TextField` o arrastres de `Canvas` directamente a `@State`/`@Observable`: cada tecla o `WM_MOUSEMOVE` dispara `WM_SWIFTUI_REBUILD` y destruye controles/foco/`SetCapture`. Usa clases draft sin `@Observable` (`BookDetailDraft`, `AddBookDraft`, `WindowsDragState`) y confirma explícitamente.
  - Evita `NavigationStack` + `.toolbar` dentro de vistas reconstruibles en `BookListView` (gestiona cabecera `HStack` y detalle por estado local) y evita `Label(..., systemImage:)` en el sidebar.
  - Usa `Button("texto")` + `.buttonStyle(.plain)` para botones que deban heredar color de fondo sin caja gris nativa.
  - Los `.sheet` en Win32 tienen tamaño fijo de `400×300 pt` (~`384×255` útiles): diseña layouts compactos/horizontales.
- **Paridad multiplataforma:** es obligatoria la paridad **funcional** entre macOS/iOS, Linux y Windows, no la paridad visual/UI (se permiten adaptaciones o simplificaciones visuales por plataforma siempre que la funcionalidad sea equivalente).
- **Traits y puntos de extensión (`ViewPlugin`):**
  - Traits comunes: `Progreso` (F1), `Notas` (F2), `Categorias` (F3), `Valoraciones` (F4), `Estadisticas` (F5). Productos compuestos: `Comun` (`F1–F5`) y `Premium` (`Comun` + originales).
  - Puntos de extensión en `ViewPlugin` (todos con implementación por defecto): `navigationItems`, `libraryHeaderWidget()`, `matchesBookFilter(_:)`, `bookSpineBadge(for:)`, `bookDetailInlineSection(for:accentColor:)` y `bookDetailPages(for:accentColor:pageSize:)`.
  - `AppConfig` guarda automáticamente el estado on/off por `plugin.id` en `pluginStates` y `SettingsView` renderiza los toggles sin `#if`.
- **Desacoplamiento de plugins:** no metas datos de plugins dentro de `Book`. `BookListViewModel` nunca referencia plugins concretos; notifica borrados vía `PluginRegistry.shared` (`notifyBookWillBeDeleted` / `notifyBookDidDelete`).
- **Estado, persistencia y errores:**
  - Usa `@Observable` con `@ObservationIgnored` en servicios/flags internos (`isLoading` evita guardar durante `loadBooks()`).
  - Agrupa cambios en una copia local antes de reasignar el array (`books = updated`) para disparar un único `save()`.
  - En `AppConfig`, llama siempre a `defaults.synchronize()` tras guardar (requerido en Linux/Windows).
  - Errores de E/S en ViewModel/plugins se registran con `do/catch` + `print(...)` (no se propagan a la UI).
- **Git:** integración en `develop` vía PRs; mensajes estilo Conventional Commits (`feat:`, `fix:`, `fix(Win32):`, `style:`).

## Trampas conocidas (Gotchas)
- **Sincronización automática de Xcode:** `BookApp.xcodeproj` usa `PBXFileSystemSynchronizedRootGroup` sobre `BookApp/`. Cualquier `.swift` nuevo ahí compila automáticamente en `BookApp`, `BookApp Prioridades` y SPM; **no edites `project.pbxproj` a mano** para añadir ficheros.
- **Código exclusivo de Apple:** todo uso de `SwiftData` debe envolverse en `#if canImport(SwiftData)`. En macOS, `swift run` no lanza la app (imprime aviso); abre `BookApp.xcodeproj`.
- **Variabilidad duplicada:** añadir un nuevo flag de compilación exige actualizar tanto `traits:` en `Package.swift` como `SWIFT_ACTIVE_COMPILATION_CONDITIONS` en `BookApp.xcodeproj`.
- **Dependencia `SwiftOpenUI`:** `Package.swift` debe apuntar siempre al repositorio remoto `ualacg019/SwiftOpenUI.git` (`branch: "develop"`). Cualquier referencia local (`../openswiftui/...`) es residual de un error previo y está prohibido introducirla; revisa `git diff Package.resolved` antes de commitear tras `swift build`.
- **Canvas opaco en Win32:** `Canvas` borra el fondo de forma opaca en Windows; si añades overlays sobre vistas, redibuja fondo y elementos subyacentes (como hace `ShelfDragOverlayView`).
- **Scroll en Linux (GTK4):** aísla el contenido mutable dentro de una subvista hija del `ScrollView` (`ShelfGridContentView`) para no perder la posición del scroll al mutar estado.
- **UI tests de CI desactualizados:** `.github/scripts/windows-ui.ps1` y `linux-ui.sh` usan textos literales, clases Win32 (`SwiftUICustomButton`, `Edit`) y coordenadas anteriores a la estantería 2D, y se actualizarán más adelante. No fuerces la UI actual para encajar con esos selectores antiguos salvo que la tarea sea actualizar dichos scripts.
- **Estado persistido en disco:** `books.json` y `due-dates.json` se guardan en la carpeta `Documentos` del usuario (y ajustes en `UserDefaults` / `~/.config/BookApp.plist` en Linux). Limpia esos ficheros al depurar arranques en limpio.

## Divulgación progresiva
No existe carpeta `/docs`, `CONTRIBUTING.md` ni ADRs.
- Consulta [README.md](README.md) para el resumen de ejecución por plataforma, productos y almacenamiento.
- Consulta [.github/workflows/ci.yml](.github/workflows/ci.yml) y [.github/scripts/](.github/scripts/) antes de cambiar navegación, textos de botones o schemes/targets de compilación.
