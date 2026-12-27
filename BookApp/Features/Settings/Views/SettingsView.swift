import SwiftUI

private enum ColorPickerTarget: String, Identifiable {
    case shelfWood
    case shelfBackground

    var id: String { rawValue }
}

private struct ShelfThemePreset: Identifiable {
    let id: String
    let name: String
    let wood: (r: Double, g: Double, b: Double)
    let bg: (r: Double, g: Double, b: Double)
}

private let shelfThemePresets: [ShelfThemePreset] = [
    ShelfThemePreset(id: "minimal", name: "Minimalista", wood: AppConfig.defaultShelfWoodRGB, bg: AppConfig.defaultShelfBgRGB),
    ShelfThemePreset(id: "nogal", name: "Nogal", wood: (0.48, 0.34, 0.22), bg: (0.95, 0.92, 0.86)),
    ShelfThemePreset(id: "noche", name: "Noche", wood: (0.24, 0.27, 0.34), bg: (0.14, 0.16, 0.21)),
    ShelfThemePreset(id: "roble", name: "Roble", wood: (0.74, 0.60, 0.43), bg: (0.97, 0.95, 0.90)),
]

/// Pantalla de Ajustes: en escritorio se abre con animación 3D como un libro a doble página
/// (preferencias en la página izquierda y taller de estantería en vivo en la derecha).
struct SettingsView: View {
    var popupWidth: Double? = nil
    var popupHeight: Double? = nil
    @Environment(AppConfig.self) private var config
    @State private var activeColorPicker: ColorPickerTarget?
#if !os(iOS)
    @State private var hasOpened = false
#endif

    var body: some View {
        @Bindable var config = config
#if os(iOS)
        iosForm(config: config)
            .navigationTitle("Ajustes")
            .sheet(item: $activeColorPicker) { target in
                colorPickerSheet(for: target)
            }
#else
        Group {
            if !hasOpened {
                BookOpeningAnimationView(
                    subtitle: "Abriendo Ajustes…",
                    coverRGB: Color.settingsCoverRGB,
                    darkCoverRGB: Color.settingsCoverDarkRGB,
                    ribbonColor: .bookAccent,
                    spineThicknessFactor: 0.80,
                    emblem: .settings,
                    canvasWidth: min(500.0, max(320.0, (popupWidth ?? 540.0) - 40.0)),
                    canvasHeight: min(320.0, max(240.0, (popupHeight ?? 400.0) - 80.0))
                ) {
                    hasOpened = true
                }
            } else {
                ZStack(alignment: .center) {
                    openSettingsSpread(config: config)

                    if let target = activeColorPicker {
                        ZStack(alignment: .center) {
                            VStack(spacing: 0) {
                                Color.black
                            }
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .opacity(0.35)
                            .cornerRadius(12)
                            .onTapGesture {
                                activeColorPicker = nil
                            }

                            colorPickerSheet(for: target)
                                .background(Color.bookPaper)
                                .cornerRadius(12)
                        }
                        .shelfFrame(width: popupWidth ?? 760.0, height: popupHeight ?? 520.0)
                    }
                }
                .cornerRadius(12)
            }
        }
#endif
    }

#if os(iOS)
    @ViewBuilder
    private func iosForm(config: AppConfig) -> some View {
        @Bindable var config = config
        Form {
            Section(header: Text("Características")) {
                Toggle("Mostrar fechas de vencimiento", isOn: $config.showDueDates)
#if Prioridades
                Toggle("Mostrar prioridades", isOn: $config.showPriorities)
#endif
#if Estadisticas
                Toggle("Mostrar estadísticas", isOn: $config.showStatistics)
#endif
#if Notas
                Toggle("Mostrar notas y citas", isOn: $config.showNotes)
#endif
            }

            Section(header: Text("Apariencia de la estantería")) {
                colorPickerRow(
                    title: "Color de las estanterías",
                    color: config.shelfWoodColor,
                    rgb: (config.shelfWoodRed, config.shelfWoodGreen, config.shelfWoodBlue)
                ) {
                    activeColorPicker = .shelfWood
                }

                colorPickerRow(
                    title: "Color del fondo",
                    color: config.shelfBackgroundColor,
                    rgb: (config.shelfBgRed, config.shelfBgGreen, config.shelfBgBlue)
                ) {
                    activeColorPicker = .shelfBackground
                }

                shelfLivePreview

                Button("Restaurar colores por defecto") {
                    config.resetShelfColors()
                }
            }

#if canImport(SwiftData)
            Section(header: Text("Almacenamiento")) {
                Picker("Guardar los libros en", selection: $config.storageType) {
                    ForEach(StorageType.allCases) { type in
                        Text(type.rawValue).tag(type)
                    }
                }
            }
#endif
        }
    }
#else
    private func openSettingsSpread(config: AppConfig) -> some View {
        @Bindable var config = config
        let totalW = popupWidth ?? 760.0
        let totalH = popupHeight ?? 520.0
        let innerH = max(300.0, totalH - 16.0)
        let pageW = max(240.0, ((totalW - 16.0 - 10.0) / 2.0).rounded(.down))

        return HStack(alignment: .top, spacing: 0) {
            // Página izquierda: Preferencias y Almacenamiento
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    leftPageHeader

                    Rectangle()
                        .fill(Color.bookPaperRule.opacity(0.8))
                        .frame(height: 1)

                    Text("CARACTERÍSTICAS")
                        .bookCaption(color: Color.bookInkDark.opacity(0.6))

                    VStack(alignment: .leading, spacing: 10) {
                        preferenceCard(
                            title: "Mostrar fechas de vencimiento",
                            subtitle: "Muestra la fecha límite directamente sobre el lomo de cada libro.",
                            isOn: $config.showDueDates
                        )

#if Prioridades
                        preferenceCard(
                            title: "Mostrar prioridades",
                            subtitle: "Añade la etiqueta de prioridad en los lomos y en la ficha del libro.",
                            isOn: $config.showPriorities
                        )
#endif
#if Estadisticas
                        preferenceCard(
                            title: "Mostrar estadísticas",
                            subtitle: "Muestra el resumen de libros totales y por estado de lectura.",
                            isOn: $config.showStatistics
                        )
#endif
#if Notas
                        preferenceCard(
                            title: "Mostrar notas y citas",
                            subtitle: "Habilita el cuaderno de notas y citas en la página derecha de cada libro.",
                            isOn: $config.showNotes
                        )
#endif
                    }

#if canImport(SwiftData)
                    Text("ALMACENAMIENTO")
                        .bookCaption(color: Color.bookInkDark.opacity(0.6))

                    VStack(alignment: .leading, spacing: 6) {
                        Picker("Guardar los libros en", selection: $config.storageType) {
                            ForEach(StorageType.allCases) { type in
                                Text(type.rawValue).tag(type)
                            }
                        }
                        Text("Puedes cambiar entre JSON local y base de datos SwiftData.")
                            .bookCaption(color: Color.bookInkDark.opacity(0.65))
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.bookPaperEdge.opacity(0.45))
                    .cornerRadius(8)
#endif

                    Spacer(minLength: 8)

                    HStack {
                        Text("p. 1")
                            .bookCaption(color: Color.bookInkDark.opacity(0.5))
                        Spacer()
                    }
                }
                .padding(16)
            }
            .shelfFrame(width: pageW, height: innerH)
            .background(Color.bookPaper)

            // Pliegue central con marcapáginas azul cobalto
            settingsGutter

            // Página derecha: Taller de estantería
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    rightPageHeader

                    Rectangle()
                        .fill(Color.bookAccent.opacity(0.45))
                        .frame(height: 1.5)

                    shelfLivePreview

                    Text("TEMAS RÁPIDOS")
                        .bookCaption(color: Color.bookInkDark.opacity(0.6))

                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 6) {
                            ForEach(Array(shelfThemePresets[..<2])) { preset in
                                Button(preset.name) {
                                    applyPreset(preset)
                                }
                                .buttonStyle(.bordered)
                            }
                        }
                        HStack(spacing: 6) {
                            ForEach(Array(shelfThemePresets[2...])) { preset in
                                Button(preset.name) {
                                    applyPreset(preset)
                                }
                                .buttonStyle(.bordered)
                            }
                        }
                    }

                    Text("PERSONALIZAR COLORES")
                        .bookCaption(color: Color.bookInkDark.opacity(0.6))

                    VStack(spacing: 8) {
                        colorPickerRow(
                            title: "Color de baldas",
                            color: config.shelfWoodColor,
                            rgb: (config.shelfWoodRed, config.shelfWoodGreen, config.shelfWoodBlue)
                        ) {
                            activeColorPicker = .shelfWood
                        }

                        colorPickerRow(
                            title: "Color del fondo",
                            color: config.shelfBackgroundColor,
                            rgb: (config.shelfBgRed, config.shelfBgGreen, config.shelfBgBlue)
                        ) {
                            activeColorPicker = .shelfBackground
                        }
                    }

                    Button("Restaurar colores por defecto") {
                        config.resetShelfColors()
                    }
                    .buttonStyle(.bordered)

                    Spacer(minLength: 4)

                    HStack {
                        Text("Ex Libris · BookApp")
                            .bookCaption(color: Color.bookInkDark.opacity(0.5))
                        Spacer()
                        Text("p. 2")
                            .bookCaption(color: Color.bookInkDark.opacity(0.5))
                    }
                }
                .padding(16)
            }
            .shelfFrame(width: pageW, height: innerH)
            .background(Color.bookPaper)
        }
        .padding(8)
        .background(Color.settingsCover)
        .cornerRadius(12)
    }

    private var leftPageHeader: some View {
        HStack(spacing: 8) {
            Rectangle()
                .fill(Color.bookAccent)
                .frame(width: 4, height: 28)

            VStack(alignment: .leading, spacing: 2) {
                Text("Ajustes de la biblioteca")
                    .font(.headline)
                    .foregroundColor(.bookInkDark)
                Text("Preferencias generales y lectura")
                    .bookCaption(color: Color.bookInkDark.opacity(0.7))
            }
            Spacer()
        }
    }

    private var rightPageHeader: some View {
        HStack(spacing: 8) {
#if os(Windows)
            Text("⚙")
                .font(.headline)
                .foregroundColor(.bookAccent)
#else
            Image(systemName: "gearshape")
                .foregroundColor(.bookAccent)
#endif
            Text("Taller de estantería")
                .font(.headline)
                .foregroundColor(.bookInkDark)
            Spacer()
            Text("En vivo")
                .bookCaption(color: .bookAccent)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Color.bookAccent.opacity(0.12))
                .cornerRadius(6)
        }
    }

    private func preferenceCard(title: String, subtitle: String, isOn: Binding<Bool>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Toggle(title, isOn: isOn)
            Text(subtitle)
                .bookCaption(color: Color.bookInkDark.opacity(0.65))
                .lineLimit(nil)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.bookPaperEdge.opacity(0.45))
        .cornerRadius(8)
    }

    private var settingsGutter: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(Color.bookAccent)
                .frame(width: 8, height: 28)
            Spacer(minLength: 0)
        }
        .frame(width: 10)
        .frame(maxHeight: .infinity)
        .background(Color.bookGutterShadow.opacity(0.18))
    }

    private func applyPreset(_ preset: ShelfThemePreset) {
        config.shelfWoodRed = preset.wood.r
        config.shelfWoodGreen = preset.wood.g
        config.shelfWoodBlue = preset.wood.b
        config.shelfBgRed = preset.bg.r
        config.shelfBgGreen = preset.bg.g
        config.shelfBgBlue = preset.bg.b
    }
#endif

    // MARK: - Vista previa y selector RGB compartidos

    private var shelfLivePreview: some View {
        VStack(spacing: 0) {
            HStack(alignment: .bottom, spacing: 3) {
                Rectangle()
                    .fill(BookColor.orange.color)
                    .frame(width: 16, height: 48)
                Rectangle()
                    .fill(BookColor.red.color)
                    .frame(width: 20, height: 54)
                Rectangle()
                    .fill(BookColor.blue.color)
                    .frame(width: 14, height: 44)
                Rectangle()
                    .fill(BookColor.green.color)
                    .frame(width: 18, height: 50)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 14)
            .padding(.top, 10)
            .frame(maxWidth: .infinity)
            .background(config.shelfBackgroundColor)

            Rectangle()
                .fill(config.shelfWoodColor)
                .frame(height: 10)
        }
        .cornerRadius(8)
    }

    @ViewBuilder
    private func colorPickerSheet(for target: ColorPickerTarget) -> some View {
        switch target {
        case .shelfWood:
            RGBColorWheelPickerView(
                title: "Color de las estanterías",
                initialRGB: (config.shelfWoodRed, config.shelfWoodGreen, config.shelfWoodBlue),
                onSave: { r, g, b in
                    activeColorPicker = nil
                    config.shelfWoodRed = r
                    config.shelfWoodGreen = g
                    config.shelfWoodBlue = b
                },
                onCancel: {
                    activeColorPicker = nil
                }
            )
        case .shelfBackground:
            RGBColorWheelPickerView(
                title: "Color del fondo",
                initialRGB: (config.shelfBgRed, config.shelfBgGreen, config.shelfBgBlue),
                onSave: { r, g, b in
                    activeColorPicker = nil
                    config.shelfBgRed = r
                    config.shelfBgGreen = g
                    config.shelfBgBlue = b
                },
                onCancel: {
                    activeColorPicker = nil
                }
            )
        }
    }

    private func colorPickerRow(
        title: String,
        color: Color,
        rgb: (r: Double, g: Double, b: Double),
        action: @escaping () -> Void
    ) -> some View {
        HStack(spacing: 8) {
            Rectangle()
                .fill(color)
                .frame(width: 24, height: 24)
                .cornerRadius(6)

            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .foregroundColor(.bookInkDark)
                Text("RGB(\(Int((rgb.r * 255).rounded())), \(Int((rgb.g * 255).rounded())), \(Int((rgb.b * 255).rounded())))")
                    .bookCaption(color: Color.bookInkDark.opacity(0.65))
            }

            Spacer(minLength: 4)

            Button("Cambiar", action: action)
                .buttonStyle(.bordered)
        }
        .padding(8)
        .background(Color.bookPaperEdge.opacity(0.45))
        .cornerRadius(8)
    }
}
