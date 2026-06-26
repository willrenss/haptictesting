import SwiftUI

@Observable
final class NavigationRouter {
    var selectedTab: AppTab = .home
    var homePath: [AppRoute] = []
    var venuesPath: [AppRoute] = []
    var activityPath: [AppRoute] = []
    var profilePath: [AppRoute] = []
}
