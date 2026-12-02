import SwiftUI

struct LogicView: View {
    @Binding var project: BuilderProject

    private struct ButtonLogicItem: Identifiable {
        let screenIndex: Int
        let elementIndex: Int
        let screenName: String
        let element: UIElement
        var id: UUID { element.id }
    }

    private var buttonElements: [ButtonLogicItem] {
        var result: [ButtonLogicItem] = []
        for (screenIndex, screen) in project.screens.enumerated() {
            for (elementIndex, element) in screen.components.enumerated() where element.kind == .button {
                result.append(ButtonLogicItem(screenIndex: screenIndex, elementIndex: elementIndex, screenName: screen.name, element: element))
            }
        }
        return result
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("منطق التطبيق").font(.title3.bold())
                    Text("اختر ما يحدث عند ضغط المستخدم على كل زر. يتم حفظ البلوكات ضمن ملف المشروع.")
                        .font(.caption).foregroundStyle(.secondary)
                }
                if buttonElements.isEmpty {
                    ContentUnavailableView("لا توجد أزرار", systemImage: "point.topleft.down.to.point.bottomright.curvepath", description: Text("أضف زرّاً من تبويب التصميم ثم عد إلى هنا لإضافة حدث له"))
                } else {
                    ForEach(buttonElements) { item in
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(spacing: 8) {
                                Image(systemName: "cursorarrow.click")
                                    .foregroundStyle(Color(hex: "#246BFD"))
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(item.element.text.isEmpty ? "زر بدون عنوان" : item.element.text).font(.subheadline.bold())
                                    Text("الشاشة: \(item.screenName) • حدث: عند الضغط")
                                        .font(.caption2).foregroundStyle(.secondary)
                                }
                            }
                            HStack {
                                Text("عند الضغط على الزر")
                                    .font(.caption.weight(.medium))
                                Spacer()
                                Picker("الإجراء", selection: actionBinding(screenIndex: item.screenIndex, elementID: item.element.id)) {
                                    ForEach(ElementAction.allCases) { action in
                                        Text(action.title).tag(action)
                                    }
                                }
                                .pickerStyle(.menu)
                            }
                            HStack(spacing: 6) {
                                Image(systemName: "puzzlepiece.extension.fill").foregroundStyle(.purple)
                                Text(blockDescription(item.element.action))
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color(uiColor: .tertiarySystemGroupedBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                        .padding(14)
                        .background(Color(uiColor: .secondarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                }
                Text("النسخة الحالية تدعم بلوكات إظهار التنبيه والانتقال إلى الشاشة التالية. يمكن توسيع محرك الأحداث لإضافة المتغيرات والشروط والتخزين المحلي.")
                    .font(.caption2).foregroundStyle(.secondary)
                    .padding(.top, 4)
            }
            .padding(14)
        }
    }

    private func actionBinding(screenIndex: Int, elementID: UUID) -> Binding<ElementAction> {
        Binding(
            get: {
                project.screens[screenIndex].components.first(where: { $0.id == elementID })?.action ?? .none
            },
            set: { action in
                guard let index = project.screens[screenIndex].components.firstIndex(where: { $0.id == elementID }) else { return }
                project.screens[screenIndex].components[index].action = action
            }
        )
    }

    private func blockDescription(_ action: ElementAction) -> String {
        switch action {
        case .none: return "لا توجد كتل مرتبطة بهذا الحدث"
        case .showAlert: return "كتلة: أظهر رسالة تنبيه للمستخدم"
        case .goToNextScreen: return "كتلة: افتح الشاشة التالية في ترتيب المشروع"
        }
    }
}
