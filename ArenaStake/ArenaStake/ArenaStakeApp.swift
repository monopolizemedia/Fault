//
//  FAULTApp.swift
//  FAULT
//
//  PVP Money Game - Triumph Competitor
//  iOS 15.0+
//

import SwiftUI
import FirebaseCore

// Firebase App Delegate with orientation support
class AppDelegate: NSObject, UIApplicationDelegate {
    
    // Track if landscape should be allowed (for Hill Climb game)
    static var allowLandscape = false
    
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
        FirebaseApp.configure()
        return true
    }
    
    func application(_ application: UIApplication, supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        if AppDelegate.allowLandscape {
            return [.portrait, .landscapeLeft, .landscapeRight]
        }
        return .portrait
    }
}

@main
struct FAULTApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    
    @StateObject private var authManager = AuthManager()
    @StateObject private var firestoreManager = FirestoreManager()
    @StateObject private var gameManager = GameManager()
    @State private var showSplash = true
    
    var body: some Scene {
        WindowGroup {
            ZStack {
                Group {
                    switch authManager.authState {
                    case .loading:
                        // Show loading while checking auth state
                        LoadingView()
                    case .unauthenticated:
                        // Show login/signup
                        AuthView()
                            .environmentObject(authManager)
                    case .authenticated:
                        // Show main app
                        MainAppView()
                            .environmentObject(authManager)
                            .environmentObject(firestoreManager)
                            .environmentObject(gameManager)
                            .onAppear {
                                // Start listening to user data when authenticated
                                if let userId = authManager.currentUser?.uid {
                                    firestoreManager.startListening(userId: userId)
                                }
                            }
                            .onDisappear {
                                firestoreManager.stopListening()
                            }
                    }
                }
                
                if showSplash {
                    SplashScreenView()
                        .transition(.opacity)
                        .zIndex(1)
                        .onAppear {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
                                withAnimation(.easeOut(duration: 0.5)) {
                                    showSplash = false
                                }
                            }
                        }
                }
            }
            .preferredColorScheme(.dark)
        }
    }
}

// MARK: - Loading View

struct LoadingView: View {
    var body: some View {
        ZStack {
            Color(red: 0.05, green: 0.05, blue: 0.12)
                .ignoresSafeArea()
            
            VStack(spacing: 20) {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    .scaleEffect(1.5)
                
                Text("Loading...")
                    .foregroundColor(.gray)
            }
        }
    }
}

// MARK: - Main App View (Authenticated)

struct MainAppView: View {
    @EnvironmentObject var authManager: AuthManager
    @EnvironmentObject var firestoreManager: FirestoreManager
    @EnvironmentObject var gameManager: GameManager
    @StateObject private var userManager = UserManager()
    
    var body: some View {
        ContentView()
            .environmentObject(userManager)
            .environmentObject(authManager)
            .environmentObject(firestoreManager)
            .onChange(of: firestoreManager.userData) { userData in
                // Sync Firestore data to UserManager
                if let userData = userData {
                    userManager.updateFromFirestore(userData)
                }
            }
    }
}
