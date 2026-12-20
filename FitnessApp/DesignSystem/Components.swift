import SwiftUI

struct CardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(Spacing.l)
            .background(AppColor.surface, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Radius.card, style: .continuous).stroke(AppColor.border, lineWidth: 1))
    }
}

extension View {
    func card() -> some View { modifier(CardModifier()) }

    /// Standard screen background: near-black with a faint green glow at the top.
    func appBackground() -> some View {
        background(
            ZStack {
                AppColor.background
                RadialGradient(colors: [AppColor.backgroundGlow, .clear],
                               center: .top, startRadius: 0, endRadius: 420)
            }
            .ignoresSafeArea()
        )
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .bold))
            .foregroundStyle(AppColor.onAccent)
            .frame(maxWidth: .infinity)
            .padding(.vertical, Spacing.m + 2)
            .background(AppColor.accentPrimary, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .opacity(configuration.isPressed ? 0.8 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

struct OutlineButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(AppColor.textPrimary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, Spacing.m + 2)
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(AppColor.border, lineWidth: 1))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

struct Chip: View {
    let text: String
    var selected = false
    var body: some View {
        Text(text)
            .font(AppFont.caption)
            .foregroundStyle(selected ? AppColor.textPrimary : AppColor.textSecondary)
            .padding(.horizontal, Spacing.m)
            .padding(.vertical, Spacing.xs + 1)
            .overlay(Capsule().stroke(selected ? AppColor.textSecondary : AppColor.border, lineWidth: 1))
    }
}

struct MacroBar: View {
    let label: String
    let value: Double
    let target: Double
    let color: Color

    private var fraction: Double { target > 0 ? min(max(value / target, 0), 1) : 0 }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            HStack {
                Text(label).font(AppFont.caption).foregroundStyle(AppColor.textSecondary)
                Spacer()
                Text("\(Int(value.rounded())) / \(Int(target.rounded())) g")
                    .font(AppFont.caption).foregroundStyle(AppColor.textPrimary)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(AppColor.surfaceRaised)
                    Capsule().fill(color).frame(width: geo.size.width * fraction)
                }
            }
            .frame(height: 6)
        }
    }
}

struct PlaceholderScreen: View {
    let title: String
    let milestone: String
    var body: some View {
        VStack(spacing: Spacing.s) {
            Text(title).font(AppFont.title).foregroundStyle(AppColor.textPrimary)
            Text(milestone).font(AppFont.body).foregroundStyle(AppColor.textSecondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .appBackground()
    }
}

/// Label above a text field with the app's input styling.
struct LabeledField: View {
    let label: String
    let placeholder: String
    @Binding var text: String
    var keyboard: UIKeyboardType = .decimalPad

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(label).font(AppFont.caption).foregroundStyle(AppColor.textSecondary)
            TextField(placeholder, text: $text)
                .keyboardType(keyboard)
                .font(.system(size: 17))
                .foregroundStyle(AppColor.textPrimary)
                .padding(Spacing.m)
                .background(AppColor.surfaceRaised, in: RoundedRectangle(cornerRadius: Radius.input, style: .continuous))
        }
    }
}


/// Swipe left to reveal a delete button; a long swipe deletes straight away.
/// Built by hand because rows inside a card are not in a List, so `.swipeActions` does not apply.
struct SwipeToDelete: ViewModifier {
    let onDelete: () -> Void
    @State private var offset: CGFloat = 0
    private let reveal: CGFloat = 72

    func body(content: Content) -> some View {
        ZStack(alignment: .trailing) {
            Button(role: .destructive) { withAnimation { offset = 0 }; onDelete() } label: {
                Image(systemName: "trash.fill").foregroundStyle(.white)
                    .frame(width: reveal).frame(maxHeight: .infinity)
                    .background(AppColor.danger, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
            .opacity(offset < 0 ? 1 : 0)
            .accessibilityLabel("Delete")

            content
                .background(AppColor.surface)
                .offset(x: offset)
                .simultaneousGesture(
                    DragGesture(minimumDistance: 24)
                        .onChanged { g in
                            guard abs(g.translation.width) > abs(g.translation.height) else { return }
                            offset = min(0, max(g.translation.width, -reveal * 2))
                        }
                        .onEnded { g in
                            guard abs(g.translation.width) > abs(g.translation.height) else { return }
                            if g.translation.width < -reveal * 1.8 { onDelete() }
                            withAnimation(.easeOut(duration: 0.15)) {
                                offset = g.translation.width < -reveal / 2 ? -reveal : 0
                            }
                        }
                )
        }
    }
}

extension View {
    func swipeToDelete(_ onDelete: @escaping () -> Void) -> some View { modifier(SwipeToDelete(onDelete: onDelete)) }
}
