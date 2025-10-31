import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';

enum BLEConnectionState {
  disconnected,
  scanning,
  connecting,
  connected,
  error,
}

/// Singleton BLE Service to manage BT05 device connection
/// This ensures only ONE instance manages Bluetooth across the entire app
class BLEService extends ChangeNotifier {
  // Singleton instance
  static final BLEService _instance = BLEService._internal();
  factory BLEService() => _instance;
  BLEService._internal();

  // BT05 device name
  static const String targetDeviceName = 'BT05';

  // State management
  BLEConnectionState _connectionState = BLEConnectionState.disconnected;
  BluetoothDevice? _connectedDevice;
  BluetoothCharacteristic? _dataCharacteristic;
  
  // Stream controllers
  final StreamController<List<double>> _ecgDataController =
      StreamController<List<double>>.broadcast();
  final StreamController<int> _signalQualityController =
      StreamController<int>.broadcast();

  // Subscription management
  StreamSubscription<BluetoothConnectionState>? _connectionSubscription;
  StreamSubscription<List<int>>? _characteristicSubscription;
  StreamSubscription<List<ScanResult>>? _scanSubscription;
  Timer? _qualityTimer;

  // Getters
  BLEConnectionState get connectionState => _connectionState;
  BluetoothDevice? get connectedDevice => _connectedDevice;
  Stream<List<double>> get ecgDataStream => _ecgDataController.stream;
  Stream<int> get signalQualityStream => _signalQualityController.stream;
  bool get isConnected => _connectionState == BLEConnectionState.connected;

  // Buffer for incoming data
  final List<double> _dataBuffer = [];
  int _lastEmittedQuality = 0;
  
  // Text buffer for parsing text-based ECG values from BT05
  String _textBuffer = '';

  /// Check and request Bluetooth permissions
  Future<bool> checkPermissions() async {
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        // Request permissions one by one for better debugging
        debugPrint('Requesting Bluetooth permissions...');
        
        final bluetoothScan = await Permission.bluetoothScan.request();
        debugPrint('Bluetooth Scan: ${bluetoothScan.name}');
        
        final bluetoothConnect = await Permission.bluetoothConnect.request();
        debugPrint('Bluetooth Connect: ${bluetoothConnect.name}');
        
        final location = await Permission.locationWhenInUse.request();
        debugPrint('Location: ${location.name}');

        final allGranted = bluetoothScan.isGranted && 
                          bluetoothConnect.isGranted && 
                          location.isGranted;
        
        if (!allGranted) {
          debugPrint('Some permissions were denied:');
          debugPrint('  Bluetooth Scan: ${bluetoothScan.isGranted}');
          debugPrint('  Bluetooth Connect: ${bluetoothConnect.isGranted}');
          debugPrint('  Location: ${location.isGranted}');
          
          // Check if permanently denied
          if (bluetoothScan.isPermanentlyDenied || 
              bluetoothConnect.isPermanentlyDenied || 
              location.isPermanentlyDenied) {
            debugPrint('Some permissions are permanently denied. Opening settings...');
            await openAppSettings();
          }
        }
        
        return allGranted;
      } else if (defaultTargetPlatform == TargetPlatform.iOS) {
        debugPrint('Requesting iOS Bluetooth permission...');
        var status = await Permission.bluetooth.request();
        debugPrint('iOS Bluetooth: ${status.name}');
        
        if (status.isPermanentlyDenied) {
          await openAppSettings();
        }
        
        return status.isGranted;
      }
      return true;
    } catch (e) {
      debugPrint('Error requesting permissions: $e');
      return false;
    }
  }

  /// Check if Bluetooth is available and turned on
  Future<bool> isBluetoothAvailable() async {
    try {
      if (await FlutterBluePlus.isSupported == false) {
        debugPrint('Bluetooth not supported by this device');
        return false;
      }

      // Check if Bluetooth adapter is on
      var adapterState = await FlutterBluePlus.adapterState.first;
      return adapterState == BluetoothAdapterState.on;
    } catch (e) {
      debugPrint('Error checking Bluetooth availability: $e');
      return false;
    }
  }

  /// Scan for BT05 device
  Future<void> scanForDevice() async {
    if (_connectionState == BLEConnectionState.scanning) {
      debugPrint('Already scanning');
      return;
    }

    try {
      // Check permissions and Bluetooth availability
      final hasPermission = await checkPermissions();
      if (!hasPermission) {
        _updateState(BLEConnectionState.error);
        throw Exception('Bluetooth permissions not granted');
      }

      final isAvailable = await isBluetoothAvailable();
      if (!isAvailable) {
        _updateState(BLEConnectionState.error);
        throw Exception('Bluetooth is not available or turned off');
      }

      _updateState(BLEConnectionState.scanning);
      debugPrint('Scanning for $targetDeviceName...');

      // Start scanning
      await FlutterBluePlus.startScan(
        timeout: const Duration(seconds: 15),
        androidUsesFineLocation: true,
      );

      // Listen to scan results
      _scanSubscription = FlutterBluePlus.scanResults.listen((results) {
        for (ScanResult result in results) {
          debugPrint('Found device: ${result.device.platformName}');
          
          if (result.device.platformName.contains(targetDeviceName)) {
            debugPrint('BT05 device found!');
            FlutterBluePlus.stopScan();
            connectToDevice(result.device);
            return;
          }
        }
      });

      // Handle scan completion
      await Future.delayed(const Duration(seconds: 15));
      await FlutterBluePlus.stopScan();
      
      if (_connectionState == BLEConnectionState.scanning) {
        _updateState(BLEConnectionState.disconnected);
        throw Exception('BT05 device not found');
      }
    } catch (e) {
      debugPrint('Error scanning for device: $e');
      _updateState(BLEConnectionState.error);
      await FlutterBluePlus.stopScan();
      rethrow;
    }
  }

  /// Connect to the BT05 device
  Future<void> connectToDevice(BluetoothDevice device) async {
    try {
      _updateState(BLEConnectionState.connecting);
      _connectedDevice = device;
      
      debugPrint('Connecting to ${device.platformName}...');

      // Connect to device
      await device.connect(
        timeout: const Duration(seconds: 15),
        autoConnect: false,
      );

      // Listen to connection state
      _connectionSubscription = device.connectionState.listen((state) {
        if (state == BluetoothConnectionState.disconnected) {
          debugPrint('Device disconnected');
          disconnect();
        }
      });

      // Discover services
      List<BluetoothService> services = await device.discoverServices();
      debugPrint('Discovered ${services.length} services');

      // Find the ECG data characteristic
      // BT05 typically uses FFE0/FFE1 service/characteristic or custom UUIDs
      debugPrint('🔍 Discovering services and characteristics...');
      
      BluetoothCharacteristic? bestCandidate;
      
      for (BluetoothService service in services) {
        debugPrint('Service: ${service.uuid}');
        
        // Skip standard GATT services entirely
        if (service.uuid.toString().startsWith('00001801') || 
            service.uuid.toString().startsWith('00001800')) {
          debugPrint('  ⏭️ Skipping standard GATT service');
          continue;
        }
        
        for (BluetoothCharacteristic characteristic in service.characteristics) {
          debugPrint('  Characteristic: ${characteristic.uuid}');
          debugPrint('    Properties: notify=${characteristic.properties.notify}, '
                    'indicate=${characteristic.properties.indicate}, '
                    'read=${characteristic.properties.read}, '
                    'write=${characteristic.properties.write}');
          
          // Look for characteristics with notify capability (typical for ECG data streaming)
          if (characteristic.properties.notify) {
            bestCandidate = characteristic;
            debugPrint('    ✨ Found notify-capable characteristic (ECG candidate)');
          }
        }
      }
      
      // Subscribe to the best candidate (non-GATT service with notify)
      if (bestCandidate != null) {
        _dataCharacteristic = bestCandidate;
        await bestCandidate.setNotifyValue(true);
        
        // Subscribe to characteristic updates
        _characteristicSubscription = bestCandidate.lastValueStream.listen(
          _processIncomingData,
          onError: (error) {
            debugPrint('❌ Characteristic stream error: $error');
          },
        );
        
        debugPrint('✅ Subscribed to ECG data characteristic: ${bestCandidate.uuid}');
      }

      if (_dataCharacteristic == null) {
        throw Exception('ECG data characteristic not found');
      }

      _updateState(BLEConnectionState.connected);
      
      // Start emitting default good quality when connected
      // This will be overridden once actual data is received
      _lastEmittedQuality = 85;
      _signalQualityController.add(85);
      
      // Start a timer to periodically emit quality (in case no data flows)
      _qualityTimer?.cancel();
      _qualityTimer = Timer.periodic(const Duration(milliseconds: 500), (timer) {
        if (_connectionState == BLEConnectionState.connected) {
          // If no quality update in the last second, emit default good quality
          _signalQualityController.add(_lastEmittedQuality);
        } else {
          timer.cancel();
        }
      });
      
      debugPrint('Successfully connected to BT05');
    } catch (e) {
      debugPrint('Error connecting to device: $e');
      _updateState(BLEConnectionState.error);
      await disconnect();
      rethrow;
    }
  }

  /// Process incoming ECG data from BT05
  /// BT05 sends text format: "0.92\r\n-0.66\r\n3.35\r\n..."
  void _processIncomingData(List<int> data) {
    try {
      if (data.isEmpty) {
        debugPrint('⚠️ Empty data received');
        return;
      }
      
      // Convert bytes to UTF-8 string and append to buffer
      String incomingText = String.fromCharCodes(data);
      _textBuffer += incomingText;
      
      // Split by newlines and process complete lines
      List<String> lines = _textBuffer.split('\n');
      
      // Keep the last incomplete line in the buffer
      _textBuffer = lines.removeLast();
      
      // Parse each complete line as a voltage value
      List<double> ecgValues = [];
      for (String line in lines) {
        line = line.trim(); // Remove \r and whitespace
        if (line.isEmpty) continue;
        
        try {
          // Parse the voltage value directly from text
          double voltage = double.parse(line);
          
          // The values are already in voltage format (e.g., 0.92V, -0.66V)
          // Normalize to ±1.0 range for display (assuming ±3.3V range)
          double normalized = voltage / 3.3;
          
          // Clamp to ±1.0 range
          normalized = normalized.clamp(-1.0, 1.0);
          
          ecgValues.add(normalized);
        } catch (e) {
          debugPrint('⚠️ Failed to parse line: "$line" - $e');
        }
      }
      
      if (ecgValues.isEmpty) return;
      
      // Debug: Log parsed data periodically
      if (ecgValues.length > 0 && _dataBuffer.length % 100 == 0) {
        debugPrint('💓 Parsed ${ecgValues.length} values: ${ecgValues.take(5).map((v) => v.toStringAsFixed(3)).join(", ")}...');
      }

      // Add to buffer
      _dataBuffer.addAll(ecgValues);

      // Calculate signal quality based on actual signal characteristics
      int quality = _calculateSignalQuality(ecgValues);
      _lastEmittedQuality = quality;
      _signalQualityController.add(quality);

      // Emit data frequently for real-time plotting (every 5 samples)
      if (_dataBuffer.length >= 5) {
        List<double> chunk = List.from(_dataBuffer);
        _ecgDataController.add(chunk);
        _dataBuffer.clear();
      }
    } catch (e) {
      debugPrint('❌ Error processing incoming data: $e');
    }
  }

  /// Calculate signal quality based on noise and artifacts
  int _calculateSignalQuality(List<double> data) {
    // If no data yet, assume good quality when connected
    if (data.isEmpty) return 85;
    
    // If we have very few data points, assume good quality
    if (data.length < 3) return 85;

    try {
      // Calculate basic statistics
      double mean = data.reduce((a, b) => a + b) / data.length;
      double variance = data.map((x) => (x - mean) * (x - mean)).reduce((a, b) => a + b) / data.length;
      double stdDev = variance > 0 ? sqrt(variance) : 0;
      double range = data.reduce((a, b) => a > b ? a : b) - data.reduce((a, b) => a < b ? a : b);

      // Start with perfect quality
      int quality = 100;

      // Check for flat line (no variation)
      if (stdDev < 0.01) {
        quality = 40; // Flat line indicates poor contact
      }
      // Check for excessive noise (very high variance)
      else if (stdDev > 1.5) {
        quality = 50; // Too much noise
      }
      // Check for reasonable signal range
      else if (range < 0.1) {
        quality = 60; // Signal too weak
      }
      // Check for signal clipping (saturated)
      else if (range > 3.2) {
        quality = 55; // Signal saturated
      }
      // Good signal
      else {
        // Calculate quality based on signal-to-noise ratio
        double snr = mean / (stdDev + 0.001);
        
        if (snr > 5) quality = 95; // Excellent
        else if (snr > 3) quality = 85; // Good
        else if (snr > 2) quality = 75; // Fair
        else quality = 65; // Acceptable
      }
      
      return quality.clamp(0, 100);
    } catch (e) {
      debugPrint('Error calculating quality: $e');
      return 70; // Default to fair quality on error
    }
  }

  /// Disconnect from device
  Future<void> disconnect() async {
    try {
      await _characteristicSubscription?.cancel();
      await _connectionSubscription?.cancel();
      await _scanSubscription?.cancel();
      _qualityTimer?.cancel();
      _qualityTimer = null;
      
      if (_connectedDevice != null) {
        await _connectedDevice!.disconnect();
      }
      
      _connectedDevice = null;
      _dataCharacteristic = null;
      _dataBuffer.clear();
      _lastEmittedQuality = 0;
      
      _updateState(BLEConnectionState.disconnected);
      debugPrint('Disconnected from device');
    } catch (e) {
      debugPrint('Error disconnecting: $e');
    }
  }

  /// Update connection state and notify listeners
  void _updateState(BLEConnectionState state) {
    _connectionState = state;
    notifyListeners();
  }

  /// Clean up resources
  @override
  void dispose() {
    disconnect();
    _ecgDataController.close();
    _signalQualityController.close();
    super.dispose();
  }
}
