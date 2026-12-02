import SwiftUI

struct DashboardView: View {
    @EnvironmentObject private var repository: ProjectRepository
    @State private var isCreatingProject = false
    @State private var projectName = ""
    @State private var activeProject: BuilderProject?
    @State private var projectToDelete: BuilderProject?
    @State private var isConfirmingDelete = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    header
                    Button {
                        projectName = ""
                        isCreatingProject = true
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "plus.app.fill")
                                .font(.system(size: 25))
                            VStack(alignment: .leading, spacing: 4) {
                                Text("إنشاء مشروع جديد").font(.headline)
                                Text("ابدأ بتصميم تطبيقك بالسحب والإضافة")
                                    .font(.caption)
                                    .opacity(0.85)
                            }
                            Spacer()
                            Image(systemName: "arrow.left")
                        }
                        .foregroundStyle(.white)
                        .padding(18)
                        .background(LinearGradient(colors: [Color(hex: "#246BFD"), Color(hex: "#1743B5")], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .clipShape(RoundedRectangle(cornerRadius: 20))
                    }
                    .buttonStyle(.plain)

                    HStack {
                        Text("مشاريعي").font(.title3.bold())
                        Spacer()
                        Text("\(repository.projects.count) مشروع")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    if repository.projects.isEmpty {
                        ContentUnavailableView("لا توجد مشاريع", systemImage: "square.stack.3d.up", description: Text("أنشئ مشروعك الأول للبدء"))
                    } else {
                        LazyVStack(spacing: 12) {
                            ForEach(repository.projects) { project in
                                projectCard(project)
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Label("يعمل دون اتصال", systemImage: "wifi.slash")
                            .font(.subheadline.bold())
                        Text("يتم حفظ المشاريع محلياً على جهازك. لا يحتاج المصمم والمعاينة ومولّد ملفات المصدر إلى حساب أو API.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .background(Color(uiColor: .secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                }
                .padding(16)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("AppForge Studio")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        repository.reload()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .accessibilityLabel("تحديث المشاريع")
                }
            }
            .sheet(item: $activeProject) { project in
                ProjectEditorView(project: project)
                    .environmentObject(repository)
            }
            .alert("مشروع جديد", isPresented: $isCreatingProject) {
                TextField("اسم المشروع", text: $projectName)
                Button("إنشاء") {
                    activeProject = repository.createProject(name: projectName)
                }
                Button("إلغاء", role: .cancel) { }
            } message: {
                Text("سيتم حفظ المشروع على هذا الجهاز")
            }
            .alert("حذف المشروع؟", isPresented: $isConfirmingDelete) {
                Button("حذف", role: .destructive) {
                    if let projectToDelete { repository.delete(projectToDelete) }
                }
                Button("إلغاء", role: .cancel) { }
            } message: {
                Text("لا يمكن التراجع عن حذف المشروع من مساحة AppForge")
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("مرحباً بك في استوديو التطبيقات")
                .font(.title2.bold())
            Text("صمّم، جرّب، وأنشئ ملفات تطبيقاتك من هاتفك")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func projectCard(_ project: BuilderProject) -> some View {
        Button {
            activeProject = project
        } label: {
            HStack(spacing: 13) {
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color(hex: "#246BFD").opacity(0.12))
                    .frame(width: 54, height: 54)
                    .overlay {
                        Image(systemName: "app.gift.fill")
                            .font(.system(size: 23))
                            .foregroundStyle(Color(hex: "#246BFD"))
                    }
                VStack(alignment: .leading, spacing: 5) {
                    Text(project.name).font(.headline).foregroundStyle(.primary)
                    Text("\(project.screens.count) شاشة • \(project.screens.reduce(0) { $0 + $1.components.count }) عنصر")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(project.bundleIdentifier)
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Menu {
                    Button(role: .destructive) {
                        projectToDelete = project
                        isConfirmingDelete = true
                    } label: {
                        Label("حذف المشروع", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.headline)
                        .foregroundStyle(.secondary)
                        .padding(8)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(uiColor: .secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 18))
        }
        .buttonStyle(.plain)
    }
}
