import SwiftUI
import UniformTypeIdentifiers
import UIKit

struct DesignerView: View {
    @Binding var project: BuilderProject
    @State private var selectedScreenID: UUID?
    @State private var selectedElementID: UUID?
    @State private var showingNewScreen = false
    @State private var newScreenName = "شاشة جديدة"

    init(project: Binding<BuilderProject>) {
        _project = project
        _selectedScreenID = State(initialValue: project.wrappedValue.screens.first?.id)
    }

    private var currentScreenIndex: Int? {
        guard !project.screens.isEmpty else { return nil }
        return project.screens.firstIndex { $0.id == selectedScreenID } ?? 0
    }

    private var selectedElement: UIElement? {
        guard let screenIndex = currentScreenIndex, let selectedElementID else { return nil }
        return project.screens[screenIndex].components.first { $0.id == selectedElementID }
    }

    var body: some View {
        VStack(spacing: 12) {
            screenToolbar
            componentToolbar
            if let screenIndex = currentScreenIndex {
                ScrollView {
                    VStack(spacing: 12) {
                        phoneCanvas(screenIndex: screenIndex)
                        if let selectedElement {
                            inspector(for: selectedElement)
                        } else {
                            Text("اختر عنصراً من شاشة الهاتف لتعديل خصائصه")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity)
                                .padding(14)
                                .background(Color(uiColor: .secondarySystemBackground))
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.bottom, 24)
                }
            } else {
                ContentUnavailableView("أضف شاشة للبدء", systemImage: "iphone", description: Text("أنشئ شاشة ثم أضف عناصر الواجهة"))
            }
        }
        .alert("إضافة شاشة", isPresented: $showingNewScreen) {
            TextField("اسم الشاشة", text: $newScreenName)
            Button("إضافة") {
                let screen = AppScreenModel(name: newScreenName)
                project.screens.append(screen)
                selectedScreenID = screen.id
                selectedElementID = nil
            }
            Button("إلغاء", role: .cancel) { }
        }
    }

    private var screenToolbar: some View {
        HStack(spacing: 10) {
            if !project.screens.isEmpty {
                Picker("الشاشة", selection: $selectedScreenID) {
                    ForEach(project.screens) { screen in
                        Text(screen.name).tag(Optional(screen.id))
                    }
                }
                .pickerStyle(.menu)
                .tint(.primary)
            }
            Spacer()
            Button {
                newScreenName = "شاشة \(project.screens.count + 1)"
                showingNewScreen = true
            } label: {
                Label("شاشة", systemImage: "plus")
                    .font(.caption.bold())
            }
        }
        .padding(.horizontal, 14)
        .padding(.top, 4)
    }

    private var componentToolbar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(ComponentKind.allCases) { kind in
                    Button {
                        add(kind)
                    } label: {
                        VStack(spacing: 5) {
                            Image(systemName: kind.symbol).font(.system(size: 17))
                            Text(kind.title).font(.system(size: 10, weight: .medium))
                        }
                        .frame(width: 70, height: 55)
                        .background(Color(uiColor: .secondarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
        }
    }

    private func phoneCanvas(screenIndex: Int) -> some View {
        VStack(spacing: 0) {
            HStack {
                Circle().fill(Color.red.opacity(0.8)).frame(width: 7, height: 7)
                Circle().fill(Color.yellow.opacity(0.8)).frame(width: 7, height: 7)
                Circle().fill(Color.green.opacity(0.8)).frame(width: 7, height: 7)
                Spacer()
                Text("معاينة التصميم").font(.system(size: 10, weight: .semibold)).foregroundStyle(.secondary)
                Spacer()
                Image(systemName: "ellipsis").font(.caption).foregroundStyle(.secondary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(Color(uiColor: .tertiarySystemGroupedBackground))

            VStack(spacing: 12) {
                ForEach(project.screens[screenIndex].components) { element in
                    Button {
                        selectedElementID = element.id
                    } label: {
                        CanvasElementView(element: element, isSelected: selectedElementID == element.id)
                    }
                    .buttonStyle(.plain)
                    .draggable(element.id.uuidString)
                    .dropDestination(for: String.self) { items, _ in
                        guard let rawID = items.first, let draggedID = UUID(uuidString: rawID) else { return false }
                        moveElement(draggedID, to: element.id, screenIndex: screenIndex)
                        return true
                    }
                }
                if project.screens[screenIndex].components.isEmpty {
                    Text("أضف عناصر من الشريط أعلاه")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, minHeight: 160)
                }
                Spacer(minLength: 20)
            }
            .padding(16)
            .frame(maxWidth: .infinity, minHeight: 320, alignment: .top)
            .background(Color.white)
        }
        .frame(maxWidth: 310)
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(Color.primary.opacity(0.16), lineWidth: 1))
        .shadow(color: .black.opacity(0.07), radius: 10, y: 4)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
    }

    private func inspector(for element: UIElement) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("خصائص العنصر", systemImage: "slider.horizontal.3").font(.subheadline.bold())
                Spacer()
                Button(role: .destructive) {
                    removeSelectedElement()
                } label: {
                    Image(systemName: "trash")
                }
            }
            TextField("النص أو اسم العنصر", text: binding(for: element.id, keyPath: \.text, fallback: ""))
                .textFieldStyle(.roundedBorder)
            HStack {
                Text("حجم الخط")
                Slider(value: binding(for: element.id, keyPath: \.fontSize, fallback: 15.0), in: 10...36, step: 1)
                Text("\(Int(element.fontSize))")
                    .font(.caption.monospacedDigit())
            }
            HStack {
                Text("لون الخلفية")
                Spacer()
                ColorPicker("", selection: colorBinding(for: element.id), supportsOpacity: false)
                    .labelsHidden()
            }
            if element.kind == .button {
                Picker("عند الضغط", selection: binding(for: element.id, keyPath: \.action, fallback: .none)) {
                    ForEach(ElementAction.allCases) { action in
                        Text(action.title).tag(action)
                    }
                }
                .pickerStyle(.menu)
            }
            HStack {
                Button {
                    shiftSelected(by: -1)
                } label: {
                    Label("للأعلى", systemImage: "arrow.up")
                }
                .disabled(elementIndex(element.id) == 0)
                Spacer()
                Button {
                    shiftSelected(by: 1)
                } label: {
                    Label("للأسفل", systemImage: "arrow.down")
                }
                .disabled(elementIndex(element.id) >= (currentScreenIndex.map { project.screens[$0].components.count - 1 } ?? 0))
            }
            .font(.caption)
        }
        .padding(14)
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func add(_ kind: ComponentKind) {
        guard let screenIndex = currentScreenIndex else { return }
        var action: ElementAction = .none
        if kind == .button { action = .showAlert }
        let element = UIElement(kind: kind, action: action)
        project.screens[screenIndex].components.append(element)
        selectedElementID = element.id
    }

    private func binding<Value>(for id: UUID, keyPath: WritableKeyPath<UIElement, Value>, fallback: Value) -> Binding<Value> {
        Binding(
            get: { selectedValue(id: id, keyPath: keyPath, fallback: fallback) },
            set: { newValue in
                guard let screenIndex = currentScreenIndex,
                      let index = project.screens[screenIndex].components.firstIndex(where: { $0.id == id }) else { return }
                project.screens[screenIndex].components[index][keyPath: keyPath] = newValue
            }
        )
    }

    private func selectedValue<Value>(id: UUID, keyPath: KeyPath<UIElement, Value>, fallback: Value) -> Value {
        if let screenIndex = currentScreenIndex,
           let element = project.screens[screenIndex].components.first(where: { $0.id == id }) {
            return element[keyPath: keyPath]
        }
        return fallback
    }

    private func colorBinding(for id: UUID) -> Binding<Color> {
        Binding(
            get: {
                guard let screenIndex = currentScreenIndex,
                      let element = project.screens[screenIndex].components.first(where: { $0.id == id }) else { return .white }
                return Color(hex: element.backgroundHex)
            },
            set: { color in
                guard let screenIndex = currentScreenIndex,
                      let index = project.screens[screenIndex].components.firstIndex(where: { $0.id == id }) else { return }
                project.screens[screenIndex].components[index].backgroundHex = color.hexString
            }
        )
    }

    private func elementIndex(_ id: UUID) -> Int {
        guard let screenIndex = currentScreenIndex else { return 0 }
        return project.screens[screenIndex].components.firstIndex(where: { $0.id == id }) ?? 0
    }

    private func removeSelectedElement() {
        guard let screenIndex = currentScreenIndex, let selectedElementID else { return }
        project.screens[screenIndex].components.removeAll { $0.id == selectedElementID }
        self.selectedElementID = nil
    }

    private func shiftSelected(by offset: Int) {
        guard let screenIndex = currentScreenIndex, let selectedElementID else { return }
        let components = project.screens[screenIndex].components
        guard let index = components.firstIndex(where: { $0.id == selectedElementID }) else { return }
        let target = index + offset
        guard components.indices.contains(target) else { return }
        project.screens[screenIndex].components.swapAt(index, target)
    }

    private func moveElement(_ draggedID: UUID, to targetID: UUID, screenIndex: Int) {
        guard draggedID != targetID,
              let from = project.screens[screenIndex].components.firstIndex(where: { $0.id == draggedID }),
              let to = project.screens[screenIndex].components.firstIndex(where: { $0.id == targetID }) else { return }
        let item = project.screens[screenIndex].components.remove(at: from)
        project.screens[screenIndex].components.insert(item, at: min(to, project.screens[screenIndex].components.count))
    }
}

struct CanvasElementView: View {
    let element: UIElement
    var isSelected = false

    var body: some View {
        Group {
            switch element.kind {
            case .title:
                Text(element.text).font(.system(size: element.fontSize, weight: .bold)).frame(maxWidth: .infinity, alignment: .leading)
            case .text:
                Text(element.text).font(.system(size: element.fontSize)).frame(maxWidth: .infinity, alignment: .leading)
            case .button:
                Text(element.text).font(.system(size: element.fontSize, weight: .semibold)).foregroundStyle(.white)
                    .frame(maxWidth: .infinity).padding(12).background(Color(hex: element.backgroundHex)).clipShape(RoundedRectangle(cornerRadius: 10))
            case .input:
                HStack {
                    Text(element.text).font(.system(size: element.fontSize)).foregroundStyle(.secondary)
                    Spacer()
                    Image(systemName: "pencil").foregroundStyle(.secondary)
                }
                .padding(12).background(Color(hex: element.backgroundHex)).clipShape(RoundedRectangle(cornerRadius: 10))
            case .image:
                RoundedRectangle(cornerRadius: 10).fill(Color(hex: element.backgroundHex))
                    .frame(height: 110).overlay {
                        VStack(spacing: 5) {
                            Image(systemName: "photo").font(.title2)
                            Text("منطقة صورة").font(.caption)
                        }.foregroundStyle(.secondary)
                    }
            case .spacer:
                Rectangle().fill(Color.gray.opacity(0.15)).frame(height: 22)
                    .overlay(Text("مسافة").font(.system(size: 9)).foregroundStyle(.secondary))
            case .divider:
                Divider()
            }
        }
        .padding(7)
        .background(isSelected ? Color.blue.opacity(0.08) : Color.clear)
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(isSelected ? Color.blue : Color.clear, lineWidth: 1.5))
        .contentShape(Rectangle())
    }
}

private extension Color {
    var hexString: String {
        let uiColor = UIColor(self)
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        uiColor.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return String(format: "#%02X%02X%02X", Int(red * 255), Int(green * 255), Int(blue * 255))
    }
}
