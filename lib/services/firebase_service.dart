import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../models/ecg_reading.dart';
import '../models/user_profile.dart';

class FirebaseService {
  static final FirebaseService _instance = FirebaseService._internal();
  factory FirebaseService() => _instance;
  FirebaseService._internal();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // Get current user
  User? get currentUser => _auth.currentUser;
  bool get isAuthenticated => _auth.currentUser != null;
  
  // Get Firestore instance (for direct access when needed)
  FirebaseFirestore get firestore => _firestore;
  
  // Auth state stream
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // ==================== AUTHENTICATION ====================
  
  /// Sign up with email and password
  Future<UserCredential> signUpWithEmail(String email, String password) async {
    try {
      return await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
    } catch (e) {
      throw _handleAuthException(e);
    }
  }

  /// Sign in with email and password
  Future<UserCredential> signInWithEmail(String email, String password) async {
    try {
      return await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    } catch (e) {
      throw _handleAuthException(e);
    }
  }

  /// Sign out
  Future<void> signOut() async {
    await _auth.signOut();
  }

  /// Send password reset email
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } catch (e) {
      throw _handleAuthException(e);
    }
  }

  /// Update user email
  Future<void> updateEmail(String newEmail) async {
    try {
      await _auth.currentUser?.updateEmail(newEmail);
    } catch (e) {
      throw _handleAuthException(e);
    }
  }

  /// Update user password
  Future<void> updatePassword(String newPassword) async {
    try {
      await _auth.currentUser?.updatePassword(newPassword);
    } catch (e) {
      throw _handleAuthException(e);
    }
  }

  /// Delete user account
  Future<void> deleteAccount() async {
    try {
      final uid = _auth.currentUser?.uid;
      if (uid != null) {
        // Delete user data from Firestore
        await deleteUserData(uid);
        // Delete user account
        await _auth.currentUser?.delete();
      }
    } catch (e) {
      throw _handleAuthException(e);
    }
  }

  // ==================== USER PROFILE ====================

  /// Save or update user profile
  Future<void> saveUserProfile(UserProfile profile) async {
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) throw Exception('User not authenticated');

      await _firestore.collection('users').doc(uid).set({
        'id': profile.id,
        'name': profile.name,
        'email': profile.email,
        'age': profile.age,
        'sex': profile.sex,
        'weight': profile.weight,
        'knownConditions': profile.knownConditions,
        'medications': profile.medications,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      throw Exception('Failed to save user profile: $e');
    }
  }

  /// Get user profile
  Future<UserProfile?> getUserProfile() async {
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) return null;

      final doc = await _firestore.collection('users').doc(uid).get();
      if (!doc.exists) return null;

      final data = doc.data()!;
      return UserProfile(
        id: data['id'] ?? uid,
        name: data['name'] ?? '',
        email: data['email'] ?? '',
        age: data['age'] ?? 0,
        sex: data['sex'] ?? '',
        weight: data['weight']?.toDouble(),
        knownConditions: List<String>.from(data['knownConditions'] ?? []),
        medications: List<String>.from(data['medications'] ?? []),
        createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
        updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      );
    } catch (e) {
      throw Exception('Failed to get user profile: $e');
    }
  }

  /// Stream user profile changes
  Stream<UserProfile?> streamUserProfile() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return Stream.value(null);

    return _firestore.collection('users').doc(uid).snapshots().map((doc) {
      if (!doc.exists) return null;
      final data = doc.data()!;
      return UserProfile(
        id: data['id'] ?? uid,
        name: data['name'] ?? '',
        email: data['email'] ?? '',
        age: data['age'] ?? 0,
        sex: data['sex'] ?? '',
        weight: data['weight']?.toDouble(),
        knownConditions: List<String>.from(data['knownConditions'] ?? []),
        medications: List<String>.from(data['medications'] ?? []),
        createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
        updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      );
    });
  }

  // ==================== ECG READINGS ====================

  /// Save ECG reading to Firestore
  Future<void> saveECGReading(ECGReading reading) async {
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) throw Exception('User not authenticated');

      await _firestore
          .collection('users')
          .doc(uid)
          .collection('ecg_readings')
          .doc(reading.id)
          .set({
        'id': reading.id,
        'userId': reading.userId,
        'timestamp': Timestamp.fromDate(reading.timestamp),
        'duration': reading.duration,
        'heartRate': reading.heartRate,
        'hrv': reading.hrv,
        'classification': reading.classification.toString().split('.').last,
        'signalQuality': reading.signalQuality.toString().split('.').last,
        'riskScore': reading.riskScore,
        'detectedAnomalies': reading.detectedAnomalies,
        'symptoms': reading.symptoms,
        'activity': reading.activity,
        'notes': reading.notes,
        'intervals': {
          'prInterval': reading.intervals.prInterval,
          'qrsDuration': reading.intervals.qrsDuration,
          'qtInterval': reading.intervals.qtInterval,
          'qtcInterval': reading.intervals.qtcInterval,
        },
        // Store raw data in Firebase Storage instead of Firestore for efficiency
        'hasRawData': reading.rawData.isNotEmpty,
      });

      // Upload raw data to Storage if exists
      if (reading.rawData.isNotEmpty) {
        await _uploadRawData(uid, reading.id, reading.rawData);
      }
    } catch (e) {
      throw Exception('Failed to save ECG reading: $e');
    }
  }

  /// Get all ECG readings for current user
  Future<List<ECGReading>> getECGReadings() async {
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) return [];

      final snapshot = await _firestore
          .collection('users')
          .doc(uid)
          .collection('ecg_readings')
          .orderBy('timestamp', descending: true)
          .get();

      final readings = <ECGReading>[];
      for (final doc in snapshot.docs) {
        final reading = await _parseECGReading(doc, uid);
        if (reading != null) readings.add(reading);
      }

      return readings;
    } catch (e) {
      throw Exception('Failed to get ECG readings: $e');
    }
  }

  /// Stream ECG readings
  Stream<List<ECGReading>> streamECGReadings() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return Stream.value([]);

    return _firestore
        .collection('users')
        .doc(uid)
        .collection('ecg_readings')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .asyncMap((snapshot) async {
      final readings = <ECGReading>[];
      for (final doc in snapshot.docs) {
        final reading = await _parseECGReading(doc, uid);
        if (reading != null) readings.add(reading);
      }
      return readings;
    });
  }

  /// Update ECG reading
  Future<void> updateECGReading(ECGReading reading) async {
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) throw Exception('User not authenticated');

      await _firestore
          .collection('users')
          .doc(uid)
          .collection('ecg_readings')
          .doc(reading.id)
          .update({
        'symptoms': reading.symptoms,
        'activity': reading.activity,
        'notes': reading.notes,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to update ECG reading: $e');
    }
  }

  /// Delete ECG reading
  Future<void> deleteECGReading(String readingId) async {
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) throw Exception('User not authenticated');

      // Delete raw data from Storage
      await _deleteRawData(uid, readingId);

      // Delete document from Firestore
      await _firestore
          .collection('users')
          .doc(uid)
          .collection('ecg_readings')
          .doc(readingId)
          .delete();
    } catch (e) {
      throw Exception('Failed to delete ECG reading: $e');
    }
  }

  /// Delete all user data
  Future<void> deleteUserData(String uid) async {
    try {
      // Delete all ECG readings
      final readingsSnapshot = await _firestore
          .collection('users')
          .doc(uid)
          .collection('ecg_readings')
          .get();

      for (final doc in readingsSnapshot.docs) {
        await deleteECGReading(doc.id);
      }

      // Delete user profile
      await _firestore.collection('users').doc(uid).delete();
    } catch (e) {
      throw Exception('Failed to delete user data: $e');
    }
  }

  // ==================== STORAGE ====================

  /// Upload raw ECG data to Firebase Storage
  Future<void> _uploadRawData(String uid, String readingId, List<double> rawData) async {
    try {
      final ref = _storage.ref().child('users/$uid/ecg_data/$readingId.dat');
      final bytes = rawData.map((d) => d.toString()).join(',');
      await ref.putString(bytes);
    } catch (e) {
      // Log error but don't throw - raw data is not critical
      print('Failed to upload raw data: $e');
    }
  }

  /// Download raw ECG data from Firebase Storage
  Future<List<double>> _downloadRawData(String uid, String readingId) async {
    try {
      final ref = _storage.ref().child('users/$uid/ecg_data/$readingId.dat');
      final data = await ref.getData();
      if (data == null) return [];

      final string = String.fromCharCodes(data);
      return string.split(',').map((s) => double.tryParse(s) ?? 0.0).toList();
    } catch (e) {
      // Return empty list if raw data not available
      return [];
    }
  }

  /// Delete raw ECG data from Firebase Storage
  Future<void> _deleteRawData(String uid, String readingId) async {
    try {
      final ref = _storage.ref().child('users/$uid/ecg_data/$readingId.dat');
      await ref.delete();
    } catch (e) {
      // Ignore errors - file may not exist
    }
  }

  // ==================== HELPER METHODS ====================

  /// Parse ECG reading from Firestore document
  Future<ECGReading?> _parseECGReading(
    DocumentSnapshot doc,
    String uid,
  ) async {
    try {
      final data = doc.data() as Map<String, dynamic>;

      // Download raw data if available
      final rawData = data['hasRawData'] == true
          ? await _downloadRawData(uid, doc.id)
          : <double>[];

      return ECGReading(
        id: data['id'] ?? doc.id,
        userId: data['userId'] ?? uid,
        timestamp: (data['timestamp'] as Timestamp).toDate(),
        rawData: rawData,
        duration: data['duration'] ?? 0,
        heartRate: data['heartRate'] ?? 0,
        hrv: data['hrv']?.toDouble(),
        classification: _parseClassification(data['classification']),
        signalQuality: _parseSignalQuality(data['signalQuality']),
        intervals: ECGIntervals(
          prInterval: data['intervals']?['prInterval']?.toDouble(),
          qrsDuration: data['intervals']?['qrsDuration']?.toDouble(),
          qtInterval: data['intervals']?['qtInterval']?.toDouble(),
          qtcInterval: data['intervals']?['qtcInterval']?.toDouble(),
        ),
        riskScore: data['riskScore']?.toDouble(),
        detectedAnomalies: List<String>.from(data['detectedAnomalies'] ?? []),
        symptoms: List<String>.from(data['symptoms'] ?? []),
        activity: data['activity'],
        notes: data['notes'],
      );
    } catch (e) {
      print('Failed to parse ECG reading: $e');
      return null;
    }
  }

  /// Parse RhythmClassification from string
  RhythmClassification _parseClassification(String? value) {
    return RhythmClassification.values.firstWhere(
      (e) => e.toString().split('.').last == value,
      orElse: () => RhythmClassification.normalSinusRhythm,
    );
  }

  /// Parse SignalQuality from string
  SignalQuality _parseSignalQuality(String? value) {
    return SignalQuality.values.firstWhere(
      (e) => e.toString().split('.').last == value,
      orElse: () => SignalQuality.good,
    );
  }

  /// Handle authentication exceptions
  String _handleAuthException(dynamic e) {
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'weak-password':
          return 'The password is too weak.';
        case 'email-already-in-use':
          return 'An account already exists for this email.';
        case 'user-not-found':
          return 'No user found with this email.';
        case 'wrong-password':
          return 'Wrong password provided.';
        case 'invalid-email':
          return 'The email address is not valid.';
        case 'user-disabled':
          return 'This user account has been disabled.';
        case 'too-many-requests':
          return 'Too many attempts. Please try again later.';
        case 'operation-not-allowed':
          return 'Email/password accounts are not enabled.';
        case 'requires-recent-login':
          return 'Please sign in again to complete this action.';
        default:
          return e.message ?? 'An authentication error occurred.';
      }
    }
    return e.toString();
  }
}
