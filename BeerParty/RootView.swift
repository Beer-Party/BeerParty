import SwiftUI

struct RootView: View {
  @EnvironmentObject var authVM: AuthViewModel

  var body: some View {
    Group {
      if authVM.isSignedIn {
        switch authVM.profileState {
        case .unknown:
          ProfileCheckProgressView()
        case .needsProfile:
          ProfileSetupView()
        case .complete:
          PreLobbyView()
        case .checkFailed:
          ProfileCheckFailedView(
            onRetry: {
              Task { await authVM.refreshProfileState() }
            },
            onSignOut: {
              // Nothing to report when it fails: the screen stays, with
              // "Try again" and "Sign out" both still there.
              Task { try? await authVM.signOut() }
            }
          )
        }
      } else {
        LoginView()
      }
    }
  }
}
