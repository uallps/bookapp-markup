/// Lo que tiene todo plugin: una característica que se añade a la app sin que el
/// núcleo (modelo, ViewModel y vistas de la lista) sepa cuál es.
protocol FeaturePlugin: AnyObject {
    /// Identificador estable del plugin (usado para persistir su estado en `AppConfig`).
    var id: String { get }
    /// Nombre del plugin, para los mensajes y la pantalla de Ajustes.
    var name: String { get }
    /// Descripción breve mostrada en la pantalla de Ajustes.
    var summary: String { get }
}

extension FeaturePlugin {
    var id: String { name }
    var summary: String { "" }
}
