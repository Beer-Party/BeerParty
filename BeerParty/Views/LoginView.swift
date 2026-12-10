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
  @State private var isAtLeast18 = false
  @State private var acceptsNoDrinkDrive = false
  @State private var acceptsNoOverintoxicationDanger = false
  @State private var acceptsCareForLobbyMembers = false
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

            confirmations

            signInButtons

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

  /// The age question and the three promises. Sign-in stays off until all
  /// four are switched on.
  private var confirmations: some View {
    VStack(alignment: .leading, spacing: 12) {
      Toggle("I confirm I am at least 18 years old.", isOn: $isAtLeast18)

      Text("This app does not provide medically accurate information about how intoxicated you are.")
        .font(.footnote)
        .foregroundStyle(.secondary)

      Divider()
        .overlay(Color.white.opacity(0.14))

      Text("Accept the following requirements before using the App:")
        .font(.footnote.weight(.semibold))
        .foregroundStyle(.secondary)

      Toggle("1. I will not drink and drive.", isOn: $acceptsNoDrinkDrive)
        .disabled(!isAtLeast18)
      Toggle("2. I will not become a danger to myself or others by way of overintoxication.", isOn: $acceptsNoOverintoxicationDanger)
        .disabled(!isAtLeast18)
      Toggle("3. I will look after other members within my lobby and ensure their safety.", isOn: $acceptsCareForLobbyMembers)
        .disabled(!isAtLeast18)
    }
    .font(.subheadline)
    .tint(AeroTheme.leaf)
    .padding(16)
    .aeroCard()
  }

  private var signInButtons: some View {
    VStack(spacing: 14) {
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
      .disabled(isLoading || !canProceedToLogin)
      .opacity(canProceedToLogin ? 1 : 0.5)

      Button(isLoading ? "Signing in..." : "Continue with Google") {
        Task { await signInWithGoogle() }
      }
      .buttonStyle(LiquidGlassButtonStyle())
      .foregroundStyle(.white)
      .font(.headline)
      .disabled(isLoading || !canProceedToLogin)
      .opacity(canProceedToLogin ? 1 : 0.5)

      // A third way in, for people with neither account: a one-time code
      // by mail (see `EmailSignInView`).
      Button("Continue with email") {
        message = ""
        isShowingEmailSignIn = true
      }
      .buttonStyle(.plain)
      .font(.subheadline.weight(.semibold))
      .foregroundStyle(AeroTheme.aqua)
      .disabled(isLoading || !canProceedToLogin)
      .opacity(canProceedToLogin ? 1 : 0.5)

      if !canProceedToLogin {
        Text("Switch on the four confirmations above to sign in.")
          .font(.footnote)
          .foregroundStyle(.secondary)
          .multilineTextAlignment(.center)
      }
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

  private var canProceedToLogin: Bool {
    isAtLeast18
      && acceptsNoDrinkDrive
      && acceptsNoOverintoxicationDanger
      && acceptsCareForLobbyMembers
  }

  private func readableAuthError(_ error: Error) -> String {
    let nsError = error as NSError
    if nsError.domain == ASWebAuthenticationSessionError.errorDomain && nsError.code == 1 {
      return "Authentication was canceled. If this happened automatically, check callback URL config in Supabase and Google."
    }
    return UserFacingError.message(couldNot: "sign in", error: error)
  }
}
