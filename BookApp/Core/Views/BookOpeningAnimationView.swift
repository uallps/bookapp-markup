import Foundation
import SwiftUI
#if !canImport(SwiftOpenUI) && canImport(CoreGraphics)
import CoreGraphics
#endif

private final class OpeningTimerHolder {
    var timer: Timer?
    var startDate: Date?
    var hasStarted = false
    var hasFinished = false

    func invalidate() {
        timer?.invalidate()
        timer = nil
    }

    deinit {
        invalidate()
    }
}

enum BookOpeningEmblem {
    case book
    case settings
}

/// Animación vectorial 3D de apertura de libro en `Canvas`:
/// eleva el libro cerrado, gira la tapa en perspectiva con abanico de hojas
/// y se asienta en la doble página abierta antes de revelar el contenido interactivo.
struct BookOpeningAnimationView: View {
    let subtitle: String
    let coverRGB: (r: Double, g: Double, b: Double)
    let darkCoverRGB: (r: Double, g: Double, b: Double)
    let ribbonColor: Color
    let spineThicknessFactor: Double
    let emblem: BookOpeningEmblem
    let onFinished: () -> Void

    @State private var progress: Double = 0.0
    @State private var timerHolder = OpeningTimerHolder()

    private let canvasWidth: Double
    private let canvasHeight: Double

    init(
        subtitle: String,
        coverRGB: (r: Double, g: Double, b: Double),
        darkCoverRGB: (r: Double, g: Double, b: Double),
        ribbonColor: Color,
        spineThicknessFactor: Double = 0.78,
        emblem: BookOpeningEmblem = .book,
        canvasWidth: Double = 540,
        canvasHeight: Double = 360,
        onFinished: @escaping () -> Void
    ) {
        self.subtitle = subtitle
        self.coverRGB = coverRGB
        self.darkCoverRGB = darkCoverRGB
        self.ribbonColor = ribbonColor
        self.spineThicknessFactor = spineThicknessFactor
        self.emblem = emblem
        self.canvasWidth = canvasWidth
        self.canvasHeight = canvasHeight
        self.onFinished = onFinished
    }

    init(
        book: Book,
        canvasWidth: Double = 540,
        canvasHeight: Double = 360,
        onFinished: @escaping () -> Void
    ) {
        self.init(
            subtitle: "Abriendo «\(book.title)»…",
            coverRGB: book.coverColor.rgb,
            darkCoverRGB: book.coverColor.darkRGB,
            ribbonColor: book.coverColor.color,
            spineThicknessFactor: book.spineThicknessFactor,
            emblem: .book,
            canvasWidth: canvasWidth,
            canvasHeight: canvasHeight,
            onFinished: onFinished
        )
    }

    var body: some View {
        VStack(alignment: .center, spacing: 12) {
#if !canImport(SwiftOpenUI)
            Canvas { context, size in
                let w = Double(size.width)
                let h = Double(size.height)
                drawScene(width: w, height: h) { path, color in
                    context.fill(path, with: .color(color))
                } strokePath: { path, color, lineWidth in
                    context.stroke(path, with: .color(color), lineWidth: lineWidth)
                }
            }
            .frame(width: CGFloat(canvasWidth), height: CGFloat(canvasHeight))
            .contentShape(Rectangle())
            .onTapGesture {
                completeAnimation()
            }
#else
            Canvas(width: Int(canvasWidth), height: Int(canvasHeight)) { context, w, h in
                drawScene(width: Double(w), height: Double(h)) { path, color in
                    context.fill(path, with: .color(color))
                } strokePath: { path, color, lineWidth in
                    context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: lineWidth))
                }
            }
            .onTapGesture {
                completeAnimation()
            }
#endif

#if os(Windows)
            Text(subtitle)
                .bookCaption(color: Color.bookInkDark.opacity(0.75))
#else
            Text(subtitle)
                .bookCaption(color: .white)
#endif
        }
#if os(Windows)
        .padding(16)
        .background(Color.bookPaper)
        .cornerRadius(12)
#endif
        .onAppear {
            startAnimation()
        }
        .onDisappear {
            timerHolder.invalidate()
        }
    }

    private func startAnimation() {
        guard !timerHolder.hasStarted, !timerHolder.hasFinished else { return }
        timerHolder.hasStarted = true
        timerHolder.startDate = Date()
        timerHolder.invalidate()
        progress = 0.0

#if os(Windows)
        let fps: Double = 20.0
        let duration: Double = 0.42
#else
        let fps: Double = 24.0
        let duration: Double = 0.40
#endif
        timerHolder.timer = Timer.scheduledTimer(withTimeInterval: 1.0 / fps, repeats: true) { _ in
            guard !timerHolder.hasFinished else {
                timerHolder.invalidate()
                return
            }
            let elapsed = Date().timeIntervalSince(timerHolder.startDate ?? Date())
            let next = min(1.0, max(0.0, elapsed / duration))
            progress = next
            if next >= 1.0 {
                completeAnimation()
            }
        }
    }

    private func completeAnimation() {
        guard !timerHolder.hasFinished else { return }
        timerHolder.hasFinished = true
        timerHolder.invalidate()
        progress = 1.0
        onFinished()
    }

    // MARK: - Dibujo vectorial 3D compartido

    private func easeOutCubic(_ t: Double) -> Double {
        let clamped = max(0.0, min(1.0, t))
        let inv = 1.0 - clamped
        return 1.0 - inv * inv * inv
    }

    private func drawScene(
        width: Double,
        height: Double,
        fillPath: (Path, Color) -> Void,
        strokePath: (Path, Color, Double) -> Void
    ) {
        let coverColor = Color(red: coverRGB.r, green: coverRGB.g, blue: coverRGB.b)
        let darkCoverColor = Color(red: darkCoverRGB.r, green: darkCoverRGB.g, blue: darkCoverRGB.b)
        let paperColor = Color.bookPaper
        let edgeColor = Color.bookPaperEdge
        let ruleColor = Color.bookPaperRule

        // Fase 1 (0...0.20): elevación y centrado; Fase 2 (0.20...0.88): giro 3D; Fase 3 (0.88...1.0): asentamiento
        let liftT = easeOutCubic(min(1.0, progress / 0.25))
        let openT = easeOutCubic(max(0.0, min(1.0, (progress - 0.14) / 0.74)))
        let settleT = easeOutCubic(max(0.0, min(1.0, (progress - 0.84) / 0.16)))

        let pageW = min(220.0, width * 0.37)
        let pageH = min(296.0, height * 0.78)
        let coverPad = 9.0

        // El centro del lomo se desplaza suavemente desde centrado (cerrado) hasta la mitad del lienzo (abierto)
        let closedCenterX = width * 0.5 - pageW * 0.42
        let openCenterX = width * 0.5
        let spineX = closedCenterX + (openCenterX - closedCenterX) * openT
        let topY = (height - pageH) * 0.5 - (1.0 - settleT) * liftT * 6.0

        // 1. Sombra proyectada dinámica debajo del libro
        let shadowLeft = spineX - pageW * openT - coverPad - 6.0
        let shadowRight = spineX + pageW + coverPad + 8.0
        let shadowTop = topY + pageH + 4.0 + liftT * 4.0
        let shadowH = 14.0 + liftT * 6.0
        let shadowRect = rectPath(x: shadowLeft, y: shadowTop - shadowH * 0.5, width: shadowRight - shadowLeft, height: shadowH)
        fillPath(shadowRect, Color.black.opacity(0.14 + 0.08 * liftT))

        // 2. Contraportada derecha (tapa dura fija bajo el bloque de hojas derecho)
        let rightCoverRect = rectPath(
            x: spineX - 2.0,
            y: topY - coverPad,
            width: pageW + coverPad + 2.0,
            height: pageH + coverPad * 2.0
        )
        fillPath(rightCoverRect, darkCoverColor)
        strokePath(rightCoverRect, Color.black.opacity(0.18), 1.0)

        // 3. Bloque de hojas derecho (grosor visible según páginas del libro)
        let stackThickness = 4.0 + spineThicknessFactor * 6.0
        for layer in (1...3).reversed() {
            let offset = Double(layer) * (stackThickness / 3.0)
            let stackRect = rectPath(x: spineX + offset * 0.4, y: topY + offset * 0.5, width: pageW, height: pageH)
            fillPath(stackRect, edgeColor)
        }
        let rightPageRect = rectPath(x: spineX, y: topY, width: pageW, height: pageH)
        fillPath(rightPageRect, paperColor)
        strokePath(rightPageRect, Color.bookPaperRule, 1.0)

        // Líneas sutiles de libreta en la página derecha
        let ruleStartY = topY + 46.0
        let ruleStep = 22.0
        var ry = ruleStartY
        while ry < topY + pageH - 22.0 {
            let line = linePath(x1: spineX + 18.0, y1: ry, x2: spineX + pageW - 18.0, y2: ry)
            strokePath(line, ruleColor.opacity(0.55), 0.8)
            ry += ruleStep
        }

        // 4. Tapa izquierda ya desplegada cuando angle > pi/2
        let angle = openT * .pi
        let cosA = cos(angle)
        let sinA = sin(angle)

        if angle >= .pi * 0.5 {
            let leftCoverW = (pageW + coverPad) * abs(cosA)
            let lift = sinA * 18.0
            let leftCoverQuad = quadPath(
                tl: CGPoint(x: spineX - leftCoverW, y: topY - coverPad - lift),
                tr: CGPoint(x: spineX, y: topY - coverPad),
                br: CGPoint(x: spineX, y: topY + pageH + coverPad),
                bl: CGPoint(x: spineX - leftCoverW, y: topY + pageH + coverPad + lift * 0.65)
            )
            fillPath(leftCoverQuad, darkCoverColor)
            strokePath(leftCoverQuad, Color.black.opacity(0.18), 1.0)

            let leftPageW = pageW * abs(cosA)
            let leftPageQuad = quadPath(
                tl: CGPoint(x: spineX - leftPageW, y: topY - lift * 0.9),
                tr: CGPoint(x: spineX, y: topY),
                br: CGPoint(x: spineX, y: topY + pageH),
                bl: CGPoint(x: spineX - leftPageW, y: topY + pageH + lift * 0.6)
            )
            fillPath(leftPageQuad, paperColor)
            strokePath(leftPageQuad, ruleColor, 1.0)

            // Sombra suave hacia el pliegue en la página izquierda
            let gutterShadeW = min(22.0, leftPageW * 0.25)
            if gutterShadeW > 1.0 {
                let shadeRect = rectPath(x: spineX - gutterShadeW, y: topY, width: gutterShadeW, height: pageH)
                fillPath(shadeRect, Color.bookGutterShadow.opacity(0.08))
            }
        }

        // 5. Dos hojas intermedias abanicándose detrás de la portada
        for sheetIndex in [2, 1] {
            let sheetAngle = max(0.0, angle - Double(sheetIndex) * 0.22)
            guard sheetAngle > 0.04 && sheetAngle < .pi - 0.04 else { continue }
            let sCos = cos(sheetAngle)
            let sSin = sin(sheetAngle)
            let sWidth = pageW * abs(sCos)
            let sLift = sSin * (22.0 + Double(sheetIndex) * 4.0)
            let dir: Double = sCos >= 0 ? 1.0 : -1.0
            let outerX = spineX + dir * sWidth

            let sheetQuad = quadPath(
                tl: CGPoint(x: min(spineX, outerX), y: sCos >= 0 ? topY : topY - sLift),
                tr: CGPoint(x: max(spineX, outerX), y: sCos >= 0 ? topY - sLift : topY),
                br: CGPoint(x: max(spineX, outerX), y: sCos >= 0 ? topY + pageH + sLift * 0.55 : topY + pageH),
                bl: CGPoint(x: min(spineX, outerX), y: sCos >= 0 ? topY + pageH : topY + pageH + sLift * 0.55)
            )
            fillPath(sheetQuad, sheetIndex == 1 ? paperColor : edgeColor)
            strokePath(sheetQuad, ruleColor.opacity(0.85), 0.9)
        }

        // 6. Portada exterior giratoria (visible en la primera mitad del giro: angle < pi/2)
        if angle < .pi * 0.5 {
            let frontW = max(2.0, (pageW + coverPad) * cosA)
            let lift = sinA * 24.0
            let frontQuad = quadPath(
                tl: CGPoint(x: spineX - 2.0, y: topY - coverPad),
                tr: CGPoint(x: spineX + frontW, y: topY - coverPad - lift),
                br: CGPoint(x: spineX + frontW, y: topY + pageH + coverPad + lift * 0.65),
                bl: CGPoint(x: spineX - 2.0, y: topY + pageH + coverPad)
            )
            fillPath(frontQuad, coverColor)
            strokePath(frontQuad, Color.white.opacity(0.28), 1.2)

            // Brillo del lomo en la portada cerrada
            let spineBandW = min(10.0, frontW * 0.16)
            if spineBandW > 1.5 {
                let spineBand = rectPath(x: spineX - 2.0, y: topY - coverPad, width: spineBandW, height: pageH + coverPad * 2.0)
                fillPath(spineBand, Color.white.opacity(0.16))
            }

            // Marco interior dorado tenue sobre la portada
            if frontW > 26.0 {
                let insetX = 12.0 * cosA
                let insetY = 16.0
                let innerQuad = quadPath(
                    tl: CGPoint(x: spineX + insetX, y: topY - coverPad + insetY),
                    tr: CGPoint(x: spineX + frontW - insetX, y: topY - coverPad - lift * 0.88 + insetY),
                    br: CGPoint(x: spineX + frontW - insetX, y: topY + pageH + coverPad + lift * 0.55 - insetY),
                    bl: CGPoint(x: spineX + insetX, y: topY + pageH + coverPad - insetY)
                )
                strokePath(innerQuad, Color(red: 1.0, green: 0.94, blue: 0.72).opacity(0.55), 1.2)

                // Emblema dorado en perspectiva para Ajustes
                if emblem == .settings && frontW > 46.0 {
                    drawSettingsGearEmblem(
                        centerX: spineX + frontW * 0.5,
                        centerY: topY + pageH * 0.48 - lift * 0.45,
                        cosA: cosA,
                        radius: 24.0,
                        fillPath: fillPath,
                        strokePath: strokePath
                    )
                }
            }
        }

        // 7. Sombra del pliegue central y cinta marcapáginas al finalizar
        let gutterRect = rectPath(x: spineX - 4.0, y: topY, width: 8.0, height: pageH)
        fillPath(gutterRect, Color.bookGutterShadow.opacity(0.14 * openT))

        if progress > 0.68 {
            let ribbonT = min(1.0, (progress - 0.68) / 0.32)
            let ribbonLen = 36.0 * easeOutCubic(ribbonT)
            let ribbonPath = quadPath(
                tl: CGPoint(x: spineX - 4.0, y: topY - 4.0),
                tr: CGPoint(x: spineX + 4.0, y: topY - 4.0),
                br: CGPoint(x: spineX + 4.0, y: topY + ribbonLen),
                bl: CGPoint(x: spineX - 4.0, y: topY + ribbonLen - 6.0)
            )
            fillPath(ribbonPath, ribbonColor)
        }
    }

    private func drawSettingsGearEmblem(
        centerX: Double,
        centerY: Double,
        cosA: Double,
        radius: Double,
        fillPath: (Path, Color) -> Void,
        strokePath: (Path, Color, Double) -> Void
    ) {
        let gold = Color(red: 1.0, green: 0.94, blue: 0.72).opacity(0.82)
        let innerR = radius * 0.44
        let midR = radius * 0.76
        let outerR = radius

        // Anillo central proyectado en perspectiva horizontal (cosA)
        let segments = 24
        var ring = Path()
        for i in 0...segments {
            let a = Double(i) * (2.0 * .pi / Double(segments))
            let pt = CGPoint(x: centerX + cos(a) * midR * cosA, y: centerY + sin(a) * midR)
            if i == 0 { ring.move(to: pt) } else { ring.addLine(to: pt) }
        }
        ring.closeSubpath()
        strokePath(ring, gold, 3.0)

        var hub = Path()
        for i in 0...segments {
            let a = Double(i) * (2.0 * .pi / Double(segments))
            let pt = CGPoint(x: centerX + cos(a) * innerR * cosA, y: centerY + sin(a) * innerR)
            if i == 0 { hub.move(to: pt) } else { hub.addLine(to: pt) }
        }
        hub.closeSubpath()
        strokePath(hub, gold, 1.8)

        // 8 dientes del engranaje
        let teeth = 8
        for t in 0..<teeth {
            let a = Double(t) * (2.0 * .pi / Double(teeth))
            let da = 0.16
            let tooth = quadPath(
                tl: CGPoint(x: centerX + cos(a - da) * midR * cosA, y: centerY + sin(a - da) * midR),
                tr: CGPoint(x: centerX + cos(a - da) * outerR * cosA, y: centerY + sin(a - da) * outerR),
                br: CGPoint(x: centerX + cos(a + da) * outerR * cosA, y: centerY + sin(a + da) * outerR),
                bl: CGPoint(x: centerX + cos(a + da) * midR * cosA, y: centerY + sin(a + da) * midR)
            )
            fillPath(tooth, gold)
        }
    }

    private func rectPath(x: Double, y: Double, width: Double, height: Double) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: x, y: y))
        p.addLine(to: CGPoint(x: x + width, y: y))
        p.addLine(to: CGPoint(x: x + width, y: y + height))
        p.addLine(to: CGPoint(x: x, y: y + height))
        p.closeSubpath()
        return p
    }

    private func quadPath(tl: CGPoint, tr: CGPoint, br: CGPoint, bl: CGPoint) -> Path {
        var p = Path()
        p.move(to: tl)
        p.addLine(to: tr)
        p.addLine(to: br)
        p.addLine(to: bl)
        p.closeSubpath()
        return p
    }

    private func linePath(x1: Double, y1: Double, x2: Double, y2: Double) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: x1, y: y1))
        p.addLine(to: CGPoint(x: x2, y: y2))
        return p
    }
}

