//
//  ProfileSetupView.swift
//  BeerParty
//
//  Created by Codex on 2/11/26.
//
import SwiftUI
import Supabase
import PhotosUI
import UIKit

struct ProfileSetupView: View {
  private enum WeightUnit: String, CaseIterable, Identifiable {
    case pounds = "lbs"
    case kilograms = "kg"

    var id: Self { self }

    var label: String {
      switch self {
      case .pounds:
        return "lbs"
      case .kilograms:
        return "kg"
      }
    }

    /// What VoiceOver says instead of "l b s".
    var spokenLabel: String {
      switch self {
      case .pounds:
        return "Pounds"
      case .kilograms:
        return "Kilograms"
      }
    }
  }

  @EnvironmentObject var authVM: AuthViewModel
  @Environment(\.dismiss) private var dismiss

  let isEditingExisting: Bool
  var onSaved: (() -> Void)?

  @State private var weightText: String = ""
  // Starts in the unit of the phone's region. The saved weight is always pounds.
  @State private var selectedWeightUnit: WeightUnit =
    WeightUnitPreference.prefersKilograms(Locale.current.measurementSystem) ? .kilograms : .pounds
  @State private var ageText: String = ""
  @State private var gender: String = ""
  @State private var shareLocationForeground = false
  @State private var shareLocationBackground = false

  @State private var profilePicPath: String?
  @State private var profilePicURL: URL?
  @State private var selectedPhotoItem: PhotosPickerItem?
  @State private var selectedPhotoData: Data?
  // "Remove my picture" was tapped; "Save Profile" takes the saved one down.
  @State private var isSavedPhotoMarkedForRemoval = false
  // Photos uploaded by a "Save" whose profile write then failed (S15).
  @State private var unsavedUploads = UnsavedPhotoUploads()

  @State private var message: String = ""
  @State private var isLoading: Bool = false
  @State private var isSigningOut: Bool = false
  // Whether the form was filled from the saved profile. On "Edit Profile" a
  // form that was not must never be saved (see `ProfileFormSave`).
  @State private var profileLoad: ProfileFormLoad = .loading

  private let genderOptions = [
    "Male",
    "Female",
    "Non-binary",
    "Prefer not to say"
  ]

  private let imageService = ProfileImageService()

  init(isEditingExisting: Bool = false, onSaved: (() -> Void)? = nil) {
    self.isEditingExisting = isEditingExisting
    self.onSaved = onSaved
  }

  var body: some View {
    NavigationStack {
      Form {
        // The picture stands free on the background, above the glass panes.
        Section {
          VStack(spacing: 10) {
            if !isEditingExisting {
              Text("A few details so that your blood alcohol estimate fits you.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.bottom, 6)
            }

            PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
              profileAvatar
            }
            // Plain, so that the app-wide glass button style cannot draw a
            // pane around the picture.
            .buttonStyle(.plain)
            .accessibilityLabel("Profile picture")
            .accessibilityHint("Opens your photos to choose a picture")

            Text(hasProfilePicture ? "Tap the picture to change it" : "Tap to add a picture")
              .font(.footnote.weight(.semibold))
              .foregroundStyle(AeroTheme.aqua)

            Text("Any photo works. It is made smaller before it is saved.")
              .font(.caption)
              .foregroundStyle(.secondary)
              .multilineTextAlignment(.center)

            // A way back after choosing: to the saved picture, or to none.
            if selectedPhotoData != nil {
              Button(ProfilePhotoChoice.removeTitle(hasSavedPhoto: profilePicURL != nil)) {
                removeChosenPhoto()
              }
              .buttonStyle(.plain)
              .font(.footnote.weight(.semibold))
              .foregroundStyle(AeroTheme.aqua)
              .padding(.top, 2)
              .disabled(isLoading)
            }

            // The saved picture can be taken down, not only replaced (S18).
            switch savedPhotoLine {
            case .nothing:
              EmptyView()
            case .offerRemoval:
              Button(ProfilePhotoChoice.removeSavedTitle) {
                isSavedPhotoMarkedForRemoval = true
                message = ""
              }
              .buttonStyle(.plain)
              .font(.footnote.weight(.semibold))
              .foregroundStyle(AeroTheme.aqua)
              .padding(.top, 2)
              .disabled(isLoading)
            case .removalPending:
              Text(ProfilePhotoChoice.removalNote)
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
              Button(ProfilePhotoChoice.keepSavedTitle) {
                isSavedPhotoMarkedForRemoval = false
              }
              .buttonStyle(.plain)
              .font(.footnote.weight(.semibold))
              .foregroundStyle(AeroTheme.aqua)
              .disabled(isLoading)
            }
          }
          .frame(maxWidth: .infinity)
          .padding(.vertical, 6)
          .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
          .listRowBackground(Color.clear)
        }

        Section {
          TextField("Weight (\(selectedWeightUnit.label))", text: $weightText)
            .keyboardType(.decimalPad)

          if let weightLimitMessage {
            Text(weightLimitMessage)
              .font(.footnote)
              .foregroundStyle(AeroTheme.coral)
          }

          // The app's own control, as on the graph's "2h / 5h / All"; the
          // system's segmented control is a grey bar on the glass row.
          AeroSegmentedControl<WeightUnit>(
            title: "Weight unit",
            options: WeightUnit.allCases.map { unit in
              AeroSegmentedControl<WeightUnit>.Option(
                value: unit,
                label: unit.label,
                spokenLabel: unit.spokenLabel
              )
            },
            selection: $selectedWeightUnit
          )
          .onChange(of: selectedWeightUnit) { previousUnit, nextUnit in
            convertDisplayedWeight(from: previousUnit, to: nextUnit)
          }

          TextField("Age", text: $ageText)
            .keyboardType(.numberPad)

          if let ageLimitMessage {
            Text(ageLimitMessage)
              .font(.footnote)
              .foregroundStyle(AeroTheme.coral)
          }

          Picker("Gender", selection: $gender) {
            ForEach(genderOptions, id: \.self) { option in
              Text(option)
            }
          }
        } header: {
          Text("Profile")
        } footer: {
          Text("Your weight, age and gender are used to estimate your blood alcohol level.")
        }
        .aeroRows()

        Section("Location Sharing") {
          Toggle("Share location in foreground", isOn: $shareLocationForeground)
            .onChange(of: shareLocationForeground) { _, isEnabled in
              if !isEnabled {
                shareLocationBackground = false
              }
            }

          Toggle("Share location in background", isOn: $shareLocationBackground)
            .disabled(!shareLocationForeground)

          Text("Background sharing works only when foreground sharing is enabled.")
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
        .aeroRows()

        if !message.isEmpty {
          Section {
            Text(message)
              .font(.footnote)
              .foregroundStyle(.secondary)
          }
          .aeroRows()
        }

        // "Edit Profile" whose saved profile did not arrive: the form is
        // empty and must not be saved. Its own pane, so that no other
        // message can take the way out off the screen.
        if ProfileFormSave.offersRetry(isEditingExisting: isEditingExisting, load: profileLoad) {
          Section {
            Text(ProfileFormSave.loadFailedMessage)
              .font(.footnote)
              .foregroundStyle(.secondary)

            Button("Try again") {
              Task { await loadProfile() }
            }
            .buttonStyle(.plain)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(AeroTheme.aqua)
          }
          .aeroRows()
        }

        // The one main action of the screen: the glossy button, on its own
        // below the panes.
        Section {
          Button(isLoading ? "Saving..." : "Save Profile") {
            Task { await saveProfile() }
          }
          .buttonStyle(AeroGlossButtonStyle())
          .disabled(isLoading || !canSubmit || !maySaveForm)
          .listRowInsets(EdgeInsets())
          .listRowBackground(Color.clear)
        }

        // First-time setup only. Signing in another way than last time (Apple
        // instead of Google, another address) makes a new, empty account,
        // which lands here. Without this the only way on was to fill in a
        // profile for an account nobody wanted.
        if !isEditingExisting {
          Section {
            Button(isSigningOut ? "Signing out..." : "Not the account you meant? Sign out") {
              Task { await signOut() }
            }
            .buttonStyle(.plain)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(isLoading || isSigningOut ? Color.secondary : AeroTheme.aqua)
            .frame(maxWidth: .infinity, alignment: .center)
            .disabled(isLoading || isSigningOut)
            .listRowBackground(Color.clear)
          }
        }
      }
      // The Aero look of the hub (issue #71): the rounded typeface, and the
      // form's own grey background away so the glass rows lie on the Aero
      // background.
      .fontDesign(.rounded)
      .scrollContentBackground(.hidden)
      .background {
        AeroBackground()
      }
      .navigationTitle(isEditingExisting ? "Edit Profile" : "Your Profile")
      .navigationBarTitleDisplayMode(.inline)
      .task {
        await loadExistingProfileIfAvailable()
      }
      .onChange(of: selectedPhotoItem) { _, newItem in
        guard let newItem else { return }
        Task { await loadSelectedPhoto(item: newItem) }
      }
    }
  }

  private var profileAvatar: some View {
    Group {
      if let selectedPhotoData, let image = UIImage(data: selectedPhotoData) {
        Image(uiImage: image)
          .resizable()
      } else if let profilePicURL, !isSavedPhotoMarkedForRemoval {
        AsyncImage(url: profilePicURL) { phase in
          switch phase {
          case .success(let image):
            image.resizable()
          default:
            Image(systemName: "person.crop.circle.fill")
              .resizable()
              .symbolRenderingMode(.hierarchical)
          }
        }
      } else {
        Image(systemName: "person.crop.circle.fill")
          .resizable()
          .symbolRenderingMode(.hierarchical)
      }
    }
    .scaledToFill()
    .frame(width: 104, height: 104)
    .clipShape(Circle())
    .overlay(
      // A ring of light around the picture, aqua running into blue.
      Circle()
        .strokeBorder(
          LinearGradient(
            colors: [AeroTheme.aqua, AeroTheme.sky],
            startPoint: .top,
            endPoint: .bottom
          ),
          lineWidth: 3
        )
    )
    .shadow(color: AeroTheme.aqua.opacity(0.35), radius: 12, x: 0, y: 4)
    .overlay(alignment: .bottomTrailing) {
      // Says "this can be changed" without a word.
      Image(systemName: "camera.fill")
        .font(.system(size: 13, weight: .semibold))
        .foregroundStyle(.white)
        .frame(width: 30, height: 30)
        .background(
          LinearGradient(
            colors: [AeroTheme.buttonTop, AeroTheme.buttonBottom],
            startPoint: .top,
            endPoint: .bottom
          ),
          in: Circle()
        )
        .overlay(Circle().strokeBorder(Color.white.opacity(0.55), lineWidth: 1))
        .accessibilityHidden(true)
    }
  }

  /// True when there is a picture to show: one just chosen, or a saved one.
  private var hasProfilePicture: Bool {
    selectedPhotoData != nil || (profilePicURL != nil && !isSavedPhotoMarkedForRemoval)
  }

  private var savedPhotoLine: ProfilePhotoChoice.SavedPhotoLine {
    ProfilePhotoChoice.savedPhotoLine(
      hasSavedPhoto: profilePicURL != nil,
      hasChosenPhoto: selectedPhotoData != nil,
      isMarkedForRemoval: isSavedPhotoMarkedForRemoval
    )
  }

  /// False on "Edit Profile" until the saved profile has filled the form.
  private var maySaveForm: Bool {
    ProfileFormSave.maySave(isEditingExisting: isEditingExisting, load: profileLoad)
  }

  private var canSubmit: Bool {
    guard backendWeightPounds != nil else { return false }
    guard let age = Int(ageText), age > 0 else { return false }
    guard weightLimitMessage == nil, ageLimitMessage == nil else { return false }
    return !gender.isEmpty
  }

  // A slip such as 750 instead of 75 kg: shown under the field, in the unit
  // the user is typing in.
  private var weightLimitMessage: String? {
    ProfileInputLimits.weightMessage(
      entered: DecimalInput.parse(weightText),
      inKilograms: selectedWeightUnit == .kilograms
    )
  }

  private var ageLimitMessage: String? {
    ProfileInputLimits.ageMessage(age: Int(ageText))
  }

  private var backendWeightPounds: Double? {
    guard let enteredWeight = DecimalInput.parse(weightText), enteredWeight > 0 else { return nil }
    switch selectedWeightUnit {
    case .pounds:
      return enteredWeight
    case .kilograms:
      return enteredWeight * 2.20462
    }
  }

  private func convertDisplayedWeight(from previousUnit: WeightUnit, to nextUnit: WeightUnit) {
    guard previousUnit != nextUnit,
          let displayedWeight = DecimalInput.parse(weightText),
          displayedWeight > 0 else {
      return
    }

    let weightInPounds: Double
    switch previousUnit {
    case .pounds:
      weightInPounds = displayedWeight
    case .kilograms:
      weightInPounds = displayedWeight * 2.20462
    }

    let convertedWeight: Double
    switch nextUnit {
    case .pounds:
      convertedWeight = weightInPounds
    case .kilograms:
      convertedWeight = weightInPounds / 2.20462
    }

    weightText = formattedWeight(convertedWeight, unit: nextUnit)
  }

  private func formattedWeight(_ weight: Double, unit: WeightUnit) -> String {
    switch unit {
    case .pounds:
      return String(format: "%.0f", weight)
    case .kilograms:
      return String(format: "%.1f", weight)
    }
  }

  @MainActor
  private func loadExistingProfileIfAvailable() async {
    guard gender.isEmpty else { return }
    gender = genderOptions.first ?? ""
    await loadProfile()
  }

  /// Fills the form from the saved profile. Also behind "Try again".
  @MainActor
  private func loadProfile() async {
    profileLoad = .loading

    guard let userId = authVM.userId else {
      profileLoad = .failed
      return
    }

    do {
      let profile: UserProfile = try await supabase
        .from("profiles")
        .select("id,weight,age,gender,profile_pic_path,share_location_foreground,share_location_background")
        .eq("id", value: userId)
        .single()
        .execute()
        .value

      weightText = WeightUnitPreference.displayText(
        pounds: profile.weight,
        inKilograms: selectedWeightUnit == .kilograms
      )
      ageText = String(profile.age)
      gender = profile.gender
      shareLocationForeground = profile.shareLocationForeground
      shareLocationBackground = profile.shareLocationBackground
      profilePicPath = profile.profilePicPath
      profilePicURL = imageService.publicImageURL(for: profile.profilePicPath)
      profileLoad = .loaded
    } catch {
      // First-time setup always lands here: there is no profile yet. On
      // "Edit Profile" the pane with "Try again" appears.
      profileLoad = .failed
    }
  }

  @MainActor
  private func loadSelectedPhoto(item: PhotosPickerItem) async {
    // The picker is emptied again whatever happens, so that the same photo
    // can be chosen a second time (after "remove", or after a failed read).
    defer { selectedPhotoItem = nil }
    do {
      guard let data = try await item.loadTransferable(type: Data.self) else {
        message = "Could not read the selected photo."
        return
      }
      selectedPhotoData = data
      // A new picture replaces the saved one; "remove" is no longer meant.
      isSavedPhotoMarkedForRemoval = false
      message = ""
    } catch {
      message = UserFacingError.message(couldNot: "load the photo", error: error)
    }
  }

  /// Forgets the photo that was chosen but not saved yet, and any message
  /// about it. The picture shown is again the saved one, or the placeholder.
  @MainActor
  private func removeChosenPhoto() {
    selectedPhotoData = nil
    selectedPhotoItem = nil
    message = ""
  }

  @MainActor
  private func signOut() async {
    isSigningOut = true
    message = ""
    defer { isSigningOut = false }

    do {
      // RootView shows the login screen once the session is gone.
      try await authVM.signOut()
    } catch {
      message = UserFacingError.message(couldNot: "sign out", error: error)
    }
  }

  @MainActor
  private func saveProfile() async {
    isLoading = true
    message = ""
    defer { isLoading = false }

    guard let userId = authVM.userId else {
      message = "No active session. Please sign in again."
      return
    }

    // The button is off in this case; this is the same check once more,
    // right before the write that would replace the saved profile.
    guard maySaveForm else { return }

    guard let weight = backendWeightPounds, let age = Int(ageText), age > 0,
          weightLimitMessage == nil, ageLimitMessage == nil
    else {
      message = "Please enter a valid weight and age."
      return
    }

    // "Remove my picture" and no other picture chosen since: the profile
    // is written without one and the file deleted afterwards.
    let removesPhoto = savedPhotoLine == .removalPending
    var nextProfilePicPath = removesPhoto ? nil : profilePicPath
    // The chosen photo and where it lies in the bucket, for the case that
    // the profile write below fails.
    var chosenPhotoUpload: (photo: Data, path: String)?

    if let selectedPhotoData {
      if let alreadyUploaded = unsavedUploads.pathToReuse(for: selectedPhotoData) {
        // The last try uploaded this photo and then failed to save the
        // profile. Use that file; do not upload it under one more name.
        nextProfilePicPath = alreadyUploaded
        chosenPhotoUpload = (selectedPhotoData, alreadyUploaded)
      } else {
        do {
          let normalized = try imageService.normalizeForUpload(selectedPhotoData)
          let uploadedPath = try await imageService.uploadProfileImage(normalized, userId: userId)
          nextProfilePicPath = uploadedPath
          chosenPhotoUpload = (selectedPhotoData, uploadedPath)
        } catch {
          message = UserFacingError.message(couldNot: "upload your profile photo", error: error)
          return
        }
      }
    }

    let profile = UserProfile(
      id: userId,
      weight: weight,
      age: age,
      gender: gender,
      profilePicPath: nextProfilePicPath,
      shareLocationForeground: shareLocationForeground,
      shareLocationBackground: shareLocationForeground && shareLocationBackground
    )

    do {
      try await supabase
        .from("profiles")
        .upsert(ProfileSaveRequest(profile: profile, removesPhoto: removesPhoto))
        .execute()

      // The profile now points at the new photo, so the one before it can
      // go, and with it the files of earlier tries that failed.
      var outdated = unsavedUploads.leftovers(saved: nextProfilePicPath, userID: userId)
      if let replaced = ProfilePhotoPath.replacedPath(
        old: profilePicPath,
        new: nextProfilePicPath,
        userID: userId
      ), !outdated.contains(replaced) {
        outdated.append(replaced)
      }
      if removesPhoto,
         let removed = ProfilePhotoPath.removedPath(old: profilePicPath, userID: userId),
         !outdated.contains(removed) {
        outdated.append(removed)
      }
      for path in outdated {
        await imageService.removeProfileImage(path: path)
      }
      unsavedUploads = UnsavedPhotoUploads()
      profilePicPath = nextProfilePicPath
      if removesPhoto {
        profilePicURL = nil
        isSavedPhotoMarkedForRemoval = false
      }

      await authVM.refreshProfileState()
      onSaved?()

      if isEditingExisting {
        dismiss()
      }
    } catch {
      // The photo is in the bucket, the profile does not point at it. Keep
      // its place for the next tap on "Save".
      if let chosenPhotoUpload {
        unsavedUploads.saveFailed(photo: chosenPhotoUpload.photo, path: chosenPhotoUpload.path)
      }
      message = UserFacingError.message(couldNot: "save your profile", error: error)
    }
  }
}
