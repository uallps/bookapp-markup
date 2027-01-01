import Foundation
import SwiftUI

@main
struct BookApp: App {
    /// Una sola configuración para toda la app: la comparten Libros, Ajustes y los plugins.
    @State private var config: AppConfig
    @State private var bookListViewModel: BookListViewModel
#if Notas
    @State private var notesPlugin: NotesPlugin
#endif
#if Valoraciones
    @State private var reviewsPlugin: ReviewsPlugin
#endif
#if Estadisticas
    private let statisticsPlugin = StatisticsPlugin()
#endif

    /// Los plugins se crean y se registran una sola vez, al arrancar la app.
    /// En el producto Base (sin traits) no se registra ningún plugin.
    init() {
        let config = AppConfig()
#if Notas
        let notes = NotesPlugin()
        PluginRegistry.shared.register(notes)
        _notesPlugin = State(wrappedValue: notes)
#endif
#if Valoraciones
        let reviews = ReviewsPlugin()
        PluginRegistry.shared.register(reviews)
        _reviewsPlugin = State(wrappedValue: reviews)
#endif
#if Estadisticas
        PluginRegistry.shared.register(statisticsPlugin)
#endif
        _config = State(wrappedValue: config)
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
            .environment(bookListViewModel)
            .onChange(of: config.storageType) { _, newType in
                bookListViewModel = BookListViewModel(storageProvider: newType.makeProvider())
            }
#else
            BookListView()
                .id(config.storageType)
                .environment(config)
                .environment(bookListViewModel)
                .onChange(of: config.storageType) { _, newType in
                    bookListViewModel = BookListViewModel(storageProvider: newType.makeProvider())
                }
#endif
        }
    }
}
