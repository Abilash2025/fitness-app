import SwiftUI
import SwiftData

/// Shows onboarding until a profile exists, then the main tabs.
struct RootView: View {
    @Query private var profiles: [UserProfile]
    var body: some View {
        if profiles.isEmpty { OnboardingView() } else { RootTabView() }
    }
}
