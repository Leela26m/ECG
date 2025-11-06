import 'dart:async';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/ecg_reading.dart';
import '../services/ble_service.dart';
import '../services/ai_analysis_service.dart';
import '../services/perplexity_ai_service.dart';
import '../services/storage_service.dart';
import '../services/firebase_service.dart';
import '../widgets/ecg_waveform_painter.dart';
import 'results_screen.dart';

class RecordingScreen extends StatefulWidget {
  const RecordingScreen({super.key});

  @override
  State<RecordingScreen> createState() => _RecordingScreenState();
}

class _RecordingScreenState extends State<RecordingScreen>
    with TickerProviderStateMixin {
  final _bleService = BLEService();
  final _aiService = AIAnalysisService();
  final _perplexityService = PerplexityAIService();
  final _storageService = StorageService();
  final _firebaseService = FirebaseService();

  bool _isConnecting = false;
  bool _isRecording = false;
  int _recordingDuration = 0;
  int _signalQuality = 0;
  Timer? _recordingTimer;

  final List<double> _ecgData = [];
  int _sweepPosition = 0; // Current position for oscilloscope sweep
  int _maxPoints = 500; // Will be calculated based on screen width for mobile optimization
  StreamSubscription<List<double>>? _ecgSubscription;
  StreamSubscription<int>? _qualitySubscription;

  late AnimationController _pulseController;
  late AnimationController _waveformAnimationController; // For continuous repainting

  @override
  void initState() {
    super.initState();
    
    // Calculate optimal maxPoints based on screen width for mobile
    // Mobile optimization: 1-2 points per pixel for smooth visualization
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final screenWidth = MediaQuery.of(context).size.width;
      setState(() {
        // For mobile: use 1.5x screen width for smooth scrolling effect
        // For tablets/desktop: use more points
        if (screenWidth < 600) {
          _maxPoints = (screenWidth * 1.5).round(); // ~500-600 points for phones
        } else if (screenWidth < 1200) {
          _maxPoints = (screenWidth * 1.2).round(); // ~720-1440 for tablets
        } else {
          _maxPoints = 1000; // Desktop/large screens
        }
      });
    });
    
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);

    // Create animation controller for continuous waveform rendering (like requestAnimationFrame)
    _waveformAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 16), // ~60 FPS
    )..repeat();

    // Listen to animation to trigger repaints
    _waveformAnimationController.addListener(() {
      if (_ecgData.isNotEmpty && mounted) {
        setState(() {}); // Trigger repaint on every frame
      }
    });

    _checkConnectionAndConnect();
  }

  @override
  void dispose() {
    _recordingTimer?.cancel();
    _ecgSubscription?.cancel();
    _qualitySubscription?.cancel();
    _pulseController.dispose();
    _waveformAnimationController.dispose();
    super.dispose();
  }

  Future<void> _checkConnectionAndConnect() async {
    if (_bleService.isConnected) {
      _setupDataStreams();
      return;
    }

    setState(() => _isConnecting = true);

    try {
      // First check and request permissions
      final hasPermissions = await _bleService.checkPermissions();
      
      if (!hasPermissions) {
        if (!mounted) return;
        setState(() => _isConnecting = false);
        
        final shouldContinue = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Permissions Required'),
            content: const Text(
              'Bluetooth permissions are required to connect to your ECG device. '
              'Please grant the necessary permissions.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Grant Permissions'),
              ),
            ],
          ),
        );
        
        if (shouldContinue != true) return;
        
        // Try requesting permissions again
        setState(() => _isConnecting = true);
        final retryPermissions = await _bleService.checkPermissions();
        
        if (!retryPermissions) {
          if (!mounted) return;
          setState(() => _isConnecting = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Permissions denied. Cannot connect to device.'),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }
      }
      
      await _bleService.scanForDevice();
      
      if (_bleService.isConnected) {
        _setupDataStreams();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('BT05 connected successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Connection failed: $e'),
          backgroundColor: Colors.red,
          action: SnackBarAction(
            label: 'Retry',
            textColor: Colors.white,
            onPressed: _checkConnectionAndConnect,
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isConnecting = false);
      }
    }
  }

  void _setupDataStreams() {
    _ecgSubscription = _bleService.ecgDataStream.listen((newData) {
      if (mounted) {
        // EXACT match to web implementation:
        // newData.forEach((dataPoint) => {
        //   const currentPos = sweepPositions.current[i] % line.numPoints;
        //   line.setY(currentPos, yValue);
        //   sweepPositions.current[i] = (currentPos + 1) % line.numPoints;
        // });
        
        newData.forEach((dataPoint) {
          // Calculate current position in circular buffer
          final int currentPos = _sweepPosition % _maxPoints;
          
          // Store data at current position (circular buffer)
          if (_ecgData.length < _maxPoints) {
            _ecgData.add(dataPoint);
          } else {
            _ecgData[currentPos] = dataPoint;
          }
          
          // Increment sweep position (EXACT match to web)
          _sweepPosition = (currentPos + 1) % _maxPoints;
        });
        
        // Trigger repaint (setState handled by animation controller listener)
        if (mounted) setState(() {});
      }
    });

    _qualitySubscription = _bleService.signalQualityStream.listen((quality) {
      if (mounted) {
        setState(() {
          _signalQuality = quality;
        });
      }
    });
  }

  void _startRecording() {
    if (!_bleService.isConnected) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please connect to BT05 device first'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() {
      _isRecording = true;
      _recordingDuration = 0;
      _ecgData.clear();
    });

    _recordingTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        _recordingDuration++;
      });

      // Auto-stop after 30 seconds
      if (_recordingDuration >= 30) {
        _stopRecording();
      }
    });
  }

  Future<void> _stopRecording() async {
    _recordingTimer?.cancel();
    setState(() => _isRecording = false);

    if (_ecgData.isEmpty || _recordingDuration < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Recording too short. Please record at least 10 seconds.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // Show loading dialog
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Analyzing ECG data...'),
              ],
            ),
          ),
        ),
      ),
    );

    try {
      // Step 1: Analyze ECG data with basic signal processing
      final analysisResults = await _aiService.analyzeECG(
        _ecgData,
        _recordingDuration,
      );

      // Get current user
      final user = await _storageService.getUserProfile();

      // Create preliminary ECG reading for AI analysis
      final preliminaryReading = ECGReading(
        id: const Uuid().v4(),
        userId: user?.id ?? 'unknown',
        timestamp: DateTime.now(),
        rawData: _ecgData,
        duration: _recordingDuration,
        heartRate: analysisResults['heartRate'],
        hrv: analysisResults['hrv'],
        classification: analysisResults['classification'],
        signalQuality: analysisResults['signalQuality'],
        intervals: analysisResults['intervals'],
        riskScore: analysisResults['riskScore'],
        detectedAnomalies: analysisResults['detectedAnomalies'],
      );

      // Step 2: Get AI insights from Perplexity (enhanced analysis)
      String? aiInsights;
      String? clinicalSignificance;
      List<String> aiRecommendations = [];
      String urgencyLevel = 'routine';
      
      try {
        final aiAnalysis = await _perplexityService.analyzeECG(preliminaryReading);
        
        // Extract from Perplexity response (keys: clinical_significance, recommendations, urgency_level, etc.)
        clinicalSignificance = aiAnalysis['clinical_significance']?.toString();
        aiRecommendations = List<String>.from(aiAnalysis['recommendations'] ?? []);
        urgencyLevel = aiAnalysis['urgency_level'] ?? 'routine';
        
        // Build comprehensive AI insights text
        final concerns = List<String>.from(aiAnalysis['concerns'] ?? []);
        final patientAdvice = aiAnalysis['patient_advice']?.toString() ?? '';
        
        aiInsights = patientAdvice.isNotEmpty ? patientAdvice : clinicalSignificance;
        
        debugPrint('🤖 AI Analysis completed');
        debugPrint('   Clinical Significance: $clinicalSignificance');
        debugPrint('   Urgency: $urgencyLevel');
        debugPrint('   Concerns: ${concerns.length}');
        debugPrint('   Recommendations: ${aiRecommendations.length}');
      } catch (aiError) {
        debugPrint('⚠️ Perplexity AI analysis failed: $aiError');
        // Continue with basic analysis even if AI fails
      }

      // Create final ECG reading with AI insights
      final reading = preliminaryReading.copyWith(
        notes: aiInsights != null 
          ? 'AI Analysis: $aiInsights${clinicalSignificance != null && clinicalSignificance != aiInsights ? "\n\nClinical Significance: $clinicalSignificance" : ""}'
          : null,
      );

      debugPrint('💾 Saving ECG reading:');
      debugPrint('   ID: ${reading.id}');
      debugPrint('   User ID: ${reading.userId}');
      debugPrint('   Heart Rate: ${reading.heartRate} BPM');
      debugPrint('   Classification: ${reading.classification}');
      debugPrint('   Timestamp: ${reading.timestamp}');

      // Save reading to Firebase and local storage
      try {
        if (_firebaseService.isAuthenticated) {
          // Save to Firebase Firestore
          await _firebaseService.saveECGReading(reading);
          debugPrint('✅ ECG reading saved to Firebase (ID: ${reading.id})');
        } else {
          debugPrint('⚠️ User not authenticated, skipping Firebase save');
        }
      } catch (firebaseError) {
        debugPrint('❌ Firebase save failed: $firebaseError');
      }
      
      // Always save locally as backup
      await _storageService.saveECGReading(reading);
      debugPrint('📱 ECG reading saved locally (ID: ${reading.id})');
      
      // Verify local save
      final allReadings = await _storageService.getECGReadings();
      debugPrint('✔️ Total readings in local storage: ${allReadings.length}');

      // Close loading dialog
      if (!mounted) return;
      Navigator.of(context).pop();

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.cloud_done, color: Colors.white),
              const SizedBox(width: 12),
              Text(_firebaseService.isAuthenticated 
                ? '✅ ECG saved to cloud!'
                : '📱 ECG saved locally'),
            ],
          ),
          backgroundColor: Colors.green.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );

      // Navigate to results
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => ResultsScreen(reading: reading),
        ),
      );
    } catch (e) {
      // Close loading dialog
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Analysis failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: Colors.deepPurple),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        actions: [
          if (_bleService.isConnected)
            Container(
              margin: const EdgeInsets.all(8),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.green.shade400, Colors.teal.shade400],
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.green.withOpacity(0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.bluetooth_connected_rounded, color: Colors.white, size: 20),
                  SizedBox(width: 8),
                  Text(
                    'Connected',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.blue.shade50,
              Colors.purple.shade50,
              Colors.white,
            ],
          ),
        ),
        child: _isConnecting
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(32),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.deepPurple.withOpacity(0.2),
                            blurRadius: 30,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: const CircularProgressIndicator(strokeWidth: 3),
                    ),
                    const SizedBox(height: 28),
                    const Text(
                      'Connecting to BT05...',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Please wait',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              )
            : SafeArea(
                child: Column(
                  children: [
                    const SizedBox(height: 16),

                    // ECG Waveform display
                    Expanded(
                      flex: 3,
                      child: _buildECGDisplay(),
                    ),

                    // Recording info
                    _buildRecordingInfo(),

                    // Control buttons
                    _buildControls(),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildECGDisplay() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.deepPurple.shade400, Colors.purple.shade400],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.deepPurple.withOpacity(0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.monitor_heart_rounded, color: Colors.white, size: 22),
                ),
                const SizedBox(width: 14),
                const Text(
                  'Live ECG Waveform',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey[800]!, width: 2),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: _ecgData.isEmpty
                      ? _buildEmptyState()
                      : CustomPaint(
                          painter: ECGWaveformPainter(
                            data: _ecgData,
                            isRecording: _isRecording,
                            sweepPosition: _sweepPosition,
                            maxPoints: _maxPoints,
                            waveformColor: const Color(0xFF48d967), // Green oscilloscope color
                          ),
                          size: Size.infinite,
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ScaleTransition(
            scale: Tween<double>(begin: 0.8, end: 1.2).animate(
              CurvedAnimation(
                parent: _pulseController,
                curve: Curves.easeInOut,
              ),
            ),
            child: Icon(
              Icons.favorite,
              size: 80,
              color: Colors.red.withOpacity(0.5),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Press Start to begin recording',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecordingInfo() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildInfoItem(
            Icons.timer_rounded,
            'Duration',
            _formatDuration(_recordingDuration),
            Colors.blue,
          ),
          Container(
            width: 1,
            height: 40,
            color: Colors.grey.shade300,
          ),
          _buildInfoItem(
            Icons.data_usage_rounded,
            'Samples',
            '${_ecgData.length}',
            Colors.purple,
          ),
          Container(
            width: 1,
            height: 40,
            color: Colors.grey.shade300,
          ),
          _buildInfoItem(
            Icons.flag_rounded,
            'Target',
            '30s',
            Colors.orange,
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItem(IconData icon, String label, String value, Color color) {
    return Expanded(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [color.withOpacity(0.1), color.withOpacity(0.05)],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 10),
          Text(
            label,
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControls() {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (_isRecording) ...[
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.red.shade400, Colors.pink.shade400],
                ),
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: Colors.red.withOpacity(0.4),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: _stopRecording,
                  borderRadius: BorderRadius.circular(30),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.stop_rounded, color: Colors.white, size: 28),
                        SizedBox(width: 12),
                        Text(
                          'Stop Recording',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ] else ...[
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: _bleService.isConnected
                      ? [Colors.deepPurple.shade600, Colors.purple.shade400]
                      : [Colors.grey.shade400, Colors.grey.shade300],
                ),
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: (_bleService.isConnected ? Colors.deepPurple : Colors.grey).withOpacity(0.4),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: _bleService.isConnected ? _startRecording : null,
                  borderRadius: BorderRadius.circular(30),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.play_arrow_rounded,
                          color: _bleService.isConnected ? Colors.white : Colors.grey.shade600,
                          size: 28,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Start Recording',
                          style: TextStyle(
                            color: _bleService.isConnected ? Colors.white : Colors.grey.shade600,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _formatDuration(int seconds) {
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }
}
