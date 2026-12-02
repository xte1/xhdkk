import SwiftUI

struct ExportView: View {
    let project: BuilderProject
    @State private var exportURL: URL?
    @State private var errorMessage: String?
    @State private var isShowingError = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 7) {
                    Text("تصدير المشروع للنظامين").font(.title3.bold())
                    Text("ينشئ AppForge ملفات المصدر الأصلية لنظامي iOS وAndroid محلياً، ثم يجمعها في ملف ZIP واحد.")
                        .font(.caption).foregroundStyle(.secondary)
                }

                exportCard(
                    title: "مشروع iOS / SwiftUI",
                    subtitle: "ملفات Swift ومشروع Xcode قابل للفتح على Mac",
                    icon: "swift",
                    tint: Color(hex: "#E66B2E")
                )
                exportCard(
                    title: "مشروع Android",
                    subtitle: "ملفات Java وXML وإعدادات Gradle",
                    icon: "android",
                    tint: Color(hex: "#2E9D63")
                )

                Button(action: createExport) {
                    Label("إنشاء حزمة المشروع ZIP", systemImage: "archivebox.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(15)
                        .foregroundStyle(.white)
                        .background(Color(hex: "#246BFD"))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }

                if let exportURL {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("تم إنشاء ملفات المصدر", systemImage: "checkmark.circle.fill")
                            .font(.subheadline.bold()).foregroundStyle(.green)
                        Text(exportURL.lastPathComponent)
                            .font(.caption.monospaced()).foregroundStyle(.secondary)
                        ShareLink(item: exportURL) {
                            Label("حفظ أو مشاركة ZIP", systemImage: "square.and.arrow.up")
                                .frame(maxWidth: .infinity)
                                .padding(13)
                                .background(Color(uiColor: .secondarySystemGroupedBackground))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }
                    .padding(14)
                    .background(Color(uiColor: .secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                }

                VStack(alignment: .leading, spacing: 8) {
                    Label("ملاحظة حول ملفات IPA وAPK", systemImage: "info.circle.fill")
                        .font(.subheadline.bold())
                    Text("هذا الزر يولّد مشروعَي المصدر ويجمعهما فقط. لا ينتج IPA أو APK جاهزاً للتثبيت من داخل iPhone. يحتاج IPA إلى Xcode وتوقيع Apple على Mac، ويحتاج APK إلى Android SDK وJDK وGradle.")
                        .font(.caption).foregroundStyle(.secondary)
                }
                .padding(14)
                .background(Color.orange.opacity(0.09))
                .clipShape(RoundedRectangle(cornerRadius: 14))

                if let errorMessage {
                    Text(errorMessage).font(.caption).foregroundStyle(.red)
                }
            }
            .padding(16)
        }
        .alert("تعذر إنشاء التصدير", isPresented: $isShowingError) {
            Button("حسناً", role: .cancel) { }
        } message: {
            Text(errorMessage ?? "حدث خطأ غير معروف")
        }
    }

    private func exportCard(title: String, subtitle: String, icon: String, tint: Color) -> some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 13).fill(tint.opacity(0.13)).frame(width: 48, height: 48)
                .overlay(Image(systemName: icon == "android" ? "a.circle.fill" : "swift").font(.title2).foregroundStyle(tint))
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.subheadline.bold())
                Text(subtitle).font(.caption2).foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
        }
        .padding(13)
        .background(Color(uiColor: .secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 15))
    }

    private func createExport() {
        do {
            let files = CodeGenerator.makeBundle(for: project)
            let archive = ZipWriter.makeArchive(files: files)
            let manager = FileManager.default
            let documents = manager.urls(for: .documentDirectory, in: .userDomainMask).first!
            let exportDirectory = documents.appendingPathComponent("AppForgeExports", isDirectory: true)
            try manager.createDirectory(at: exportDirectory, withIntermediateDirectories: true)
            let slug = project.name.lowercased().unicodeScalars.map { CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyz0123456789-_").contains($0) ? Character($0) : "-" }.map(String.init).joined().split(separator: "-").filter { !$0.isEmpty }.joined(separator: "-")
            let date = Int(Date().timeIntervalSince1970)
            let destination = exportDirectory.appendingPathComponent("\(slug.isEmpty ? "project" : slug)-source-\(date).zip")
            try archive.write(to: destination, options: .atomic)
            exportURL = destination
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
            isShowingError = true
        }
    }
}
