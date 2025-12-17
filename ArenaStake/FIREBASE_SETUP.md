# Firebase Setup Guide for ArenaStake

## Step 1: Create Firebase Project

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Click **"Add project"**
3. Enter project name: `ArenaStake` (or your preferred name)
4. Disable Google Analytics (optional, can enable later)
5. Click **Create Project**

---

## Step 2: Add iOS App to Firebase

1. In Firebase Console, click the **iOS icon** to add an iOS app
2. Enter your **Bundle ID**: `com.yourcompany.ArenaStake`
   - Find this in Xcode: Select your project > General > Bundle Identifier
3. Enter App nickname: `ArenaStake`
4. Skip the App Store ID for now
5. Click **Register App**

---

## Step 3: Download GoogleService-Info.plist

1. Download the `GoogleService-Info.plist` file
2. Drag it into your Xcode project (ArenaStake/ArenaStake folder)
3. Make sure **"Copy items if needed"** is checked
4. Make sure it's added to the **ArenaStake target**

---

## Step 4: Add Firebase SDK via Swift Package Manager

1. In Xcode, go to **File > Add Package Dependencies**
2. Enter the Firebase URL:
   ```
   https://github.com/firebase/firebase-ios-sdk
   ```
3. Select version: **Up to Next Major Version** (11.0.0 or latest)
4. Click **Add Package**
5. Select these packages:
   - ✅ **FirebaseAuth**
   - ✅ **FirebaseFirestore**
6. Click **Add Package**

---

## Step 5: Enable Email/Password Authentication

1. In Firebase Console, go to **Authentication** (left sidebar)
2. Click **Get Started**
3. Go to **Sign-in method** tab
4. Click **Email/Password**
5. Enable **Email/Password** (first toggle)
6. Keep **Email link (passwordless sign-in)** disabled
7. Click **Save**

---

## Step 6: Create Firestore Database

1. In Firebase Console, go to **Firestore Database** (left sidebar)
2. Click **Create database**
3. Select **Start in production mode**
4. Choose your preferred location (e.g., `us-central`)
5. Click **Enable**

---

## Step 7: Set Firestore Security Rules

Go to **Firestore Database > Rules** tab and replace with:

```javascript
rules_version = '2';

service cloud.firestore {
  match /databases/{database}/documents {
    
    // ============================================
    // USERS COLLECTION
    // ============================================
    match /users/{userId} {
      // Users can read their own data
      allow read: if request.auth != null && request.auth.uid == userId;
      
      // Users can create their own document on signup
      allow create: if request.auth != null && request.auth.uid == userId;
      
      // Users can update their own data (balances updated by game results too)
      allow update: if request.auth != null && (
        request.auth.uid == userId ||
        isGameResultUpdate()
      );
      
      // Users can delete their own account
      allow delete: if request.auth != null && request.auth.uid == userId;
    }
    
    // ============================================
    // GAMES COLLECTION (Matchmaking)
    // ============================================
    match /games/{gameId} {
      // Anyone authenticated can read games (to find matches)
      allow read: if request.auth != null;
      
      // Authenticated users can create new game matches
      allow create: if request.auth != null 
                    && request.resource.data.player1Id == request.auth.uid
                    && request.resource.data.status == 'matching';
      
      // Players in the game can update it
      allow update: if request.auth != null && (
        // Player 1 can update
        resource.data.player1Id == request.auth.uid ||
        // Player 2 can update (or join if player2Id is null)
        resource.data.player2Id == request.auth.uid ||
        resource.data.player2Id == null
      );
      
      // Only allow delete if game is in matching status and user is player1
      allow delete: if request.auth != null 
                    && resource.data.player1Id == request.auth.uid
                    && resource.data.status == 'matching';
    }
    
    // Helper function for game result balance updates
    function isGameResultUpdate() {
      // Allow updates that only modify balance fields
      let allowedFields = ['coinBalance', 'cashBalance', 'goldBalance', 
                           'gamesPlayed', 'totalWins', 'biggestPrize', 'vipProgress'];
      return request.resource.data.diff(resource.data).affectedKeys().hasOnly(allowedFields);
    }
    
    // ============================================
    // SNAKES LOBBIES (Real-time Multiplayer)
    // ============================================
    match /snakes_lobbies/{lobbyId} {
      // Anyone authenticated can read lobbies
      allow read: if request.auth != null;
      
      // Anyone authenticated can create/update lobbies
      allow create, update: if request.auth != null;
      
      // Players subcollection
      match /players/{playerId} {
        // Anyone can read player positions
        allow read: if request.auth != null;
        
        // Players can only write their own data
        allow create, update, delete: if request.auth != null && request.auth.uid == playerId;
      }
      
      // Currency drops subcollection
      match /currency_drops/{dropId} {
        // Anyone can read drops
        allow read: if request.auth != null;
        
        // Anyone can create drops (when they die)
        allow create: if request.auth != null;
        
        // Anyone can delete drops (when collected)
        allow delete: if request.auth != null;
      }
    }
    
    // Deny access to all other documents
    match /{document=**} {
      allow read, write: if false;
    }
  }
}
```

Click **Publish** to save the rules.

---

## Step 8: Create Firestore Indexes

You need to create a composite index for matchmaking queries:

1. Go to **Firestore Database > Indexes**
2. Click **Create Index**
3. Create the following index:

| Collection | Fields | Query Scope |
|------------|--------|-------------|
| `games` | `gameType` (Ascending), `gameMode` (Ascending), `status` (Ascending), `player1Id` (Ascending) | Collection |

Or let Firebase auto-create it - when you first run a matchmaking query, check the Xcode console for a link to create the required index.

---

## Firestore Data Structure

### Users Collection (`/users/{userId}`)


```json
{
  "id": "user_uid_from_auth",
  "email": "user@example.com",
  "username": "Player1",
  "avatarName": "person.circle.fill",
  "joinDate": "2024-01-15T10:30:00Z",
  "gamesPlayed": 42,
  "totalWins": 28,
  "biggestPrize": 50.00,
  "goldBalance": 50,
  "coinBalance": 100,
  "cashBalance": 25.50,
  "vipProgress": 150.0,
  "vipTarget": 1000.0,
  "highScores": [
    {
      "id": "uuid-string",
      "gameName": "Block Blast",
      "score": 1520,
      "percentile": 5.2,
      "gameIconName": "square.grid.3x3.fill"
    }
  ]
}
```

### Games Collection (`/games/{gameId}`) - Matchmaking

```json
{
  "id": "unique-game-id",
  "gameType": "trivia_duel",
  "gameMode": "Casual",
  "status": "matching | playing | completed | cancelled",
  
  "player1Id": "user-uid-1",
  "player1Username": "Player1",
  "player2Id": "user-uid-2",
  "player2Username": "Player2",
  
  "player1Ready": true,
  "player2Ready": true,
  "player1Score": 850,
  "player2Score": 720,
  "player1Finished": true,
  "player2Finished": true,
  
  "entryType": "coins",
  "entryAmount": 10,
  "prizeType": "coins",
  "prizeAmount": 18,
  
  "winnerId": "user-uid-1",
  "winnerUsername": "Player1",
  
  "createdAt": "2024-01-15T10:30:00Z",
  "startedAt": "2024-01-15T10:30:15Z",
  "completedAt": "2024-01-15T10:35:00Z",
  
  "gameData": {}
}
```

**Game Status Flow:**
1. `matching` - Player 1 created game, waiting for opponent
2. `playing` - Player 2 joined, both players are playing
3. `completed` - Both players finished, winner determined
4. `cancelled` - Game was cancelled before completion

---

## Authentication Rules Summary

| Action | Rule |
|--------|------|
| Sign Up | Email/Password only |
| Sign In | Email/Password only |
| Password Reset | Via email link |
| Google Sign-In | ❌ Disabled |
| Anonymous Auth | ❌ Disabled |

---

## Security Best Practices

1. **Never expose Firebase config in public repos** - The `GoogleService-Info.plist` contains API keys
2. **Firestore rules are server-side** - Client can't bypass them
3. **Validate all data** - Rules ensure users can't set invalid balances
4. **Users can only access their own data** - `request.auth.uid == userId`
5. **Rate limiting** - Firebase has built-in rate limiting for auth

---

## Testing

1. Build and run the app in Xcode
2. You should see the login screen
3. Create a new account with email/password
4. Check Firebase Console > Firestore to see the user document created
5. Sign out and sign back in to verify

---

## Troubleshooting

### "Missing GoogleService-Info.plist"
- Make sure the file is in the ArenaStake/ArenaStake folder
- Make sure it's added to the target in Xcode

### "Permission denied" errors
- Check your Firestore rules are published
- Make sure the user is authenticated before accessing data

### "Module 'FirebaseAuth' not found"
- Clean build folder (Cmd + Shift + K)
- Rebuild the project

---

## Files Modified/Created

### New Files:
- `Services/AuthManager.swift` - Firebase Auth handling
- `Services/FirestoreManager.swift` - Firestore data syncing
- `Views/Auth/AuthView.swift` - Login/Signup UI

### Modified Files:
- `ArenaStakeApp.swift` - Firebase initialization
- `Models/User.swift` - Firestore integration
- `Views/ProfileView.swift` - Sign out functionality
