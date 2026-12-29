import Foundation
import SwiftUI

@main
struct BookApp: App {
    /// Una sola configuración para toda la app: la comparten Libros, Ajustes y los plugins.
    @State private var config: AppConfig
    @State private var dueDates: DueDatePlugin
    @State private var bookListViewModel: BookListViewModel
#if Notas
    @State private var notesPlugin: NotesPlugin
#endif
#if Estadisticas
    private let statisticsPlugin = StatisticsPlugin()
#endif

    /// Los plugins se crean y se registran una sola vez, al arrancar la app.
    init() {
        let config = AppConfig()
        let dueDates = DueDatePlugin()
        PluginRegistry.shared.register(dueDates)
#if Notas
        let notes = NotesPlugin()
        PluginRegistry.shared.register(notes)
        _notesPlugin = State(wrappedValue: notes)
#endif
#if Estadisticas
        PluginRegistry.shared.register(statisticsPlugin)
#endif
        _config = State(wrappedValue: config)
        _dueDates = State(wrappedValue: dueDates)
        _bookListViewModel = State(wrappedValue: BookListViewModel(storageProvider: config.storageType.makeProvider()))
    }

    var body: some Scene {
        let pluginItems = PluginRegistry.shared.navigationItems(for: config)

        WindowGroup {
#if os(iOS)
            TabView {
                BookListView()
                    .id(config.storageType)
                    .tabItem { Label("Libros", systemImage: "books.vertical") }
                ForEach(pluginItems) { item in
                    item.makeView()
                        .tabItem { Label(item.title, systemImage: item.systemImage) }
                }
                SettingsView()
                    .tabItem { Label("Ajustes", systemImage: "gearshape") }
            }
            .environment(config)
            .environment(dueDates)
            .environment(bookListViewModel)
            .onChange(of: config.storageType) { _, newType in
                bookListViewModel = BookListViewModel(storageProvider: newType.makeProvider())
            }
#else
            BookListView()
                .id(config.storageType)
                .environment(config)
                .environment(dueDates)
                .environment(bookListViewModel)
                .onChange(of: config.storageType) { _, newType in
                    bookListViewModel = BookListViewModel(storageProvider: newType.makeProvider())
                }
#endif
        }
    }
}
