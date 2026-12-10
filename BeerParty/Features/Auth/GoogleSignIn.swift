import AuthenticationServices
import Foundation

/// The part of "Continue with Google" that is not UI. Google's sign-in runs
/// in a web sheet (`ASWebAuthenticationSession`); Supabase opens the session
/// when the sheet comes back with the callback address.
enum GoogleSignIn {
  /// The user closed the web sheet without signing in. Not a failure worth a
  /// message, the same as closing Apple's sheet (`AppleSignIn.isCancellation`).
  static func isCancellation(_ error: Error) -> Bool {
    if error is CancellationError {
      return true
    }
    let nsError = error as NSError
    return nsError.domain == ASWebAuthenticationSessionError.errorDomain
      && nsError.code == ASWebAuthenticationSessionError.Code.canceledLogin.rawValue
  }
}
