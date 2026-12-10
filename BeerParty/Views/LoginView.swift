//
//  LoginView.swift
//  BeerParty
//
//  Created by Aksel Paul on 2/10/26.
//
import SwiftUI
import Supabase
import AuthenticationServices

struct LoginView: View {
  @Environment(\.webAuthenticationSession) private var webAuthenticationSession
  @State private var message: String = ""
  @State private var isLoading: Bool = false
  /// True once the user has said they are an adult and has made the three
  /// promises of the slideshow (`RequirementsTourView`). Kept only while the
  /// app runs, as the four switches before it were (backlog item U14).
  @State private var hasAcceptedRequirements = false
  @State private var isShowingRequirements = false
  /// The nonce of the Apple sign-in that is under way (see `AppleSignIn`).
  @State private var appleSignInNonce: String?
  @State private var isShowingEmailSignIn = false

  var body: some View {
    NavigationStack {
      ZStack {
        AeroBackground()

        // Scrolls, so the buttons stay reachable on a small phone and with
        // large text.
        ScrollView {
          VStack(spacing: 18) {
            header

            VStack(alignment: .leading, spacing: 12) {
              featureRow("Live BAC timeline", systemImage: "waveform.path.ecg")
              featureRow("Real-time lobby map", systemImage: "map.fill")
              featureRow("Quick drink shortcuts", systemImage: "bolt.fill")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .aeroCard()

            if hasAcceptedRequirements {
              signInButtons
            } else {
              getStarted
            }

            if !message.isEmpty {
              Text(message)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
          }
          .padding(20)
        }
      }
      .fontDesign(.rounded)
      .navigationTitle("Login")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar(.hidden, for: .navigationBar)
      .sheet(isPresented: $isShowingEmailSignIn) {
        EmailSignInView()
      }
      .fullScreenCover(isPresented: $isShowingRequirements) {
        RequirementsTourView {
          withAnimation(.easeInOut(duration: 0.3)) {
            hasAcceptedRequirements = true
          }
        }
      }
    }
  }

  /// The emblem, the name and one line about the app.
  private var header: some View {
    VStack(spacing: 12) {
      ZStack {
        Circle()
          .fill(
            LinearGradient(
              colors: [AeroTheme.aqua, AeroTheme.sky],
              startPoint: .top,
              endPoint: .bottom
            )
          )
        // The gloss on the upper half, as on the main buttons.
        Circle()
          .fill(
            LinearGradient(
              colors: [.white.opacity(0.55), .white.opacity(0.05), .clear],
              startPoint: .top,
              endPoint: .center
            )
          )
        Circle()
          .strokeBorder(.white.opacity(0.55), lineWidth: 1)
        Image(systemName: "mug.fill")
          .font(.system(size: 38, weight: .semibold))
          .foregroundStyle(.white)
          .shadow(color: .black.opacity(0.25), radius: 2, x: 0, y: 1)
      }
      .frame(width: 88, height: 88)
      .shadow(color: AeroTheme.aqua.opacity(0.55), radius: 18, x: 0, y: 6)
      .accessibilityHidden(true)

      Text("Welcome to Beer Party")
        .font(.system(size: 32, weight: .heavy, design: .rounded))
        .multilineTextAlignment(.center)

      Text("Track the vibe, watch the BAC curves, and keep the crew in sync.")
        .font(.body)
        .foregroundStyle(.secondary)
        .multilineTextAlignment(.center)
    }
    .frame(maxWidth: .infinity)
    .padding(.top, 12)
  }

  private func featureRow(_ title: String, systemImage: String) -> some View {
    Label {
      Text(title)
    } icon: {
      Image(systemName: systemImage)
        .foregroundStyle(AeroTheme.aqua)
    }
    .font(.subheadline.weight(.semibold))
  }

  /// What stands in place of the sign-in buttons at first: the age question
  /// as one button. It opens the slideshow with the three promises; the
  /// sign-in buttons appear when the last one is made.
  private var getStarted: some View {
    VStack(spacing: 12) {
      Button("I'm 18 or older. Get started") {
        message = ""
        isShowingRequirements = true
      }
      .buttonStyle(AeroGlossButtonStyle())
      .font(.headline)

      Text("Three short promises first, then you sign in.")
        .font(.footnote.weight(.semibold))
        .foregroundStyle(.secondary)
        .multilineTextAlignment(.center)

      Text(RequirementsTour.disclaimer)
        .font(.caption)
        .foregroundStyle(.secondary)
        .multilineTextAlignment(.center)
    }
  }

  private var signInButtons: some View {
    VStack(spacing: 14) {
      Label("Promises made. Choose how to sign in.", systemImage: "checkmark.seal.fill")
        .font(.footnote.weight(.semibold))
        .foregroundStyle(AeroTheme.aqua)

      // Apple's own button, so it follows Apple's rules for how it looks.
      SignInWithAppleButton(.continue) { request in
        let nonce = AppleSignIn.randomNonce()
        appleSignInNonce = nonce
        request.requestedScopes = [.fullName, .email]
        request.nonce = AppleSignIn.sha256(nonce)
      } onCompletion: { result in
        Task { await finishAppleSignIn(result) }
      }
      .signInWithAppleButtonStyle(.white)
      .frame(maxWidth: .infinity)
      .frame(height: 48)
      .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
      .disabled(isLoading)

      Button(isLoading ? "Signing in..." : "Continue with Google") {
        Task { await signInWithGoogle() }
      }
      .buttonStyle(LiquidGlassButtonStyle())
      .foregroundStyle(.white)
      .font(.headline)
      .disabled(isLoading)

      // A third way in, for people with neither account: a one-time code
      // by mail (see `EmailSignInView`).
      Button("Continue with email") {
        message = ""
        isShowingEmailSignIn = true
      }
      .buttonStyle(.plain)
      .font(.subheadline.weight(.semibold))
      .foregroundStyle(AeroTheme.aqua)
      .disabled(isLoading)
    }
  }

  @MainActor
  private func signInWithGoogle() async {
    isLoading = true
    message = ""
    defer { isLoading = false }

    do {
      try await supabase.auth.signInWithOAuth(
        provider: .google,
        redirectTo: URL(string: "beerparty://login-callback")!,
        launchFlow: { @MainActor url in
          try await webAuthenticationSession.authenticate(
            using: url,
            callbackURLScheme: "beerparty"
          )
        }
      )
    } catch {
      // Closing Google's sheet is not an error, as with Apple's below.
      message = GoogleSignIn.isCancellation(error)
        ? ""
        : "Google sign-in failed: \(readableAuthError(error))"
    }
  }

  // Apple has signed the user in on the phone (or not); Supabase checks Apple's
  // identity token and opens the session. The rest is the same as for Google:
  // AuthViewModel hears about the new session and shows the app.
  @MainActor
  private func finishAppleSignIn(_ result: Result<ASAuthorization, Error>) async {
    let nonce = appleSignInNonce
    appleSignInNonce = nil

    switch result {
    case .failure(let error):
      // Closing Apple's sheet is not an error.
      message = AppleSignIn.isCancellation(error)
        ? ""
        : "Apple sign-in failed: \(UserFacingError.message(couldNot: "sign in", error: error))"

    case .success(let authorization):
      guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential,
            let idToken = AppleSignIn.identityToken(from: credential.identityToken),
            let nonce
      else {
        message = "Apple sign-in failed: Apple sent no sign-in token. Please try again."
        return
      }

      isLoading = true
      message = ""
      defer { isLoading = false }

      do {
        try await supabase.auth.signInWithIdToken(
          credentials: OpenIDConnectCredentials(
            provider: .apple,
            idToken: idToken,
            nonce: nonce
          )
        )
      } catch {
        message = "Apple sign-in failed: \(UserFacingError.message(couldNot: "sign in", error: error))"
      }
    }
  }

  private func readableAuthError(_ error: Error) -> String {
    let nsError = error as NSError
    if nsError.domain == ASWebAuthenticationSessionError.errorDomain && nsError.code == 1 {
      return "Authentication was canceled. If this happened automatically, check callback URL config in Supabase and Google."
    }
    return UserFacingError.message(couldNot: "sign in", error: error)
  }
}
