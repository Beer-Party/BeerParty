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
          ProfileCheckFailedView {
            Task { await authVM.refreshProfileState() }
          }
        }
      } else {
        LoginView()
      }
    }
  }
}
