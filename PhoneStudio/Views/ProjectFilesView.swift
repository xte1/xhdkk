import SwiftUI

struct ProjectFilesView: View {
    let project: BuilderProject
    @State private var activeFile: PreviewFile?

    private struct ProjectFileRow: Identifiable {
        let name: String
        let detail: String
        let symbol: String
        var id: String { name }
    }

    private struct PreviewFile: Identifiable {
        let name: String
        let text: String
        var id: String { name }
    }

    private var files: [ProjectFileRow] {
        [
            ProjectFileRow(name: "project.json", detail: "تعريف المشروع والشاشات والعناصر والبلوكات", symbol: "curlybraces"),
            ProjectFileRow(name: "iOS/ContentView.swift", detail: "واجهة SwiftUI التي يولدها المشروع", symbol: "swift"),
            ProjectFileRow(name: "iOS/PhoneStudioGeneratedApp.swift", detail: "نقطة تشغيل تطبيق iOS", symbol: "swift"),
            ProjectFileRow(name: "android/MainActivity.java", detail: "واجهة Android المولّدة", symbol: "cup.and.saucer.fill"),
            ProjectFileRow(name: "android/activity_main.xml", detail: "تعريف مكونات واجهة Android", symbol: "chevron.left.forwardslash.chevron.right"),
            ProjectFileRow(name: "README_BUILD_AR.md", detail: "متطلبات بناء IPA وAPK", symbol: "doc.text")
        ]
    }

    var body: some View {
        NavigationStack {
            List {
                Section("ملفات المشروع") {
                    ForEach(files) { file in
                        Button {
                            activeFile = PreviewFile(name: file.name, text: previewText(for: file.name))
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: file.symbol)
                                    .font(.title3)
                                    .foregroundStyle(Color(hex: "#246BFD"))
                                    .frame(width: 28)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(file.name).font(.system(size: 13, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(.primary)
                                    Text(file.detail).font(.caption2).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.left").font(.caption).foregroundStyle(.tertiary)
                            }
                        }
                    }
                }
                Section("محتوى المشروع") {
                    Text("الشاشات: \(project.screens.count)")
                    Text("العناصر: \(project.screens.reduce(0) { $0 + $1.components.count })")
                    Text("المعرّف: \(project.bundleIdentifier)")
                        .font(.system(size: 11, design: .monospaced))
                }
            }
            .navigationTitle("ملفات المشروع")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(item: $activeFile) { file in
                FileTextPreview(title: file.name, text: file.text)
            }
        }
    }

    private func previewText(for file: String) -> String {
        if file == "project.json" { return CodeGenerator.projectJSON(project) }
        if file.contains("ContentView.swift") { return CodeGenerator.swiftContentView(project) }
        if file.contains("PhoneStudioGeneratedApp.swift") { return CodeGenerator.swiftAppEntry(project) }
        if file.contains("MainActivity.java") { return CodeGenerator.androidMainActivity(project) }
        if file.contains("activity_main.xml") { return CodeGenerator.androidLayout(project) }
        return "يتضمن ملف README خطوات البناء ومتطلبات كل نظام."
    }
}

private struct FileTextPreview: View {
    let title: String
    let text: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                Text(text)
                    .font(.system(size: 11, design: .monospaced))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("إغلاق") { dismiss() }
                }
            }
        }
    }
}
