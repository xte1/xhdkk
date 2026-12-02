import Foundation
import Combine

@MainActor
final class ProjectRepository: ObservableObject {
    @Published private(set) var projects: [BuilderProject] = []

    private let fileManager = FileManager.default
    private var storageURL: URL {
        let documents = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first!
        return documents.appendingPathComponent("AppForgeProjects.json")
    }

    init() {
        load()
        if projects.isEmpty {
            let demo = BuilderProject(name: "مشروعي التجريبي")
            projects = [demo]
            persist()
        }
    }

    func createProject(name: String) -> BuilderProject {
        let safeName = name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "مشروع جديد" : name
        let slug = Self.makeSlug(from: safeName)
        let project = BuilderProject(name: safeName, bundleIdentifier: "com.appforge.\(slug)")
        projects.insert(project, at: 0)
        persist()
        return project
    }

    func update(_ project: BuilderProject) {
        var updated = project
        updated.updatedAt = Date()
        if let index = projects.firstIndex(where: { $0.id == updated.id }) {
            projects[index] = updated
        } else {
            projects.insert(updated, at: 0)
        }
        persist()
    }

    func delete(_ project: BuilderProject) {
        projects.removeAll { $0.id == project.id }
        persist()
    }

    func reload() {
        load()
    }

    private func load() {
        guard let data = try? Data(contentsOf: storageURL) else {
            projects = []
            return
        }
        do {
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            projects = try decoder.decode([BuilderProject].self, from: data)
        } catch {
            projects = []
        }
    }

    private func persist() {
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(projects)
            try data.write(to: storageURL, options: .atomic)
        } catch {
            print("AppForge storage error: \(error.localizedDescription)")
        }
    }

    static func makeSlug(from value: String) -> String {
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyz0123456789-_")
        let ascii = value.lowercased().folding(options: .diacriticInsensitive, locale: .current)
        let cleaned = ascii.unicodeScalars.map { allowed.contains($0) ? Character($0) : "-" }
        let slug = String(cleaned).split(separator: "-").filter { !$0.isEmpty }.joined(separator: "-")
        return slug.isEmpty ? "project" : slug
    }
}
