import SwiftUI

struct ArthurBottomClearancePreferenceKey: PreferenceKey {
    static let defaultValue: CGFloat = 0

    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        let next = nextValue()
        guard next.isFinite else { return }
        value = max(value, max(0, next))
    }
}

public extension View {
    /// Keeps bottom-positioned Arthur toasts above a persistent lower control.
    ///
    /// Pass the additional vertical space, in points, occupied above the host's
    /// normal lower edge. Callers can derive the value from their visible layout
    /// and update it as tabs, safe areas, keyboards, or presentations change.
    /// Arthur does not inspect private SwiftUI control hierarchies. When omitted,
    /// Arthur retains its original 12-point bottom spacing.
    func arthurBottomClearance(_ points: CGFloat) -> some View {
        preference(
            key: ArthurBottomClearancePreferenceKey.self,
            value: points.isFinite ? max(0, points) : 0
        )
    }
}

/// Installs Arthur's toast overlay. Add it once at an app root.
public struct ArthurHost: ViewModifier {
    /// Overlays the current Arthur toast above the modified content.
    public func body(content: Content) -> some View {
        ArthurHostView(content: content)
    }
}

private struct ArthurHostView<Content: View>: View {
    let content: Content
    @StateObject private var coordinator: ArthurCoordinator
    @State private var bottomClearance: CGFloat = 0

    init(content: Content) {
        self.content = content
        _coordinator = StateObject(wrappedValue: Arthur.coordinator)
    }

    var body: some View {
        content
            .onPreferenceChange(ArthurBottomClearancePreferenceKey.self) { value in
                bottomClearance = value.isFinite ? max(0, value) : 0
            }
            .overlay(alignment: coordinator.configuration.position == .top ? .top : .bottom) {
                ArthurToastView(
                    toast: coordinator.currentToast,
                    position: coordinator.configuration.position,
                    swipeToDismiss: coordinator.configuration.swipeToDismiss,
                    surfaceStyle: coordinator.configuration.surfaceStyle,
                    dismiss: Arthur.dismissFromSwipe
                )
                .padding(.horizontal, 16)
                .padding(.top, coordinator.configuration.position == .top ? 8 : 0)
                .padding(.bottom, coordinator.configuration.position == .bottom ? 12 + bottomClearance : 0)
            }
    }
}

public extension View {
    /// Adds Arthur's toast presentation host. Call this once on the app's root view.
    func arthur() -> some View { modifier(ArthurHost()) }
}
