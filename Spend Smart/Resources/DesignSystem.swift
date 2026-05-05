import SwiftUI

enum DesignSystem {
    enum Colors {
        static let background      = Color(hex: "#0F172A")
        static let surface         = Color(hex: "#1E293B")
        static let surfaceElevated = Color(hex: "#243447")
        static let accent          = Color(hex: "#22C55E")
        static let income          = Color(hex: "#22C55E")
        static let expense         = Color(hex: "#EF4444")
        static let warning         = Color(hex: "#F59E0B")
        static let textPrimary     = Color.white
        static let textSecondary   = Color(hex: "#94A3B8")
        static let textTertiary    = Color(hex: "#64748B")
        static let incomeCard      = Color(hex: "#14532D")
        static let expenseCard     = Color(hex: "#450A0A")
        static let divider         = Color(hex: "#1E293B")
        static let tabBar          = Color(hex: "#0F172A")
    }

    enum Radius {
        static let small:  CGFloat = 10
        static let medium: CGFloat = 14
        static let large:  CGFloat = 18
        static let pill:   CGFloat = 50
    }

    enum Spacing {
        static let xs: CGFloat  = 4
        static let sm: CGFloat  = 8
        static let md: CGFloat  = 16
        static let lg: CGFloat  = 24
        static let xl: CGFloat  = 32
        static let xxl: CGFloat = 48
    }

    enum Typography {
        static func balanceAmount()  -> Font { .system(size: 36, weight: .bold,     design: .rounded) }
        static func sectionHeader()  -> Font { .system(size: 18, weight: .semibold, design: .default) }
        static func cardTitle()      -> Font { .system(size: 16, weight: .semibold, design: .default) }
        static func transactionAmount() -> Font { .system(size: 16, weight: .semibold, design: .rounded) }
        static func body()           -> Font { .system(size: 15, weight: .regular,  design: .default) }
        static func caption()        -> Font { .system(size: 13, weight: .regular,  design: .default) }
        static func chip()           -> Font { .system(size: 13, weight: .medium,   design: .default) }
    }
}

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (255,
                            (int >> 8) * 17,
                            (int >> 4 & 0xF) * 17,
                            (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255,
                            int >> 16,
                            int >> 8 & 0xFF,
                            int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24,
                            int >> 16 & 0xFF,
                            int >> 8  & 0xFF,
                            int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red:     Double(r) / 255,
            green:   Double(g) / 255,
            blue:    Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

struct SSCard<Content: View>: View {
    let content: () -> Content
    init(@ViewBuilder content: @escaping () -> Content) { self.content = content }
    var body: some View {
        content()
            .padding(DesignSystem.Spacing.md)
            .background(DesignSystem.Colors.surface)
            .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.large))
    }
}

struct SSButton: View {
    let title: String
    let color: Color
    let action: () -> Void
    init(_ title: String, color: Color = DesignSystem.Colors.accent, action: @escaping () -> Void) {
        self.title = title; self.color = color; self.action = action
    }
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(DesignSystem.Typography.cardTitle())
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(color)
                .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.medium))
        }
    }
}

struct SSTextField: View {
    let placeholder: String
    @Binding var text: String
    var isSecure: Bool = false
    var keyboardType: UIKeyboardType = .default
    var trailingView: AnyView? = nil

    var body: some View {
        HStack {
            if isSecure {
                SecureField(placeholder, text: $text)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
            } else {
                TextField(placeholder, text: $text)
                    .foregroundStyle(DesignSystem.Colors.textPrimary)
                    .keyboardType(keyboardType)
            }
            if let trailing = trailingView { trailing }
        }
        .padding(.horizontal, DesignSystem.Spacing.md)
        .padding(.vertical, 14)
        .background(DesignSystem.Colors.surfaceElevated)
        .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.medium))
    }
}

struct EmptyStateView: View {
    let icon: String
    let title: String
    let subtitle: String

    var body: some View {
        VStack(spacing: DesignSystem.Spacing.md) {
            Image(systemName: icon)
                .font(.system(size: 56))
                .foregroundStyle(DesignSystem.Colors.textTertiary)
            Text(title)
                .font(DesignSystem.Typography.sectionHeader())
                .foregroundStyle(DesignSystem.Colors.textPrimary)
            Text(subtitle)
                .font(DesignSystem.Typography.body())
                .foregroundStyle(DesignSystem.Colors.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(DesignSystem.Spacing.xl)
    }
}
