import 'package:flutter/material.dart';
import '../models/user_profile.dart';
import '../services/storage_service.dart';
import '../services/firebase_service.dart';

class MedicationsScreen extends StatefulWidget {
  const MedicationsScreen({super.key});

  @override
  State<MedicationsScreen> createState() => _MedicationsScreenState();
}

class _MedicationsScreenState extends State<MedicationsScreen> {
  final _storageService = StorageService();
  final _firebaseService = FirebaseService();
  UserProfile? _user;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadMedications();
  }

  Future<void> _loadMedications() async {
    setState(() => _isLoading = true);
    
    try {
      // Try to load from Firebase first
      if (_firebaseService.isAuthenticated) {
        final user = await _firebaseService.getUserProfile();
        if (user != null && mounted) {
          setState(() {
            _user = user;
            _isLoading = false;
          });
          return;
        }
      }

      // Fallback to local storage
      final user = await _storageService.getUserProfile();
      if (mounted) {
        setState(() {
          _user = user;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading medications: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'My Medications',
          style: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.add_rounded, color: Colors.green.shade600),
            ),
            onPressed: _addMedication,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _user == null || _user!.medications.isEmpty
              ? _buildEmptyState()
              : _buildMedicationsList(),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.medication_rounded,
              size: 80,
              color: Colors.green.shade300,
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'No Medications Yet',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Track your medications to get\nbetter health insights',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[600],
              height: 1.5,
            ),
          ),
          const SizedBox(height: 32),
          ElevatedButton.icon(
            onPressed: _addMedication,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add Medication'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green.shade600,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 0,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMedicationsList() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          '${_user!.medications.length} Medication${_user!.medications.length == 1 ? '' : 's'}',
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey[600],
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 16),
        ..._user!.medications.map((medication) => _buildMedicationCard(medication)),
      ],
    );
  }

  Widget _buildMedicationCard(String medication) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        leading: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.green.shade50,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(Icons.medication_rounded, color: Colors.green.shade600),
        ),
        title: Text(
          medication,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
        subtitle: Text(
          'Tap to view details',
          style: TextStyle(color: Colors.grey[600], fontSize: 14),
        ),
        trailing: PopupMenuButton(
          icon: Icon(Icons.more_vert_rounded, color: Colors.grey[400]),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'edit',
              child: Row(
                children: [
                  Icon(Icons.edit_rounded, size: 20),
                  SizedBox(width: 12),
                  Text('Edit'),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'delete',
              child: Row(
                children: [
                  Icon(Icons.delete_rounded, size: 20, color: Colors.red),
                  SizedBox(width: 12),
                  Text('Delete', style: TextStyle(color: Colors.red)),
                ],
              ),
            ),
          ],
          onSelected: (value) {
            if (value == 'edit') {
              _editMedication(medication);
            } else if (value == 'delete') {
              _deleteMedication(medication);
            }
          },
        ),
      ),
    );
  }

  void _addMedication() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.add_rounded, color: Colors.green.shade600),
            ),
            const SizedBox(width: 12),
            const Text('Add Medication'),
          ],
        ),
        content: TextField(
          decoration: InputDecoration(
            labelText: 'Medication Name',
            hintText: 'e.g., Aspirin 100mg',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          onSubmitted: (value) {
            Navigator.pop(context);
            if (value.isNotEmpty) {
              _saveMedication(value);
            }
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // In a real implementation, get the value from the TextField
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Enter medication name')),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green.shade600,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  void _editMedication(String medication) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Edit medication: $medication')),
    );
  }

  void _deleteMedication(String medication) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Medication'),
        content: Text('Are you sure you want to remove "$medication"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && _user != null) {
      final updatedMedications = List<String>.from(_user!.medications)
        ..remove(medication);
      
      final updatedUser = _user!.copyWith(medications: updatedMedications);
      
      await _storageService.saveUserProfile(updatedUser);
      if (_firebaseService.isAuthenticated) {
        await _firebaseService.saveUserProfile(updatedUser);
      }
      
      setState(() {
        _user = updatedUser;
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Removed $medication'),
            backgroundColor: Colors.green.shade600,
          ),
        );
      }
    }
  }

  Future<void> _saveMedication(String medication) async {
    if (_user == null) return;

    final updatedMedications = List<String>.from(_user!.medications)
      ..add(medication);
    
    final updatedUser = _user!.copyWith(medications: updatedMedications);
    
    await _storageService.saveUserProfile(updatedUser);
    if (_firebaseService.isAuthenticated) {
      await _firebaseService.saveUserProfile(updatedUser);
    }
    
    setState(() {
      _user = updatedUser;
    });
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Added $medication'),
          backgroundColor: Colors.green.shade600,
        ),
      );
    }
  }
}
