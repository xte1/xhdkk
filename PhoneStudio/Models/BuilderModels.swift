import Foundation

// MARK: - Project model

struct BuilderProject: Identifiable, Codable, Equatable {
    var id: UUID
    var name: String
    var bundleIdentifier: String
    var createdAt: Date
    var updatedAt: Date
    var screens: [AppScreenModel]

    init(name: String, bundleIdentifier: String = "com.example.myapp") {
        let firstScreen = AppScreenModel(name: "الرئيسية", components: [
            UIElement(kind: .title, text: "تطبيقي الأول", fontSize: 26, backgroundHex: "#FFFFFF"),
            UIElement(kind: .text, text: "تم إنشاء هذه الواجهة باستخدام AppForge", fontSize: 15, backgroundHex: "#FFFFFF"),
            UIElement(kind: .button, text: "اضغط هنا", fontSize: 16, backgroundHex: "#246BFD", action: .showAlert),
            UIElement(kind: .input, text: "اكتب اسمك", fontSize: 15, backgroundHex: "#F1F4F9")
        ])
        self.id = UUID()
        self.name = name
        self.bundleIdentifier = bundleIdentifier
        self.createdAt = Date()
        self.updatedAt = Date()
        self.screens = [firstScreen]
    }
}

struct AppScreenModel: Identifiable, Codable, Equatable {
    var id: UUID
    var name: String
    var components: [UIElement]

    init(name: String, components: [UIElement] = []) {
        self.id = UUID()
        self.name = name
        self.components = components
    }
}

enum ComponentKind: String, Codable, CaseIterable, Identifiable {
    case title
    case text
    case button
    case input
    case image
    case spacer
    case divider

    var id: String { rawValue }

    var title: String {
        switch self {
        case .title: return "عنوان"
        case .text: return "نص"
        case .button: return "زر"
        case .input: return "حقل إدخال"
        case .image: return "صورة"
        case .spacer: return "مسافة"
        case .divider: return "خط فاصل"
        }
    }

    var symbol: String {
        switch self {
        case .title: return "textformat.size.larger"
        case .text: return "text.alignright"
        case .button: return "rectangle.roundedbottom"
        case .input: return "rectangle.and.pencil.and.ellipsis"
        case .image: return "photo"
        case .spacer: return "arrow.up.and.down"
        case .divider: return "line.3.horizontal"
        }
    }

    var defaultText: String {
        switch self {
        case .title: return "عنوان جديد"
        case .text: return "اكتب وصفك هنا"
        case .button: return "زر جديد"
        case .input: return "أدخل النص"
        case .image: return "صورة"
        case .spacer: return ""
        case .divider: return ""
        }
    }

    var defaultFontSize: Double {
        switch self {
        case .title: return 26
        case .text: return 15
        case .button: return 16
        case .input: return 15
        case .image, .spacer, .divider: return 14
        }
    }
}

enum ElementAction: String, Codable, CaseIterable, Identifiable {
    case none
    case showAlert
    case goToNextScreen

    var id: String { rawValue }

    var title: String {
        switch self {
        case .none: return "بدون إجراء"
        case .showAlert: return "إظهار رسالة"
        case .goToNextScreen: return "الانتقال للشاشة التالية"
        }
    }
}

struct UIElement: Identifiable, Codable, Equatable {
    var id: UUID
    var kind: ComponentKind
    var text: String
    var fontSize: Double
    var backgroundHex: String
    var action: ElementAction

    init(
        kind: ComponentKind,
        text: String? = nil,
        fontSize: Double? = nil,
        backgroundHex: String? = nil,
        action: ElementAction = .none
    ) {
        self.id = UUID()
        self.kind = kind
        self.text = text ?? kind.defaultText
        self.fontSize = fontSize ?? kind.defaultFontSize
        self.backgroundHex = backgroundHex ?? (kind == .button ? "#246BFD" : "#FFFFFF")
        self.action = action
    }
}
