import Foundation
import SwiftUI

@main
struct BookApp: App {
    /// Una sola configuración para toda la app: la comparten Libros y Ajustes.
    @State private var config = AppConfig()
#if os(iOS)
    @State private var selection: String? = "libros"
#endif
    @State private var dueDates: DueDatePlugin
#if Notas
    @State private var notesPlugin: NotesPlugin
#endif

    /// Los plugins se crean y se registran una sola vez, al arrancar la app.
    init() {
        let dueDates = DueDatePlugin()
        PluginRegistry.shared.register(dueDates)
        _dueDates = State(wrappedValue: dueDates)
#if Notas
        let notes = NotesPlugin()
        PluginRegistry.shared.register(notes)
        _notesPlugin = State(wrappedValue: notes)
#endif
    }

    var body: some Scene {
        WindowGroup {
#if os(iOS)
            TabView {
                BookListView(storageProvider: config.storageType.makeProvider())
                    // Las pestañas conservan su estado: al cambiar de almacenamiento se rehace la lista.
                    .id(config.storageType)
                    .tabItem { Label("Libros", systemImage: "books.vertical") }
                SettingsView()
                    .tabItem { Label("Ajustes", systemImage: "gearshape") }
            }
            .environment(config)
            .environment(dueDates)
#else
            BookListView(storageProvider: config.storageType.makeProvider())
                .id(config.storageType)
                .environment(config)
                .environment(dueDates)
#endif
        }
    }
}
