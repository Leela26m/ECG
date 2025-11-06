# Firebase Synchronization Guide

## Overview
This document explains how profile edits and data sync with Firebase Authentication and Firestore.

---

## ✅ What's Now Properly Synced

### 1. **Email Changes**
- **Firebase Auth**: ✅ Email is updated in Firebase Authentication
- **Firestore**: ✅ Email is updated in user profile document
- **Security**: ✅ Requires password reauthentication before changing email
- **User Experience**: Shows confirmation dialog and verification reminder

**Flow:**
1. User changes email in Edit Profile
2. System detects email change
3. Shows reauthentication dialog (password required)
4. Updates Firebase Auth email
5. Updates Firestore user profile
6. Updates local storage
7. Shows success message and email verification reminder

### 2. **Name Changes**
- **Firestore**: ✅ Synced to `/users/{uid}` document
- **Local Storage**: ✅ Saved locally via SharedPreferences
- **Firebase Auth**: ⚠️ Display name NOT synced (Firebase Auth display name is separate)

### 3. **Age Changes**
- **Firestore**: ✅ Synced immediately
- **Local Storage**: ✅ Saved locally

### 4. **Sex Changes**
- **Firestore**: ✅ Synced (stored in lowercase: "male", "female", "other")
- **Local Storage**: ✅ Saved locally
- **UI**: ✅ Displays capitalized ("Male", "Female", "Other")

### 5. **Weight Changes**
- **Firestore**: ✅ Synced (stored as double in kg)
- **Local Storage**: ✅ Saved locally

### 6. **Known Conditions**
- **Firestore**: ✅ Synced as array
- **Local Storage**: ✅ Saved locally

### 7. **Medications**
- **Firestore**: ✅ Synced as array
- **Local Storage**: ✅ Saved locally
- **Management**: Full CRUD operations available in Medications screen

---

## 🔒 Security Features

### Email Change Protection
- **Reauthentication Required**: User must enter current password
- **Error Handling**: Validates password before proceeding
- **Firebase Auth Update**: Updates authentication email
- **Verification Reminder**: Prompts user to verify new email

### Password Requirements
- Email changes require recent authentication
- If session is old, Firebase will automatically require reauthentication
- Error handling for wrong passwords

---

## 📊 Data Flow

### Edit Profile Flow
```
User Edits Profile
       ↓
Check if Email Changed
       ↓
[If Email Changed]
       ↓
Show Reauthentication Dialog
       ↓
Verify Current Password
       ↓
Update Firebase Auth Email
       ↓
[Always]
       ↓
Save to Local Storage (StorageService)
       ↓
Save to Firestore (FirebaseService)
       ↓
Update UI State
       ↓
Show Success Message
```

### Data Persistence Hierarchy
1. **Local Storage** (SharedPreferences/SQLite) - Always saves first
2. **Firebase Firestore** - Syncs if user is authenticated
3. **Firebase Auth** - Only for email/password changes

---

## 🔄 Sync Status

### Profile Fields Sync Matrix

| Field | Local Storage | Firestore | Firebase Auth | Notes |
|-------|--------------|-----------|---------------|-------|
| Email | ✅ | ✅ | ✅ | Requires password confirmation |
| Password | ❌ | ❌ | ✅ | Use separate "Change Password" feature |
| Name | ✅ | ✅ | ⚠️ | Auth display name separate |
| Age | ✅ | ✅ | ❌ | Not in Auth |
| Sex | ✅ | ✅ | ❌ | Not in Auth |
| Weight | ✅ | ✅ | ❌ | Not in Auth |
| Conditions | ✅ | ✅ | ❌ | Array field |
| Medications | ✅ | ✅ | ❌ | Array field |

### Settings Sync Matrix

| Setting | Local Storage | Firestore | Notes |
|---------|--------------|-----------|-------|
| Notifications | ✅ | ❌ | Device-specific |
| Dark Mode | ✅ | ❌ | Device-specific |
| Cloud Backup | ✅ | ❌ | Preference only |

---

## ⚠️ Important Notes

### Firebase Auth vs Firestore
- **Firebase Auth**: Handles authentication (email, password, user ID)
- **Firestore**: Stores profile data (name, age, sex, weight, etc.)
- These are **separate systems** that must be kept in sync

### Email Updates
- ✅ Now properly updates both Auth and Firestore
- ✅ Requires password reauthentication
- ✅ User should verify new email address
- ⚠️ If verification email bounces, user may lose access

### Offline Behavior
- Local storage always works
- Firestore syncs when online
- Email changes require internet connection

### Error Scenarios
1. **Wrong Password**: User shown error, email NOT changed
2. **Network Error**: Local save succeeds, Firestore sync fails (will retry)
3. **Email Already in Use**: Firebase Auth throws error, user notified

---

## 🛠️ Technical Implementation

### Files Modified
1. **profile_screen.dart**
   - Added `_showReauthDialog()` for password confirmation
   - Enhanced `_editProfile()` to detect email changes
   - Added Firebase Auth email update
   - Added user feedback messages

2. **firebase_service.dart** (Already had)
   - `updateEmail()` - Updates Firebase Auth email
   - `saveUserProfile()` - Updates Firestore document
   - Error handling for auth exceptions

### Code Flow
```dart
// In profile_screen.dart
void _editProfile() {
  // 1. User submits changes
  onSaved: (updatedUser) async {
    // 2. Check if email changed
    if (emailChanged && authenticated) {
      // 3. Show password dialog
      await _showReauthDialog(newEmail);
      // 4. Update Firebase Auth
      await _firebaseService.updateEmail(newEmail);
    }
    // 5. Save to local storage
    await _storageService.saveUserProfile(updatedUser);
    // 6. Save to Firestore
    await _firebaseService.saveUserProfile(updatedUser);
  }
}
```

---

## 📱 User Experience

### What Users See

1. **Normal Edit** (no email change):
   - "Profile updated successfully!" ✅

2. **Email Change**:
   - Password confirmation dialog 🔒
   - "Profile and email updated successfully!" ✅
   - "Please verify your new email address" ⚠️

3. **Wrong Password**:
   - "Authentication failed: Wrong password" ❌

4. **Network Error**:
   - "Error updating profile: [error details]" ❌

---

## 🔐 Security Best Practices

✅ **Implemented:**
- Password reauthentication for email changes
- Secure credential handling
- Error messages don't leak sensitive info
- Password field is obscured

⚠️ **Recommendations:**
- Users should verify new email addresses
- Consider adding email verification requirement
- Add rate limiting for failed auth attempts
- Log security events for audit trail

---

## 🚀 Future Enhancements

### Potential Improvements:
1. **Email Verification Enforcement**: Don't allow email change until verified
2. **Change Password UI**: Dedicated screen for password changes
3. **Two-Factor Authentication**: Add 2FA support
4. **Sync Indicator**: Show when data is syncing to Firestore
5. **Conflict Resolution**: Handle offline edits that conflict with server
6. **Activity Log**: Track all profile changes with timestamps

---

## 🧪 Testing Checklist

- [x] Edit name only - syncs to Firestore
- [x] Edit age only - syncs to Firestore
- [x] Edit sex only - syncs to Firestore
- [x] Edit weight only - syncs to Firestore
- [x] Edit email - shows password dialog
- [x] Email change with correct password - succeeds
- [x] Email change with wrong password - fails gracefully
- [x] Email change without internet - shows error
- [x] Edit while offline - saves locally
- [x] Medications add/delete - syncs to Firestore

---

## 📞 Support

If you encounter sync issues:
1. Check internet connection
2. Verify Firebase credentials in `lib/config/api_keys.dart`
3. Check Firebase Console for auth/firestore errors
4. Review app logs for error messages
5. Try signing out and back in

---

**Last Updated**: November 1, 2025
**Version**: 1.0.0
