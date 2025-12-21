//
//  ProfileView.swift
//  FAULT
//
//  User profile view with stats and settings
//

import SwiftUI

struct ProfileView: View {
    @EnvironmentObject var userManager: UserManager
    @EnvironmentObject var authManager: AuthManager
    @State private var showSettings = false
    @State private var showEditProfile = false
    
    var body: some View {
        ZStack(alignment: .top) {
            ScrollView {
                VStack(spacing: 20) {
                    // Spacer for header
                    Color.clear.frame(height: 60)
                    
                    // Profile Header Actions
                    ProfileHeaderActions(
                        onEdit: { showEditProfile = true },
                        onSettings: { showSettings = true }
                    )
                    
                    // Profile Avatar & Info
                    ProfileAvatarSection()
                    
                    // Stats Cards
                    ProfileStatsCards()
                    
                    // VIP Progress
                    ProfileVIPCard()
                    
                    // High Scores
                    ProfileHighScores()
                    
                    // Bottom padding
                    Color.clear.frame(height: 100)
                }
                .padding(.horizontal, 16)
            }
            
            // Currency Header
            CurrencyHeader()
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
                .environmentObject(authManager)
        }
        .sheet(isPresented: $showEditProfile) {
            EditProfileView()
        }
    }
}

// MARK: - Profile Header Actions

struct ProfileHeaderActions: View {
    let onEdit: () -> Void
    let onSettings: () -> Void
    
    var body: some View {
        HStack {
            Button(action: onEdit) {
                HStack(spacing: 4) {
                    Image(systemName: "pencil")
                        .font(.subheadline)
                    Text("Edit")
                        .font(.subheadline)
                }
                .foregroundColor(AppTheme.textSecondary)
            }
            
            Spacer()
            
            Button(action: onSettings) {
                HStack(spacing: 4) {
                    Image(systemName: "gearshape.fill")
                        .font(.subheadline)
                    Text("Settings")
                        .font(.subheadline)
                }
                .foregroundColor(AppTheme.textSecondary)
            }
        }
    }
}

// MARK: - Profile Avatar Section

struct ProfileAvatarSection: View {
    @EnvironmentObject var userManager: UserManager
    
    var body: some View {
        VStack(spacing: 12) {
            // Avatar
            ZStack {
                if let imageData = userManager.currentUser.profileImageData,
                   let uiImage = UIImage(data: imageData) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 100, height: 100)
                        .clipShape(Circle())
                } else {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [AppTheme.primaryBlue, AppTheme.accentBlue],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 100, height: 100)
                    
                    Image(systemName: "person.fill")
                        .font(.system(size: 50))
                        .foregroundColor(.white)
                }
            }
            
            // Username
            Text(userManager.currentUser.username)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(AppTheme.textPrimary)
            
            // Join Date
            Text(userManager.currentUser.formattedJoinDate)
                .font(.subheadline)
                .foregroundColor(AppTheme.textSecondary)
        }
    }
}

// MARK: - Profile Stats Cards

struct ProfileStatsCards: View {
    @EnvironmentObject var userManager: UserManager
    
    var body: some View {
        HStack(spacing: 12) {
            ProfileStatCard(
                iconName: "gamecontroller.fill",
                value: "\(userManager.currentUser.gamesPlayed)",
                label: "Games Played",
                color: AppTheme.primaryBlue
            )
            
            ProfileStatCard(
                iconName: "person.2.fill",
                value: "\(userManager.currentUser.totalWins)",
                label: "Total Wins",
                color: AppTheme.accentBlue
            )
            
            ProfileStatCard(
                iconName: "dollarsign.circle.fill",
                value: String(format: "$%.2f", userManager.currentUser.biggestPrize),
                label: "Biggest Prize",
                color: AppTheme.cashColor
            )
        }
    }
}

struct ProfileStatCard: View {
    let iconName: String
    let value: String
    let label: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.2))
                    .frame(width: 44, height: 44)
                
                Image(systemName: iconName)
                    .font(.title3)
                    .foregroundColor(color)
            }
            
            Text(value)
                .font(.title3)
                .fontWeight(.bold)
                .foregroundColor(AppTheme.textPrimary)
            
            Text(label)
                .font(.caption)
                .foregroundColor(AppTheme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(AppTheme.cardBackground)
        .cornerRadius(16)
    }
}

// MARK: - Profile VIP Card

struct ProfileVIPCard: View {
    @EnvironmentObject var userManager: UserManager
    
    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Become a FAULT VIP")
                    .font(.headline)
                    .foregroundColor(AppTheme.textPrimary)
                
                Spacer()
                
                // VIP Badge placeholder
                ZStack {
                    Circle()
                        .fill(AppTheme.goldColor.opacity(0.3))
                        .frame(width: 50, height: 50)
                    
                    Image(systemName: "hexagon.fill")
                        .font(.title)
                        .foregroundColor(AppTheme.goldColor)
                        .overlay(
                            Text("1")
                                .font(.caption)
                                .fontWeight(.bold)
                                .foregroundColor(.black)
                        )
                }
            }
            
            HStack {
                Text("Wagers")
                    .font(.subheadline)
                    .foregroundColor(AppTheme.textSecondary)
                
                // Progress bar
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(AppTheme.backgroundSecondary)
                            .frame(height: 8)
                        
                        RoundedRectangle(cornerRadius: 4)
                            .fill(AppTheme.primaryBlue)
                            .frame(width: geometry.size.width * userManager.currentUser.vipProgressPercentage, height: 8)
                    }
                }
                .frame(height: 8)
                
                Text(String(format: "$%.2f / $%.0f", userManager.currentUser.vipProgress, userManager.currentUser.vipTarget))
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
            }
        }
        .padding(16)
        .background(
            LinearGradient(
                colors: [AppTheme.goldColor.opacity(0.15), AppTheme.cardBackground],
                startPoint: .leading,
                endPoint: .trailing
            )
        )
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(AppTheme.goldColor.opacity(0.3), lineWidth: 1)
        )
    }
}

// MARK: - Profile High Scores

struct ProfileHighScores: View {
    @EnvironmentObject var userManager: UserManager
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("High Scores")
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(AppTheme.textPrimary)
            
            if userManager.currentUser.highScores.isEmpty {
                EmptyHighScoresView()
            } else {
                ForEach(userManager.currentUser.highScores) { highScore in
                    HighScoreRow(highScore: highScore)
                }
            }
        }
    }
}

struct EmptyHighScoresView: View {
    var body: some View {
        HStack {
            Image(systemName: "trophy")
                .font(.title)
                .foregroundColor(AppTheme.textMuted)
            
            VStack(alignment: .leading, spacing: 4) {
                Text("No high scores yet")
                    .font(.subheadline)
                    .foregroundColor(AppTheme.textSecondary)
                
                Text("Play games to set your records!")
                    .font(.caption)
                    .foregroundColor(AppTheme.textMuted)
            }
            
            Spacer()
        }
        .padding(16)
        .background(AppTheme.cardBackground)
        .cornerRadius(16)
    }
}

struct HighScoreRow: View {
    let highScore: HighScore
    
    var body: some View {
        HStack(spacing: 12) {
            // Game icon placeholder
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(AppTheme.primaryBlue.opacity(0.2))
                    .frame(width: 60, height: 60)
                
                Image(systemName: highScore.gameIconName)
                    .font(.title2)
                    .foregroundColor(AppTheme.primaryBlue)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(highScore.gameName)
                    .font(.headline)
                    .foregroundColor(AppTheme.textPrimary)
                
                Text("\(highScore.score)")
                    .font(.subheadline)
                    .foregroundColor(AppTheme.textSecondary)
            }
            
            Spacer()
            
            // Percentile badge
            HStack(spacing: 4) {
                Image(systemName: "star.fill")
                    .font(.caption)
                    .foregroundColor(AppTheme.goldColor)
                
                Text(highScore.formattedPercentile)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(AppTheme.goldColor)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(AppTheme.goldColor.opacity(0.15))
            .cornerRadius(12)
        }
        .padding(12)
        .background(AppTheme.cardBackground)
        .cornerRadius(16)
    }
}

// MARK: - Settings View

struct SettingsView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var authManager: AuthManager
    @EnvironmentObject var userManager: UserManager
    @State private var showSignOutConfirm = false
    @State private var showWallet = false
    
    var body: some View {
        NavigationView {
            List {
                Section("Account") {
                    SettingsRow(iconName: "person.fill", title: "Account Info", color: AppTheme.primaryBlue)
                    SettingsRow(iconName: "lock.fill", title: "Security", color: AppTheme.primaryBlue)
                    Button(action: { showWallet = true }) {
                        SettingsRow(iconName: "creditcard.fill", title: "Payment Methods", color: AppTheme.cashColor)
                    }
                }
                
                Section("Wallet") {
                    Button(action: { showWallet = true }) {
                        HStack(spacing: 12) {
                            Image(systemName: "bitcoinsign.circle.fill")
                                .font(.body)
                                .foregroundColor(.orange)
                                .frame(width: 24)
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Crypto Wallet")
                                    .foregroundColor(AppTheme.textPrimary)
                                Text("Bitcoin, Ethereum, BNB, Solana")
                                    .font(.caption)
                                    .foregroundColor(AppTheme.textMuted)
                            }
                            
                            Spacer()
                            
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundColor(AppTheme.textMuted)
                        }
                    }
                    
                    Button(action: { showWallet = true }) {
                        SettingsRow(iconName: "arrow.down.circle.fill", title: "Deposit Crypto", color: AppTheme.successGreen)
                    }
                    
                    Button(action: { showWallet = true }) {
                        SettingsRow(iconName: "arrow.up.circle.fill", title: "Withdraw Funds", color: AppTheme.warningOrange)
                    }
                }
                
                Section("Preferences") {
                    SettingsRow(iconName: "bell.fill", title: "Notifications", color: AppTheme.warningOrange)
                    SettingsRow(iconName: "speaker.wave.2.fill", title: "Sound", color: AppTheme.accentBlue)
                    SettingsRow(iconName: "globe", title: "Language", color: AppTheme.successGreen)
                }
                
                Section("Support") {
                    SettingsRow(iconName: "questionmark.circle.fill", title: "Help Center", color: AppTheme.textSecondary)
                    SettingsRow(iconName: "envelope.fill", title: "Contact Us", color: AppTheme.textSecondary)
                    SettingsRow(iconName: "doc.text.fill", title: "Terms of Service", color: AppTheme.textSecondary)
                    SettingsRow(iconName: "hand.raised.fill", title: "Privacy Policy", color: AppTheme.textSecondary)
                }
                
                Section {
                    Button(action: { showSignOutConfirm = true }) {
                        HStack {
                            Spacer()
                            Text("Sign Out")
                                .foregroundColor(AppTheme.errorRed)
                            Spacer()
                        }
                    }
                }
            }
            .alert("Sign Out", isPresented: $showSignOutConfirm) {
                Button("Cancel", role: .cancel) { }
                Button("Sign Out", role: .destructive) {
                    authManager.signOut()
                    dismiss()
                }
            } message: {
                Text("Are you sure you want to sign out?")
            }
            .listStyle(.insetGrouped)
            .background(AppTheme.backgroundPrimary)
            .onAppear {
                // iOS 15 compatible way to hide list background
                UITableView.appearance().backgroundColor = .clear
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundColor(AppTheme.primaryBlue)
                }
            }
            .sheet(isPresented: $showWallet) {
                WalletView()
                    .environmentObject(userManager)
            }
        }
    }
}

struct SettingsRow: View {
    let iconName: String
    let title: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: iconName)
                .font(.body)
                .foregroundColor(color)
                .frame(width: 24)
            
            Text(title)
                .foregroundColor(AppTheme.textPrimary)
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundColor(AppTheme.textMuted)
        }
    }
}

// MARK: - Edit Profile View

struct EditProfileView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var userManager: UserManager
    @State private var username: String = ""
    @State private var selectedImageData: Data?
    @State private var showImagePicker = false
    
    var body: some View {
        NavigationView {
            VStack(spacing: 24) {
                // Avatar with photo selection
                Button(action: {
                    showImagePicker = true
                }) {
                    ZStack {
                        if let imageData = selectedImageData ?? userManager.currentUser.profileImageData,
                           let uiImage = UIImage(data: imageData) {
                            Image(uiImage: uiImage)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 120, height: 120)
                                .clipShape(Circle())
                        } else {
                            Circle()
                                .fill(
                                    LinearGradient(
                                        colors: [AppTheme.primaryBlue, AppTheme.accentBlue],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 120, height: 120)
                            
                            Image(systemName: "person.fill")
                                .font(.system(size: 60))
                                .foregroundColor(.white)
                        }
                        
                        // Edit button overlay
                        Circle()
                            .fill(AppTheme.primaryBlue)
                            .frame(width: 36, height: 36)
                            .overlay(
                                Image(systemName: "camera.fill")
                                    .font(.caption)
                                    .foregroundColor(.white)
                            )
                            .offset(x: 40, y: 40)
                    }
                }
                .padding(.top, 20)
                
                // Username field
                VStack(alignment: .leading, spacing: 8) {
                    Text("Username")
                        .font(.subheadline)
                        .foregroundColor(AppTheme.textSecondary)
                    
                    TextField("Enter username", text: $username)
                        .textFieldStyle(.plain)
                        .padding()
                        .background(AppTheme.cardBackground)
                        .cornerRadius(12)
                        .foregroundColor(AppTheme.textPrimary)
                }
                .padding(.horizontal, 20)
                
                Spacer()
                
                // Save button
                Button(action: {
                    if !username.isEmpty {
                        userManager.currentUser.username = username
                    }
                    if let imageData = selectedImageData {
                        userManager.currentUser.profileImageData = imageData
                    }
                    dismiss()
                }) {
                    Text("Save Changes")
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(AppTheme.primaryBlue)
                        )
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
            .background(AppTheme.backgroundPrimary)
            .navigationTitle("Edit Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .foregroundColor(AppTheme.textSecondary)
                }
            }
            .onAppear {
                username = userManager.currentUser.username
            }
            .sheet(isPresented: $showImagePicker) {
                ImagePicker(imageData: $selectedImageData)
            }
        }
    }
}

// MARK: - Image Picker (UIKit Wrapper)

struct ImagePicker: UIViewControllerRepresentable {
    @Binding var imageData: Data?
    @Environment(\.dismiss) var dismiss
    
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        picker.sourceType = .photoLibrary
        picker.allowsEditing = true
        return picker
    }
    
    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: ImagePicker
        
        init(_ parent: ImagePicker) {
            self.parent = parent
        }
        
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let editedImage = info[.editedImage] as? UIImage {
                parent.imageData = editedImage.jpegData(compressionQuality: 0.8)
            } else if let originalImage = info[.originalImage] as? UIImage {
                parent.imageData = originalImage.jpegData(compressionQuality: 0.8)
            }
            parent.dismiss()
        }
        
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}

#Preview {
    ProfileView()
        .environmentObject(UserManager())
        .environmentObject(GameManager())
}

// MARK: - Auth View

struct AuthView: View {
    @EnvironmentObject var authManager: AuthManager
    @State private var isShowingSignUp = false
    
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.05, green: 0.05, blue: 0.12),
                    Color(red: 0.08, green: 0.04, blue: 0.18),
                    Color(red: 0.05, green: 0.05, blue: 0.12)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            if isShowingSignUp {
                SignUpView(isShowingSignUp: $isShowingSignUp)
                    .transition(.move(edge: .trailing))
            } else {
                LoginView(isShowingSignUp: $isShowingSignUp)
                    .transition(.move(edge: .leading))
            }
        }
        .animation(.easeInOut(duration: 0.3), value: isShowingSignUp)
    }
}

// MARK: - Login View

struct LoginView: View {
    @EnvironmentObject var authManager: AuthManager
    @Binding var isShowingSignUp: Bool
    
    @State private var email = ""
    @State private var password = ""
    @State private var showForgotPassword = false
    
    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            
            // Logo
            VStack(spacing: 12) {
                Image(systemName: "gamecontroller.fill")
                    .font(.system(size: 60))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.purple, .blue],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                
                Text("ARENA STAKE")
                    .font(.system(size: 32, weight: .black))
                    .foregroundColor(.white)
                
                Text("Sign in to continue")
                    .font(.subheadline)
                    .foregroundColor(.gray)
            }
            
            Spacer()
            
            // Input fields
            VStack(spacing: 16) {
                AuthTextField(
                    placeholder: "Email",
                    text: $email,
                    icon: "envelope.fill",
                    keyboardType: .emailAddress
                )
                
                AuthSecureField(
                    placeholder: "Password",
                    text: $password,
                    icon: "lock.fill"
                )
                
                HStack {
                    Spacer()
                    Button("Forgot Password?") {
                        showForgotPassword = true
                    }
                    .font(.footnote)
                    .foregroundColor(.blue)
                }
            }
            .padding(.horizontal, 24)
            
            if let error = authManager.errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundColor(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
            }
            
            // Sign in button
            Button(action: signIn) {
                HStack {
                    if authManager.isLoading {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    } else {
                        Text("SIGN IN")
                            .font(.headline)
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 54)
                .background(
                    LinearGradient(
                        colors: [.blue, .purple],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .foregroundColor(.white)
                .cornerRadius(16)
            }
            .disabled(authManager.isLoading || email.isEmpty || password.isEmpty)
            .padding(.horizontal, 24)
            
            Spacer()
            
            HStack {
                Text("Don't have an account?")
                    .font(.subheadline)
                    .foregroundColor(.gray)
                Button(action: { isShowingSignUp = true }) {
                    Text("Sign Up")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(.blue)
                }
            }
            .padding(.bottom, 30)
        }
        .sheet(isPresented: $showForgotPassword) {
            ForgotPasswordView()
        }
    }
    
    private func signIn() {
        Task {
            try? await authManager.signIn(email: email, password: password)
        }
    }
}

// MARK: - Sign Up View

struct SignUpView: View {
    @EnvironmentObject var authManager: AuthManager
    @Binding var isShowingSignUp: Bool
    
    @State private var username = ""
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    
    var passwordsMatch: Bool {
        !password.isEmpty && password == confirmPassword
    }
    
    var isFormValid: Bool {
        !username.isEmpty && !email.isEmpty && password.count >= 6 && passwordsMatch
    }
    
    var body: some View {
        VStack(spacing: 24) {
            HStack {
                Button(action: { isShowingSignUp = false }) {
                    Image(systemName: "chevron.left")
                        .font(.title2)
                        .foregroundColor(.white)
                }
                Spacer()
            }
            .padding(.horizontal, 24)
            .padding(.top, 60)
            
            VStack(spacing: 8) {
                Text("Create Account")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(.white)
                
                Text("Join the arena and compete for prizes")
                    .font(.subheadline)
                    .foregroundColor(.gray)
            }
            
            Spacer()
            
            VStack(spacing: 16) {
                AuthTextField(placeholder: "Username", text: $username, icon: "person.fill")
                AuthTextField(placeholder: "Email", text: $email, icon: "envelope.fill", keyboardType: .emailAddress)
                AuthSecureField(placeholder: "Password (min 6 characters)", text: $password, icon: "lock.fill")
                AuthSecureField(placeholder: "Confirm Password", text: $confirmPassword, icon: "lock.fill")
                
                if !confirmPassword.isEmpty {
                    HStack {
                        Image(systemName: passwordsMatch ? "checkmark.circle.fill" : "xmark.circle.fill")
                            .foregroundColor(passwordsMatch ? .green : .red)
                        Text(passwordsMatch ? "Passwords match" : "Passwords don't match")
                            .font(.caption)
                            .foregroundColor(passwordsMatch ? .green : .red)
                        Spacer()
                    }
                }
            }
            .padding(.horizontal, 24)
            
            if let error = authManager.errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundColor(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
            }
            
            Button(action: signUp) {
                HStack {
                    if authManager.isLoading {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    } else {
                        Text("CREATE ACCOUNT")
                            .font(.headline)
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 54)
                .background(
                    LinearGradient(
                        colors: isFormValid ? [.green, .mint] : [.gray, .gray],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .foregroundColor(.white)
                .cornerRadius(16)
            }
            .disabled(authManager.isLoading || !isFormValid)
            .padding(.horizontal, 24)
            
            Spacer()
            
            Text("By signing up, you agree to our Terms of Service")
                .font(.caption)
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
                .padding(.bottom, 30)
        }
    }
    
    private func signUp() {
        Task {
            try? await authManager.signUp(email: email, password: password, username: username)
        }
    }
}

// MARK: - Forgot Password View

struct ForgotPasswordView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var authManager: AuthManager
    
    @State private var email = ""
    @State private var emailSent = false
    
    var body: some View {
        NavigationView {
            ZStack {
                Color(red: 0.05, green: 0.05, blue: 0.12)
                    .ignoresSafeArea()
                
                VStack(spacing: 24) {
                    if emailSent {
                        VStack(spacing: 16) {
                            Image(systemName: "envelope.circle.fill")
                                .font(.system(size: 80))
                                .foregroundColor(.green)
                            
                            Text("Email Sent!")
                                .font(.title2.bold())
                                .foregroundColor(.white)
                            
                            Text("Check your inbox for a password reset link.")
                                .font(.subheadline)
                                .foregroundColor(.gray)
                                .multilineTextAlignment(.center)
                            
                            Button("Done") { dismiss() }
                                .foregroundColor(.blue)
                                .padding(.top, 20)
                        }
                        .padding(40)
                    } else {
                        VStack(spacing: 16) {
                            Text("Reset Password")
                                .font(.title2.bold())
                                .foregroundColor(.white)
                            
                            Text("Enter your email and we'll send you a reset link.")
                                .font(.subheadline)
                                .foregroundColor(.gray)
                                .multilineTextAlignment(.center)
                            
                            AuthTextField(placeholder: "Email", text: $email, icon: "envelope.fill", keyboardType: .emailAddress)
                                .padding(.top, 20)
                            
                            if let error = authManager.errorMessage {
                                Text(error)
                                    .font(.caption)
                                    .foregroundColor(.red)
                            }
                            
                            Button(action: resetPassword) {
                                HStack {
                                    if authManager.isLoading {
                                        ProgressView()
                                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                    } else {
                                        Text("SEND RESET LINK")
                                            .font(.headline)
                                    }
                                }
                                .frame(maxWidth: .infinity)
                                .frame(height: 54)
                                .background(Color.blue)
                                .foregroundColor(.white)
                                .cornerRadius(16)
                            }
                            .disabled(authManager.isLoading || email.isEmpty)
                        }
                        .padding(24)
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(.white)
                }
            }
        }
    }
    
    private func resetPassword() {
        Task {
            do {
                try await authManager.resetPassword(email: email)
                emailSent = true
            } catch { }
        }
    }
}

// MARK: - Auth Text Fields

struct AuthTextField: View {
    let placeholder: String
    @Binding var text: String
    let icon: String
    var keyboardType: UIKeyboardType = .default
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(.gray)
                .frame(width: 24)
            
            TextField(placeholder, text: $text)
                .keyboardType(keyboardType)
                .autocapitalization(.none)
                .disableAutocorrection(true)
                .foregroundColor(.white)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.white.opacity(0.08))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.white.opacity(0.1), lineWidth: 1)
        )
    }
}

struct AuthSecureField: View {
    let placeholder: String
    @Binding var text: String
    let icon: String
    @State private var isSecure = true
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(.gray)
                .frame(width: 24)
            
            if isSecure {
                SecureField(placeholder, text: $text)
                    .foregroundColor(.white)
            } else {
                TextField(placeholder, text: $text)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
                    .foregroundColor(.white)
            }
            
            Button(action: { isSecure.toggle() }) {
                Image(systemName: isSecure ? "eye.slash.fill" : "eye.fill")
                    .foregroundColor(.gray)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.white.opacity(0.08))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.white.opacity(0.1), lineWidth: 1)
        )
    }
}
