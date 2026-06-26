import SwiftUI

struct RootView: View {
    @Environment(NavigationRouter.self) private var router

    var body: some View {
        @Bindable var router = router
        TabView(selection: $router.selectedTab) {
            Tab(AppTab.home.title, systemImage: AppTab.home.icon, value: AppTab.home) {
                NavigationStack(path: $router.homePath) {
                    HomeView()
                        .navigationDestination(for: AppRoute.self, destination: routeDestination)
                }
            }
            Tab(AppTab.venues.title, systemImage: AppTab.venues.icon, value: AppTab.venues) {
                NavigationStack(path: $router.venuesPath) {
                    VenuesView()
                        .navigationDestination(for: AppRoute.self, destination: routeDestination)
                }
            }
            Tab(AppTab.activity.title, systemImage: AppTab.activity.icon, value: AppTab.activity) {
                NavigationStack(path: $router.activityPath) {
                    ActivityView()
                        .navigationDestination(for: AppRoute.self, destination: routeDestination)
                }
            }
            Tab(AppTab.profile.title, systemImage: AppTab.profile.icon, value: AppTab.profile) {
                NavigationStack(path: $router.profilePath) {
                    ProfileView()
                        .navigationDestination(for: AppRoute.self, destination: routeDestination)
                }
            }
        }
    }

    @ViewBuilder
    private func routeDestination(_ route: AppRoute) -> some View {
        switch route {
        case .venueDetail(let id): Text("Venue: \(id)")
        case .matchDetail(let id): Text("Match: \(id)")
        case .userProfile(let id): Text("User: \(id)")
        }
    }
}
