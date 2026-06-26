import SwiftUI
import SwiftData

@main
struct testingTechApp: App {
    @State private var authService = AuthService()
    @State private var proximityService = RealProximityService()
    @State private var venueService = RealVenueService()
    @State private var matchService = RealMatchService()
    @State private var router = NavigationRouter()

    var body: some Scene {
        WindowGroup {
            Group {
                if authService.isSignedIn {
                    RootView()
                        .environment(router)
                        .environment(proximityService)
                        .environment(venueService)
                        .environment(matchService)
                        .environment(authService)
                        .withMatchServiceContext(matchService)
                } else {
                    AuthView()
                        .environment(authService)
                }
            }
            .animation(.easeInOut, value: authService.isSignedIn)
        }
        .modelContainer(AppDatabase.container)
    }
}

// Wires ModelContext from SwiftData into RealMatchService after container is ready
private struct MatchServiceContextModifier: ViewModifier {
    @Environment(\.modelContext) private var modelContext
    let matchService: RealMatchService

    func body(content: Content) -> some View {
        content.onAppear {
            matchService.configure(with: modelContext)
        }
    }
}

private extension View {
    func withMatchServiceContext(_ service: RealMatchService) -> some View {
        modifier(MatchServiceContextModifier(matchService: service))
    }
}
