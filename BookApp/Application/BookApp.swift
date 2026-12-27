import Foundation
import SwiftUI

@main
struct BookApp: App {
    /// Una sola configuración para toda la app: la comparten Libros, Ajustes y los plugins.
    @State private var config: AppConfig
    @State private var selection: String? = "libros"
    @State private var dueDates: DueDatePlugin
    @State private var bookListViewModel: BookListViewModel
#if Estadisticas
    private let statisticsPlugin = StatisticsPlugin()
#endif

    /// Los plugins se crean y se registran una sola vez, al arrancar la app.
    init() {
        let config = AppConfig()
        let dueDates = DueDatePlugin()
        PluginRegistry.shared.register(dueDates)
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
                    // Las pestañas conservan su estado: al cambiar de almacenamiento se rehace la lista.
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
            NavigationSplitView {
#if os(Windows)
                List(selection: $selection) {
                    NavigationLink(selection == "libros" ? "▸ Libros" : "  Libros", value: "libros")
                    ForEach(pluginItems) { item in
                        NavigationLink(selection == item.id ? "▸ \(item.title)" : "  \(item.title)", value: item.id)
                    }
                    NavigationLink(selection == "ajustes" ? "▸ Ajustes" : "  Ajustes", value: "ajustes")
                }
#else
                List(selection: $selection) {
                    NavigationLink(value: "libros") {
                        Label("Libros", systemImage: "books.vertical")
                    }
                    ForEach(pluginItems) { item in
                        NavigationLink(value: item.id) {
                            Label(item.title, systemImage: item.systemImage)
                        }
                    }
                    NavigationLink(value: "ajustes") {
                        Label("Ajustes", systemImage: "gearshape")
                    }
                }
#endif
            } detail: {
                switch selection {
                case "libros":
                    BookListView()
                case "ajustes":
                    SettingsView()
                default:
                    if let item = pluginItems.first(where: { $0.id == selection }) {
                        item.makeView()
                    } else {
                        Text("Elige una opción")
                    }
                }
            }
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
