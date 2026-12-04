import SwiftUI

struct CodeEntryView: View {
    let state: CodeEntryState
    let onSubmit: (String) -> Void
    let onCodeEdited: () -> Void
    let onHowItWorks: () -> Void

    private static let maxCodeLength = 32

    @State private var code = ""
    @FocusState private var focused: Bool

    private var isLoading: Bool { state == .loading }

    private var error: String? {
        if case .error(let message) = state { return message }
        return nil
    }

    private var normalized: String {
        String(code.filter { $0.isLetter || $0.isNumber }).uppercased()
    }

    private var canSubmit: Bool { !normalized.isEmpty && !isLoading }

    private var codeBinding: Binding<String> {
        Binding(
            get: { code },
            set: { input in
                let upper = input.uppercased()
                guard upper.count <= Self.maxCodeLength else { return }
                if upper != code {
                    code = upper
                    onCodeEdited()
                }
            }
        )
    }

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                content
                    .frame(maxWidth: .infinity, minHeight: geometry.size.height)
            }
            .scrollDismissesKeyboard(.interactively)
        }
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 0) {
            IconBadge(systemImage: "wave.3.right")
            Text("Połącz swój folder")
                .font(AppFont.headlineSmall)
                .padding(.top, 24)
            Text("Wpisz kod, który dostałeś od sprzedawcy razem z brelokiem. Robisz to tylko raz — aplikacja go zapamięta.")
                .font(AppFont.bodyMedium)
                .mutedText()
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 8)

            codeField
                .padding(.top, 32)

            GlassButton(action: submit) {
                if isLoading {
                    ProgressView()
                        .tint(.white)
                        .controlSize(.small)
                    Text("Łączę…")
                } else {
                    Text("Połącz")
                }
            }
            .disabled(!canSubmit)
            .padding(.top, 16)

            TextLinkButton(title: "Jak działa aplikacja?", systemImage: "questionmark.circle", action: onHowItWorks)
                .frame(maxWidth: .infinity)
                .padding(.top, 8)

            PixlentoLogo()
                .frame(width: 150)
                .opacity(0.9)
                .frame(maxWidth: .infinity)
                .padding(.top, 32)
        }
        .frame(maxWidth: 480)
        .padding(.horizontal, 24)
        .padding(.vertical, 32)
    }

    private var codeField: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Kod folderu")
                .font(AppFont.labelMedium)
                .foregroundStyle(error != nil ? Palette.error : (focused ? Palette.accent : Palette.onSurfaceVariant))
                .padding(.leading, 4)
            TextField("", text: codeBinding, prompt: Text("np. XK7Q2M").foregroundColor(Palette.onSurfaceVariant.opacity(0.6)))
                .font(.system(size: 18, weight: .medium, design: .monospaced))
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .keyboardType(.asciiCapable)
                .submitLabel(.done)
                .focused($focused)
                .disabled(isLoading)
                .onSubmit(submit)
                .padding(.horizontal, 18)
                .frame(height: 56)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(Color.white.opacity(focused ? 0.08 : 0.06))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(borderColor, lineWidth: focused ? 2 : 1)
                )
                .tint(Palette.accent)
            if let error {
                Text(error)
                    .font(AppFont.bodySmall)
                    .foregroundStyle(Palette.error)
                    .padding(.leading, 4)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: focused)
    }

    private var borderColor: Color {
        if error != nil { return Palette.error }
        return focused ? Palette.accent : Color.white.opacity(0.35)
    }

    private func submit() {
        guard canSubmit else { return }
        focused = false
        onSubmit(normalized)
    }
}
