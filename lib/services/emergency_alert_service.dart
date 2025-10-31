import 'package:url_launcher/url_launcher.dart';
import '../models/emergency_contact.dart';
import '../models/ecg_reading.dart';
import 'firebase_service.dart';
import 'storage_service.dart';

class EmergencyAlertService {
  final _firebaseService = FirebaseService();
  final _storageService = StorageService();

  /// Check if reading is critical and needs emergency alert
  bool isCriticalReading(ECGReading reading) {
    // Critical conditions
    if (reading.classification == RhythmClassification.stElevationMyocardialInfarction) {
      return true; // STEMI - immediate emergency
    }
    
    if (reading.classification == RhythmClassification.atrialFibrillation && 
        reading.heartRate > 150) {
      return true; // Rapid AFib
    }
    
    // Severe bradycardia
    if (reading.heartRate < 40) {
      return true;
    }
    
    // Severe tachycardia
    if (reading.heartRate > 180) {
      return true;
    }
    
    // Multiple severe anomalies
    if (reading.detectedAnomalies.length >= 3) {
      return true;
    }
    
    // High risk score
    if (reading.riskScore != null && reading.riskScore! >= 80) {
      return true;
    }
    
    return false;
  }

  /// Get urgency level for reading
  String getUrgencyLevel(ECGReading reading) {
    if (reading.classification == RhythmClassification.stElevationMyocardialInfarction) {
      return 'CRITICAL - CALL 911';
    }
    
    if (isCriticalReading(reading)) {
      return 'HIGH - Seek immediate medical attention';
    }
    
    if (reading.riskScore != null && reading.riskScore! >= 60) {
      return 'MODERATE - Contact your doctor soon';
    }
    
    return 'LOW - Continue regular monitoring';
  }

  /// Send emergency alerts to all notified contacts
  Future<void> sendEmergencyAlerts(
    ECGReading reading,
    List<EmergencyContact> contacts,
  ) async {
    final criticalContacts = contacts.where((c) => c.notifyOnCritical).toList();
    
    for (final contact in criticalContacts) {
      await _sendSMSAlert(contact, reading);
    }
  }

  /// Send SMS alert to emergency contact
  Future<void> _sendSMSAlert(
    EmergencyContact contact,
    ECGReading reading,
  ) async {
    final message = _buildAlertMessage(reading);
    final smsUri = Uri(
      scheme: 'sms',
      path: contact.phoneNumber,
      queryParameters: {'body': message},
    );
    
    try {
      if (await canLaunchUrl(smsUri)) {
        await launchUrl(smsUri);
      }
    } catch (e) {
      print('Error sending SMS to ${contact.name}: $e');
    }
  }

  /// Make emergency call
  Future<void> makeEmergencyCall(String phoneNumber) async {
    final telUri = Uri(scheme: 'tel', path: phoneNumber);
    
    try {
      if (await canLaunchUrl(telUri)) {
        await launchUrl(telUri);
      }
    } catch (e) {
      print('Error making call: $e');
    }
  }

  /// Call 911
  Future<void> call911() async {
    await makeEmergencyCall('911');
  }

  String _buildAlertMessage(ECGReading reading) {
    final classification = reading.classificationText;
    final heartRate = reading.heartRate;
    final urgency = getUrgencyLevel(reading);
    
    return '''
🚨 CARDIAC ALERT from CardioGuard ECG App

Status: $urgency
Classification: $classification
Heart Rate: $heartRate BPM
Time: ${reading.timestamp.toString().split('.')[0]}

${reading.detectedAnomalies.isNotEmpty ? 'Anomalies: ${reading.detectedAnomalies.join(', ')}' : ''}

Please check on the patient immediately.
''';
  }

  /// Save emergency contact to Firebase
  Future<void> saveEmergencyContact(EmergencyContact contact) async {
    try {
      if (_firebaseService.isAuthenticated) {
        final userId = _firebaseService.currentUser!.uid;
        await _firebaseService.firestore
            .collection('users')
            .doc(userId)
            .collection('emergency_contacts')
            .doc(contact.id)
            .set(contact.toJson());
      }
      
      // Also save locally
      await _storageService.saveEmergencyContact(contact);
    } catch (e) {
      print('Error saving emergency contact: $e');
      rethrow;
    }
  }

  /// Get all emergency contacts
  Future<List<EmergencyContact>> getEmergencyContacts() async {
    try {
      if (_firebaseService.isAuthenticated) {
        final userId = _firebaseService.currentUser!.uid;
        final snapshot = await _firebaseService.firestore
            .collection('users')
            .doc(userId)
            .collection('emergency_contacts')
            .orderBy('createdAt', descending: true)
            .get();
        
        return snapshot.docs
            .map((doc) => EmergencyContact.fromJson(doc.data()))
            .toList();
      }
      
      // Fallback to local storage
      return await _storageService.getEmergencyContacts();
    } catch (e) {
      print('Error getting emergency contacts: $e');
      return [];
    }
  }

  /// Delete emergency contact
  Future<void> deleteEmergencyContact(String contactId) async {
    try {
      if (_firebaseService.isAuthenticated) {
        final userId = _firebaseService.currentUser!.uid;
        await _firebaseService.firestore
            .collection('users')
            .doc(userId)
            .collection('emergency_contacts')
            .doc(contactId)
            .delete();
      }
      
      await _storageService.deleteEmergencyContact(contactId);
    } catch (e) {
      print('Error deleting emergency contact: $e');
      rethrow;
    }
  }

  /// Get primary emergency contact
  Future<EmergencyContact?> getPrimaryContact() async {
    final contacts = await getEmergencyContacts();
    try {
      return contacts.firstWhere((c) => c.isPrimary);
    } catch (e) {
      return contacts.isNotEmpty ? contacts.first : null;
    }
  }
}
