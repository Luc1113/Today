import SwiftUI

struct WelcomeView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var authStateManager: AuthStateManager
    @StateObject private var authService = AuthenticationService()

    @State private var isSignUp = true
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var username = ""
    @State private var displayName = ""

    @State private var showError = false
    @State private var errorMessage = ""
    @State private var showProfileSetup = false

    var body: some View {
        NavigationStack {
            ScrollView {
                    VStack(spacing: 32) {
                        Spacer()
                            .frame(height: 20)

                        // Title
                        Text(isSignUp ? "Create Account" : "Welcome Back")
                            .font(.custom("BebasNeue-Regular", size: 42))
                            .foregroundColor(.white)

                        // Form card
                        VStack(spacing: 20) {
                            // Email field
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Email")
                                    .font(.subheadline)
                                    .foregroundColor(.white.opacity(0.7))

                                TextField("", text: $email)
                                    .textInputAutocapitalization(.never)
                                    .keyboardType(.emailAddress)
                                    .autocorrectionDisabled()
                                    .padding()
                                    .background(Color.white.opacity(0.1))
                                    .cornerRadius(12)
                                    .foregroundColor(.white)
                            }

                            // Password field
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Password")
                                    .font(.subheadline)
                                    .foregroundColor(.white.opacity(0.7))

                                SecureField("", text: $password)
                                    .textInputAutocapitalization(.never)
                                    .autocorrectionDisabled()
                                    .padding()
                                    .background(Color.white.opacity(0.1))
                                    .cornerRadius(12)
                                    .foregroundColor(.white)
                            }

                            // Sign up only fields
                            if isSignUp {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Confirm Password")
                                        .font(.subheadline)
                                        .foregroundColor(.white.opacity(0.7))

                                    SecureField("", text: $confirmPassword)
                                        .textInputAutocapitalization(.never)
                                        .autocorrectionDisabled()
                                        .padding()
                                        .background(Color.white.opacity(0.1))
                                        .cornerRadius(12)
                                        .foregroundColor(.white)
                                }

                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Username")
                                        .font(.subheadline)
                                        .foregroundColor(.white.opacity(0.7))

                                    TextField("", text: $username)
                                        .textInputAutocapitalization(.never)
                                        .autocorrectionDisabled()
                                        .padding()
                                        .background(Color.white.opacity(0.1))
                                        .cornerRadius(12)
                                        .foregroundColor(.white)

                                    Text("3-20 characters, lowercase only")
                                        .font(.caption)
                                        .foregroundColor(.white.opacity(0.5))
                                }

                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Display Name")
                                        .font(.subheadline)
                                        .foregroundColor(.white.opacity(0.7))

                                    TextField("", text: $displayName)
                                        .autocorrectionDisabled()
                                        .padding()
                                        .background(Color.white.opacity(0.1))
                                        .cornerRadius(12)
                                        .foregroundColor(.white)
                                }
                            }

                            // Submit button
                            Button(action: handleSubmit) {
                                HStack {
                                    if authService.isLoading {
                                        ProgressView()
                                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                    } else {
                                        Spacer()
                                        Text(isSignUp ? "Sign Up" : "Sign In")
                                            .font(.headline)
                                            .foregroundColor(.white)
                                        Spacer()
                                    }
                                }
                                .padding()
                                .background(
                                    LinearGradient(
                                        colors: [
                                            Color(red: 0.38, green: 0.75, blue: 0.40),
                                            Color(red: 0.60, green: 0.84, blue: 0.56)
                                        ],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .cornerRadius(16)
                            }
                            .disabled(authService.isLoading)
                            .padding(.top, 8)

                            // Toggle sign in/up
                            Button(action: {
                                withAnimation {
                                    isSignUp.toggle()
                                    clearFields()
                                }
                            }) {
                                Text(isSignUp ? "Already have an account? Sign In" : "Don't have an account? Sign Up")
                                    .font(.subheadline)
                                    .foregroundColor(.white.opacity(0.7))
                            }
                        }
                        .padding(24)
                        .background(.ultraThinMaterial.opacity(0.8).blendMode(.overlay))
                        .clipShape(RoundedRectangle(cornerRadius: 24))
                        .shadow(color: Color.black.opacity(0.2), radius: 20, x: 0, y: 10)
                        .padding(.horizontal, 24)

                        Spacer()
                    }
                }
            .background(
                LinearGradient(
                    colors: [
                        Color(red: 0.05, green: 0.05, blue: 0.1),
                        Color(red: 0.1, green: 0.05, blue: 0.15)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
            )
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") {
                        dismiss()
                    }
                    .foregroundColor(.white)
                }
            }
            .alert("Error", isPresented: $showError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage)
            }
            .sheet(isPresented: $showProfileSetup) {
                ProfileSetupView()
            }
        }
    }

    // MARK: - Actions
    private func handleSubmit() {
        Task {
            await MainActor.run {
                authService.isLoading = true
            }

            do {
                if isSignUp {
                    // Validate passwords match
                    guard password == confirmPassword else {
                        throw AuthError.weakPassword
                    }

                    print("🔵 Starting signup for email: \(email), username: \(username)")
                    _ = try await authService.signUp(
                        email: email,
                        password: password,
                        username: username,
                        displayName: displayName
                    )
                    print("✅ Signup successful!")

                    await MainActor.run {
                        dismiss()
                    }
                } else {
                    print("🔵 Starting sign in for email: \(email)")
                    try await authService.signIn(email: email, password: password)
                    print("✅ Sign in successful!")

                    await MainActor.run {
                        dismiss()
                    }
                }
            } catch let error as NSError {
                print("❌ Auth error occurred:")
                print("   Domain: \(error.domain)")
                print("   Code: \(error.code)")
                print("   Description: \(error.localizedDescription)")
                print("   User Info: \(error.userInfo)")

                await MainActor.run {
                    // Provide more user-friendly error messages
                    if error.domain == "FIRAuthErrorDomain" {
                        switch error.code {
                        case 17026: // ERROR_WEAK_PASSWORD
                            errorMessage = "Password should be at least 6 characters"
                        case 17007: // ERROR_EMAIL_ALREADY_IN_USE
                            errorMessage = "Email is already in use"
                        case 17008: // ERROR_INVALID_EMAIL
                            errorMessage = "Invalid email address"
                        case 17999: // ERROR_INTERNAL_ERROR
                            errorMessage = "Internal error. Check your Firebase configuration and ensure GoogleService-Info.plist is properly added."
                        default:
                            errorMessage = error.localizedDescription
                        }
                    } else {
                        errorMessage = error.localizedDescription
                    }
                    showError = true
                    authService.isLoading = false
                }
            } catch {
                print("❌ Unknown error: \(error)")
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    showError = true
                    authService.isLoading = false
                }
            }
        }
    }

    private func clearFields() {
        email = ""
        password = ""
        confirmPassword = ""
        username = ""
        displayName = ""
    }
}
