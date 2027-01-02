#if Valoraciones
import SwiftUI

/// Insignia compacta que muestra la puntuación (`★N`) sobre el lomo en la estantería.
struct ReviewSpineBadgeView: View {
    let stars: Int

    var body: some View {
        Text("★\(max(1, min(5, stars)))")
            .bookCaption(color: .bookInk)
            .padding(.horizontal, 3)
            .background(Color.black.opacity(0.28))
            .cornerRadius(3)
    }
}
#endif
