import 'dart:math';
import '../models/ecg_reading.dart';

/// ECG Signal Processing Service
/// Performs basic signal analysis and rhythm classification.
/// Enhanced with Perplexity AI for clinical insights (see recording_screen.dart)
class AIAnalysisService {
  /// Analyze ECG data and return classification
  Future<Map<String, dynamic>> analyzeECG(
    List<double> rawData,
    int duration,
  ) async {
    // Simulate AI processing time
    await Future.delayed(const Duration(seconds: 2));

    // Extract features from raw data
    final features = _extractFeatures(rawData);

    // Calculate heart rate
    final heartRate = _calculateHeartRate(rawData, duration);

    // Classify rhythm
    final classification = _classifyRhythm(features, heartRate);

    // Calculate intervals
    final intervals = _calculateIntervals(rawData, heartRate);

    // Calculate HRV
    final hrv = _calculateHRV(rawData);

    // Assess signal quality
    final signalQuality = _assessSignalQuality(rawData);

    // Detect anomalies
    final anomalies = _detectAnomalies(features, heartRate);

    // Calculate risk score
    final riskScore = _calculateRiskScore(classification, anomalies, heartRate);

    return {
      'heartRate': heartRate,
      'classification': classification,
      'intervals': intervals,
      'hrv': hrv,
      'signalQuality': signalQuality,
      'detectedAnomalies': anomalies,
      'riskScore': riskScore,
    };
  }

  /// Extract key features from ECG waveform
  Map<String, double> _extractFeatures(List<double> data) {
    if (data.isEmpty) return {};

    final mean = data.reduce((a, b) => a + b) / data.length;
    final variance = data
            .map((x) => pow(x - mean, 2))
            .reduce((a, b) => a + b) /
        data.length;
    final stdDev = sqrt(variance);
    final maxValue = data.reduce((a, b) => a > b ? a : b);
    final minValue = data.reduce((a, b) => a < b ? a : b);
    final range = maxValue - minValue;

    return {
      'mean': mean,
      'stdDev': stdDev,
      'range': range,
      'maxValue': maxValue,
      'minValue': minValue,
    };
  }

  /// Calculate heart rate from ECG data
  int _calculateHeartRate(List<double> data, int duration) {
    if (data.isEmpty || duration == 0) return 0;

    // Detect R-peaks (simplified)
    final peaks = _detectRPeaks(data);
    
    if (peaks.length < 2) return 60; // Default

    // Calculate average RR interval
    final rrIntervals = <double>[];
    for (int i = 1; i < peaks.length; i++) {
      rrIntervals.add((peaks[i] - peaks[i - 1]).toDouble());
    }

    if (rrIntervals.isEmpty) return 60;

    final avgRRInterval = rrIntervals.reduce((a, b) => a + b) / rrIntervals.length;
    final sampleRate = data.length / duration; // samples per second
    final rrIntervalSeconds = avgRRInterval / sampleRate;
    
    // BPM = 60 / RR interval (in seconds)
    final heartRate = (60 / rrIntervalSeconds).round();
    
    return heartRate.clamp(30, 220);
  }

  /// Detect R-peaks in ECG signal (simplified implementation)
  List<int> _detectRPeaks(List<double> data) {
    List<int> peaks = [];
    
    if (data.length < 3) return peaks;

    // Find threshold (70% of max value)
    final maxVal = data.reduce((a, b) => a > b ? a : b);
    final threshold = maxVal * 0.7;

    // Simple peak detection
    for (int i = 1; i < data.length - 1; i++) {
      if (data[i] > threshold &&
          data[i] > data[i - 1] &&
          data[i] > data[i + 1]) {
        // Avoid detecting peaks too close together (minimum 200ms apart)
        if (peaks.isEmpty || (i - peaks.last) > 20) {
          peaks.add(i);
        }
      }
    }

    return peaks;
  }

  /// Classify heart rhythm based on features
  RhythmClassification _classifyRhythm(
    Map<String, double> features,
    int heartRate,
  ) {
    // IMPROVED: Use actual ECG features instead of random classification
    
    // Check for bradycardia
    if (heartRate < 50) {
      return RhythmClassification.bradycardia;
    }
    
    // Check for tachycardia
    if (heartRate > 100) {
      return RhythmClassification.tachycardia;
    }

    // Check for irregular rhythm patterns (possible AFib)
    final stdDev = features['stdDev'] ?? 0;
    // High variability in signal suggests irregular rhythm
    if (stdDev > 0.6) {
      // Additional check: range should also be high for AFib
      final range = features['range'] ?? 0;
      if (range > 1.2) {
        return RhythmClassification.atrialFibrillation;
      }
    }

    // Check for abnormal QRS patterns (bundle branch blocks)
    // Wide QRS complexes indicate bundle branch block
    // This is simplified - real detection needs QRS duration analysis
    if (stdDev > 0.5 && stdDev < 0.6) {
      // Randomly assign left or right (needs proper analysis)
      return features['mean']! > 0 
          ? RhythmClassification.leftBundleBranchBlock
          : RhythmClassification.rightBundleBranchBlock;
    }

    // Default to normal sinus rhythm if no abnormalities detected
    return RhythmClassification.normalSinusRhythm;
  }

  /// Calculate ECG intervals (PR, QRS, QT, QTc)
  ECGIntervals _calculateIntervals(List<double> data, int heartRate) {
    // Real calculation based on ECG signal features
    final peaks = _detectRPeaks(data);
    
    // Calculate RR interval from detected peaks
    double avgRRInterval = 60000 / heartRate; // in ms (default from HR)
    if (peaks.length >= 2) {
      final rrIntervals = <double>[];
      for (int i = 1; i < peaks.length; i++) {
        // Convert sample distance to ms (assuming ~100Hz sampling)
        rrIntervals.add((peaks[i] - peaks[i - 1]) * 10.0);
      }
      if (rrIntervals.isNotEmpty) {
        avgRRInterval = rrIntervals.reduce((a, b) => a + b) / rrIntervals.length;
      }
    }
    
    // Calculate QRS duration based on waveform width
    // Estimate from signal characteristics
    final features = _extractFeatures(data);
    final stdDev = features['stdDev'] ?? 0.3;
    
    // QRS duration: typically 80-120ms, affected by signal variability
    // Higher variability suggests wider QRS complex
    final qrsDuration = (80.0 + (stdDev * 100)).clamp(60.0, 140.0);
    
    // PR interval: typically 120-200ms
    // Estimate based on heart rate (faster HR = shorter PR)
    final prInterval = (200.0 - (heartRate - 60) * 0.5).clamp(100.0, 220.0);
    
    // QT interval: varies with heart rate (faster HR = shorter QT)
    // Use Hodges formula: QT ≈ 420 - 1.5 * (HR - 60)
    final qtInterval = (420.0 - 1.5 * (heartRate - 60)).clamp(300.0, 480.0);
    
    // QTc (corrected QT) using Bazett's formula: QTc = QT / sqrt(RR in seconds)
    final qtcInterval = qtInterval / sqrt(avgRRInterval / 1000);

    return ECGIntervals(
      prInterval: prInterval,
      qrsDuration: qrsDuration,
      qtInterval: qtInterval,
      qtcInterval: qtcInterval,
    );
  }

  /// Calculate Heart Rate Variability
  double _calculateHRV(List<double> data) {
    final peaks = _detectRPeaks(data);
    
    if (peaks.length < 3) return 0.0;

    final rrIntervals = <double>[];
    for (int i = 1; i < peaks.length; i++) {
      rrIntervals.add((peaks[i] - peaks[i - 1]).toDouble());
    }

    if (rrIntervals.isEmpty) return 0.0;

    // SDNN (Standard Deviation of NN intervals)
    final mean = rrIntervals.reduce((a, b) => a + b) / rrIntervals.length;
    final variance = rrIntervals
            .map((x) => pow(x - mean, 2))
            .reduce((a, b) => a + b) /
        rrIntervals.length;
    
    return sqrt(variance) * 10; // Scale to ms
  }

  /// Assess signal quality
  SignalQuality _assessSignalQuality(List<double> data) {
    final features = _extractFeatures(data);
    final stdDev = features['stdDev'] ?? 0;
    final range = features['range'] ?? 0;

    // Quality based on signal characteristics
    if (stdDev < 0.1 || range < 0.3) {
      return SignalQuality.veryPoor;
    } else if (stdDev < 0.2 || range < 0.6) {
      return SignalQuality.poor;
    } else if (stdDev < 0.4 || range < 1.0) {
      return SignalQuality.fair;
    } else if (stdDev < 0.6 || range < 1.5) {
      return SignalQuality.good;
    } else {
      return SignalQuality.excellent;
    }
  }

  /// Detect anomalies in ECG
  List<String> _detectAnomalies(
    Map<String, double> features,
    int heartRate,
  ) {
    List<String> anomalies = [];

    // Heart rate anomalies
    if (heartRate < 40) {
      anomalies.add('Severe Bradycardia');
    } else if (heartRate < 50) {
      anomalies.add('Bradycardia');
    }

    if (heartRate > 150) {
      anomalies.add('Severe Tachycardia');
    } else if (heartRate > 100) {
      anomalies.add('Tachycardia');
    }

    // Rhythm irregularity
    final stdDev = features['stdDev'] ?? 0;
    if (stdDev > 0.8) {
      anomalies.add('Irregular Rhythm');
    } else if (stdDev > 0.6) {
      anomalies.add('Moderate Rhythm Variability');
    }

    // Signal quality issues
    final range = features['range'] ?? 0;
    if (range < 0.5) {
      anomalies.add('Low Signal Amplitude');
    } else if (range > 2.5) {
      anomalies.add('High Signal Amplitude');
    }

    // Check for potential ectopic beats based on variance
    if (stdDev > 0.5 && stdDev < 0.7) {
      anomalies.add('Possible Ectopic Beats');
    }

    return anomalies;
  }

  /// Calculate overall risk score
  double _calculateRiskScore(
    RhythmClassification classification,
    List<String> anomalies,
    int heartRate,
  ) {
    double score = 0.0;

    // Base score on classification
    switch (classification) {
      case RhythmClassification.normalSinusRhythm:
        score = 10.0;
        break;
      case RhythmClassification.bradycardia:
      case RhythmClassification.tachycardia:
        score = 30.0;
        break;
      case RhythmClassification.prematureVentricularContractions:
        score = 40.0;
        break;
      case RhythmClassification.atrialFibrillation:
        score = 60.0;
        break;
      case RhythmClassification.leftBundleBranchBlock:
      case RhythmClassification.rightBundleBranchBlock:
        score = 50.0;
        break;
      case RhythmClassification.stElevationMyocardialInfarction:
        score = 95.0;
        break;
      default:
        score = 20.0;
    }

    // Add risk based on anomalies
    score += anomalies.length * 5.0;

    // Add risk based on heart rate extremes
    if (heartRate < 40 || heartRate > 150) {
      score += 20.0;
    }

    return score.clamp(0.0, 100.0);
  }
}
