import SwiftUI

struct ProjectEditorView: View {
    @EnvironmentObject private var repository: ProjectRepository
    @Environment(\.dismiss) private var dismiss
    @State private var project: BuilderProject
    @State private var selectedTab = EditorTab.designer

    init(project: BuilderProject) {
        _project = State(initialValue: project)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("الأداة", selection: $selectedTab) {
                    ForEach(EditorTab.allCases) { tab in
                        Text(tab.title).tag(tab)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)

                Group {
                    switch selectedTab {
                    case .designer:
                        DesignerView(project: $project)
                    case .logic:
                        LogicView(project: $project)
                    case .preview:
                        InteractivePreviewView(project: project)
                    case .files:
                        ProjectFilesView(project: project)
                    case .export:
                        ExportView(project: project)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle(project.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("إغلاق") {
                        repository.update(project)
                        dismiss()
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        repository.update(project)
                    } label: {
                        Label("حفظ", systemImage: "checkmark.circle.fill")
                    }
                }
            }
            .onChange(of: project) { _, newValue in
                repository.update(newValue)
            }
        }
    }
}

enum EditorTab: String, CaseIterable, Identifiable {
    case designer
    case logic
    case preview
    case files
    case export

    var id: String { rawValue }
    var title: String {
        switch self {
        case .designer: return "التصميم"
        case .logic: return "البلوكات"
        case .preview: return "المعاينة"
        case .files: return "الملفات"
        case .export: return "التصدير"
        }
    }
}
