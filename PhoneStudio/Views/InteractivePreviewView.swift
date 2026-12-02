import SwiftUI

struct InteractivePreviewView: View {
    let project: BuilderProject
    @State private var selectedScreenIndex = 0
    @State private var isShowingAlert = false
    @State private var alertText = ""
    @State private var inputValues: [UUID: String] = [:]

    private var screen: AppScreenModel? {
        guard project.screens.indices.contains(selectedScreenIndex) else { return nil }
        return project.screens[selectedScreenIndex]
    }

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text("معاينة تفاعلية").font(.headline)
                Spacer()
                if project.screens.count > 1 {
                    Picker("الشاشة", selection: $selectedScreenIndex) {
                        ForEach(Array(project.screens.enumerated()), id: \.offset) { index, screen in
                            Text(screen.name).tag(index)
                        }
                    }
                    .pickerStyle(.menu)
                }
            }
            .padding(.horizontal, 14)
            ScrollView {
                VStack(spacing: 0) {
                    HStack {
                        Text("9:41").font(.system(size: 11, weight: .semibold))
                        Spacer()
                        Image(systemName: "cellularbars")
                        Image(systemName: "wifi")
                        Image(systemName: "battery.100")
                    }
                    .font(.system(size: 10))
                    .padding(.horizontal, 18)
                    .padding(.vertical, 11)
                    VStack(spacing: 14) {
                        if let screen {
                            ForEach(screen.components) { element in
                                previewElement(element)
                            }
                        }
                    }
                    .padding(18)
                    .frame(maxWidth: .infinity, minHeight: 430, alignment: .top)
                    .background(Color.white)
                }
                .frame(maxWidth: 330)
                .clipShape(RoundedRectangle(cornerRadius: 28))
                .overlay(RoundedRectangle(cornerRadius: 28).stroke(Color.primary.opacity(0.18), lineWidth: 1))
                .shadow(color: .black.opacity(0.08), radius: 12, y: 5)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }
            Text("هذه معاينة تفاعلية لمكوّنات مشروعك داخل AppForge، وليست محاكي iOS الرسمي.")
                .font(.caption2).foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 18)
        }
        .alert("\(alertText)", isPresented: $isShowingAlert) {
            Button("حسناً", role: .cancel) { }
        }
    }

    @ViewBuilder
    private func previewElement(_ element: UIElement) -> some View {
        switch element.kind {
        case .title:
            Text(element.text).font(.system(size: element.fontSize, weight: .bold)).frame(maxWidth: .infinity, alignment: .leading)
        case .text:
            Text(element.text).font(.system(size: element.fontSize)).frame(maxWidth: .infinity, alignment: .leading)
        case .button:
            Button {
                perform(element.action)
            } label: {
                Text(element.text).font(.system(size: element.fontSize, weight: .semibold))
                    .foregroundStyle(.white).frame(maxWidth: .infinity).padding(13)
                    .background(Color(hex: element.backgroundHex)).clipShape(RoundedRectangle(cornerRadius: 11))
            }
        case .input:
            TextField(element.text, text: Binding(
                get: { inputValues[element.id, default: ""] },
                set: { inputValues[element.id] = $0 }
            ))
            .font(.system(size: element.fontSize))
            .padding(12)
            .background(Color(hex: element.backgroundHex))
            .clipShape(RoundedRectangle(cornerRadius: 10))
        case .image:
            RoundedRectangle(cornerRadius: 10).fill(Color(hex: element.backgroundHex))
                .frame(height: 120)
                .overlay(Image(systemName: "photo").font(.largeTitle).foregroundStyle(.secondary))
        case .spacer:
            Color.clear.frame(height: 24)
        case .divider:
            Divider()
        }
    }

    private func perform(_ action: ElementAction) {
        switch action {
        case .none:
            break
        case .showAlert:
            alertText = "تم تنفيذ حدث الزر داخل المعاينة"
            isShowingAlert = true
        case .goToNextScreen:
            guard !project.screens.isEmpty else { return }
            selectedScreenIndex = (selectedScreenIndex + 1) % project.screens.count
        }
    }
}
