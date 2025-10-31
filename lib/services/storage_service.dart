import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_profile.dart';
import '../models/ecg_reading.dart';
import '../models/emergency_contact.dart';

class StorageService {
  static const String _userKey = 'user_profile';
  static const String _readingsKey = 'ecg_readings';
  static const String _isLoggedInKey = 'is_logged_in';
  static const String _emergencyContactsKey = 'emergency_contacts';

  /// Save user profile
  Future<void> saveUserProfile(UserProfile user) async {
    final prefs = await SharedPreferences.getInstance();
    final userJson = jsonEncode(user.toJson());
    await prefs.setString(_userKey, userJson);
    await prefs.setBool(_isLoggedInKey, true);
  }

  /// Get user profile
  Future<UserProfile?> getUserProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final userJson = prefs.getString(_userKey);
    
    if (userJson == null) return null;
    
    return UserProfile.fromJson(jsonDecode(userJson));
  }

  /// Check if user is logged in
  Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_isLoggedInKey) ?? false;
  }

  /// Logout user
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_isLoggedInKey, false);
  }

  /// Save ECG reading
  Future<void> saveECGReading(ECGReading reading) async {
    final prefs = await SharedPreferences.getInstance();
    final readingsJson = prefs.getString(_readingsKey);
    
    List<Map<String, dynamic>> readings = [];
    if (readingsJson != null) {
      readings = List<Map<String, dynamic>>.from(jsonDecode(readingsJson));
    }
    
    readings.insert(0, reading.toJson()); // Add to beginning
    
    // Keep only last 100 readings
    if (readings.length > 100) {
      readings = readings.sublist(0, 100);
    }
    
    await prefs.setString(_readingsKey, jsonEncode(readings));
  }

  /// Get all ECG readings
  Future<List<ECGReading>> getECGReadings() async {
    final prefs = await SharedPreferences.getInstance();
    final readingsJson = prefs.getString(_readingsKey);
    
    if (readingsJson == null) return [];
    
    final List<dynamic> readingsList = jsonDecode(readingsJson);
    return readingsList
        .map((json) => ECGReading.fromJson(json))
        .toList();
  }

  /// Get reading by ID
  Future<ECGReading?> getECGReadingById(String id) async {
    final readings = await getECGReadings();
    try {
      return readings.firstWhere((r) => r.id == id);
    } catch (e) {
      return null;
    }
  }

  /// Update ECG reading
  Future<void> updateECGReading(ECGReading reading) async {
    final prefs = await SharedPreferences.getInstance();
    final readingsJson = prefs.getString(_readingsKey);
    
    if (readingsJson == null) return;
    
    List<Map<String, dynamic>> readings =
        List<Map<String, dynamic>>.from(jsonDecode(readingsJson));
    
    final index = readings.indexWhere((r) => r['id'] == reading.id);
    if (index != -1) {
      readings[index] = reading.toJson();
      await prefs.setString(_readingsKey, jsonEncode(readings));
    }
  }

  /// Delete ECG reading
  Future<void> deleteECGReading(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final readingsJson = prefs.getString(_readingsKey);
    
    if (readingsJson == null) return;
    
    List<Map<String, dynamic>> readings =
        List<Map<String, dynamic>>.from(jsonDecode(readingsJson));
    
    readings.removeWhere((r) => r['id'] == id);
    await prefs.setString(_readingsKey, jsonEncode(readings));
  }

  /// Clear all data
  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

  // ==================== EMERGENCY CONTACTS ====================

  /// Save emergency contact
  Future<void> saveEmergencyContact(EmergencyContact contact) async {
    final prefs = await SharedPreferences.getInstance();
    final contactsJson = prefs.getString(_emergencyContactsKey);
    
    List<Map<String, dynamic>> contacts = [];
    if (contactsJson != null) {
      contacts = List<Map<String, dynamic>>.from(jsonDecode(contactsJson));
    }
    
    // Check if contact already exists and update it
    final existingIndex = contacts.indexWhere((c) => c['id'] == contact.id);
    if (existingIndex != -1) {
      contacts[existingIndex] = contact.toJson();
    } else {
      contacts.add(contact.toJson());
    }
    
    await prefs.setString(_emergencyContactsKey, jsonEncode(contacts));
  }

  /// Get all emergency contacts
  Future<List<EmergencyContact>> getEmergencyContacts() async {
    final prefs = await SharedPreferences.getInstance();
    final contactsJson = prefs.getString(_emergencyContactsKey);
    
    if (contactsJson == null) return [];
    
    final List<dynamic> contactsList = jsonDecode(contactsJson);
    return contactsList
        .map((json) => EmergencyContact.fromJson(json))
        .toList();
  }

  /// Delete emergency contact
  Future<void> deleteEmergencyContact(String contactId) async {
    final prefs = await SharedPreferences.getInstance();
    final contactsJson = prefs.getString(_emergencyContactsKey);
    
    if (contactsJson == null) return;
    
    List<Map<String, dynamic>> contacts =
        List<Map<String, dynamic>>.from(jsonDecode(contactsJson));
    
    contacts.removeWhere((c) => c['id'] == contactId);
    await prefs.setString(_emergencyContactsKey, jsonEncode(contacts));
  }
}
