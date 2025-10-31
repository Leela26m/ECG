import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/ble_service.dart';

class PermissionsScreen extends StatefulWidget {
  const PermissionsScreen({super.key});

  @override
  State<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends State<PermissionsScreen> {
  final _bleService = BLEService();
  bool _isChecking = false;
  Map<String, bool> _permissions = {
    'Bluetooth Scan': false,
    'Bluetooth Connect': false,
    'Location': false,
  };

  @override
  void initState() {
    super.initState();
    _checkPermissions();
  }

  Future<void> _checkPermissions() async {
    setState(() => _isChecking = true);

    try {
      final bluetoothScan = await Permission.bluetoothScan.status;
      final bluetoothConnect = await Permission.bluetoothConnect.status;
      final location = await Permission.locationWhenInUse.status;

      setState(() {
        _permissions = {
          'Bluetooth Scan': bluetoothScan.isGranted,
          'Bluetooth Connect': bluetoothConnect.isGranted,
          'Location': location.isGranted,
        };
      });
    } catch (e) {
      debugPrint('Error checking permissions: $e');
    } finally {
      setState(() => _isChecking = false);
    }
  }

  Future<void> _requestPermissions() async {
    final result = await _bleService.checkPermissions();

    if (result) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('All permissions granted!'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.of(context).pop(true);
    } else {
      await _checkPermissions();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Some permissions were denied. Please grant all permissions.'),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final allGranted = _permissions.values.every((granted) => granted);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Permissions Required'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(
              Icons.security,
              size: 80,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 24),
            Text(
              'Bluetooth Permissions',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Text(
              'To connect to your BT05 ECG device, we need the following permissions:',
              style: Theme.of(context).textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            
            // Permission list
            ..._permissions.entries.map((entry) {
              return _buildPermissionItem(
                entry.key,
                entry.value,
                _getPermissionDescription(entry.key),
              );
            }),
            
            const SizedBox(height: 32),
            
            if (!allGranted) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.orange),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, color: Colors.orange),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'These permissions are required for Bluetooth connectivity on Android.',
                        style: TextStyle(color: Colors.orange[900]),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],

            const Spacer(),
            
            if (_isChecking)
              const Center(child: CircularProgressIndicator())
            else if (allGranted)
              ElevatedButton.icon(
                onPressed: () => Navigator.of(context).pop(true),
                icon: const Icon(Icons.check_circle),
                label: const Text('Continue'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                ),
              )
            else
              ElevatedButton.icon(
                onPressed: _requestPermissions,
                icon: const Icon(Icons.bluetooth),
                label: const Text('Grant Permissions'),
              ),
            
            const SizedBox(height: 12),
            
            TextButton(
              onPressed: _checkPermissions,
              child: const Text('Refresh Status'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPermissionItem(String name, bool granted, String description) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(
          granted ? Icons.check_circle : Icons.cancel,
          color: granted ? Colors.green : Colors.red,
          size: 32,
        ),
        title: Text(
          name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(description),
        trailing: granted
            ? const Chip(
                label: Text('Granted', style: TextStyle(fontSize: 12)),
                backgroundColor: Colors.green,
                labelStyle: TextStyle(color: Colors.white),
              )
            : const Chip(
                label: Text('Required', style: TextStyle(fontSize: 12)),
                backgroundColor: Colors.orange,
                labelStyle: TextStyle(color: Colors.white),
              ),
      ),
    );
  }

  String _getPermissionDescription(String permission) {
    switch (permission) {
      case 'Bluetooth Scan':
        return 'Scan for nearby BT05 ECG devices';
      case 'Bluetooth Connect':
        return 'Connect to your ECG device';
      case 'Location':
        return 'Required by Android for Bluetooth scanning';
      default:
        return '';
    }
  }
}
