import SwiftUI

@main
struct PhoneStudioApp: App {
    @StateObject private var repository = ProjectRepository()

    var body: some Scene {
        WindowGroup {
            DashboardView()
                .environmentObject(repository)
                .environment(\.layoutDirection, .rightToLeft)
                .tint(Color(hex: "#246BFD"))
        }
    }
}
