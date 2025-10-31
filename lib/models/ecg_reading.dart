import 'package:equatable/equatable.dart';

enum RhythmClassification {
  normalSinusRhythm,
  atrialFibrillation,
  tachycardia,
  bradycardia,
  prematureVentricularContractions,
  leftBundleBranchBlock,
  rightBundleBranchBlock,
  stElevationMyocardialInfarction,
  inconclusive,
  noAnalysis,
}

enum SignalQuality {
  excellent,
  good,
  fair,
  poor,
  veryPoor,
}

class ECGIntervals {
  final double? prInterval; // in ms
  final double? qrsDuration; // in ms
  final double? qtInterval; // in ms
  final double? qtcInterval; // corrected QT interval in ms

  const ECGIntervals({
    this.prInterval,
    this.qrsDuration,
    this.qtInterval,
    this.qtcInterval,
  });

  Map<String, dynamic> toJson() {
    return {
      'prInterval': prInterval,
      'qrsDuration': qrsDuration,
      'qtInterval': qtInterval,
      'qtcInterval': qtcInterval,
    };
  }

  factory ECGIntervals.fromJson(Map<String, dynamic> json) {
    return ECGIntervals(
      prInterval: json['prInterval']?.toDouble(),
      qrsDuration: json['qrsDuration']?.toDouble(),
      qtInterval: json['qtInterval']?.toDouble(),
      qtcInterval: json['qtcInterval']?.toDouble(),
    );
  }
}

class ECGReading extends Equatable {
  final String id;
  final String userId;
  final DateTime timestamp;
  final List<double> rawData; // ECG waveform data points
  final int duration; // in seconds
  final int heartRate; // BPM
  final double? hrv; // Heart Rate Variability in ms
  final RhythmClassification classification;
  final SignalQuality signalQuality;
  final ECGIntervals intervals;
  final double? riskScore; // 0-100
  final List<String> detectedAnomalies;
  final String? notes;
  final List<String> symptoms;
  final String? activity;
  final bool sharedWithDoctor;

  const ECGReading({
    required this.id,
    required this.userId,
    required this.timestamp,
    required this.rawData,
    required this.duration,
    required this.heartRate,
    this.hrv,
    required this.classification,
    required this.signalQuality,
    required this.intervals,
    this.riskScore,
    this.detectedAnomalies = const [],
    this.notes,
    this.symptoms = const [],
    this.activity,
    this.sharedWithDoctor = false,
  });

  ECGReading copyWith({
    String? id,
    String? userId,
    DateTime? timestamp,
    List<double>? rawData,
    int? duration,
    int? heartRate,
    double? hrv,
    RhythmClassification? classification,
    SignalQuality? signalQuality,
    ECGIntervals? intervals,
    double? riskScore,
    List<String>? detectedAnomalies,
    String? notes,
    List<String>? symptoms,
    String? activity,
    bool? sharedWithDoctor,
  }) {
    return ECGReading(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      timestamp: timestamp ?? this.timestamp,
      rawData: rawData ?? this.rawData,
      duration: duration ?? this.duration,
      heartRate: heartRate ?? this.heartRate,
      hrv: hrv ?? this.hrv,
      classification: classification ?? this.classification,
      signalQuality: signalQuality ?? this.signalQuality,
      intervals: intervals ?? this.intervals,
      riskScore: riskScore ?? this.riskScore,
      detectedAnomalies: detectedAnomalies ?? this.detectedAnomalies,
      notes: notes ?? this.notes,
      symptoms: symptoms ?? this.symptoms,
      activity: activity ?? this.activity,
      sharedWithDoctor: sharedWithDoctor ?? this.sharedWithDoctor,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'timestamp': timestamp.toIso8601String(),
      'rawData': rawData,
      'duration': duration,
      'heartRate': heartRate,
      'hrv': hrv,
      'classification': classification.name,
      'signalQuality': signalQuality.name,
      'intervals': intervals.toJson(),
      'riskScore': riskScore,
      'detectedAnomalies': detectedAnomalies,
      'notes': notes,
      'symptoms': symptoms,
      'activity': activity,
      'sharedWithDoctor': sharedWithDoctor,
    };
  }

  factory ECGReading.fromJson(Map<String, dynamic> json) {
    return ECGReading(
      id: json['id'],
      userId: json['userId'],
      timestamp: DateTime.parse(json['timestamp']),
      rawData: List<double>.from(json['rawData']),
      duration: json['duration'],
      heartRate: json['heartRate'],
      hrv: json['hrv']?.toDouble(),
      classification: RhythmClassification.values.firstWhere(
        (e) => e.name == json['classification'],
        orElse: () => RhythmClassification.inconclusive,
      ),
      signalQuality: SignalQuality.values.firstWhere(
        (e) => e.name == json['signalQuality'],
        orElse: () => SignalQuality.fair,
      ),
      intervals: ECGIntervals.fromJson(json['intervals']),
      riskScore: json['riskScore']?.toDouble(),
      detectedAnomalies: List<String>.from(json['detectedAnomalies'] ?? []),
      notes: json['notes'],
      symptoms: List<String>.from(json['symptoms'] ?? []),
      activity: json['activity'],
      sharedWithDoctor: json['sharedWithDoctor'] ?? false,
    );
  }

  String get classificationText {
    switch (classification) {
      case RhythmClassification.normalSinusRhythm:
        return 'Normal Sinus Rhythm';
      case RhythmClassification.atrialFibrillation:
        return 'Atrial Fibrillation (AFib)';
      case RhythmClassification.tachycardia:
        return 'Tachycardia';
      case RhythmClassification.bradycardia:
        return 'Bradycardia';
      case RhythmClassification.prematureVentricularContractions:
        return 'Premature Ventricular Contractions (PVCs)';
      case RhythmClassification.leftBundleBranchBlock:
        return 'Left Bundle Branch Block (LBBB)';
      case RhythmClassification.rightBundleBranchBlock:
        return 'Right Bundle Branch Block (RBBB)';
      case RhythmClassification.stElevationMyocardialInfarction:
        return 'ST-Elevation MI (STEMI) - Seek Emergency Care';
      case RhythmClassification.inconclusive:
        return 'Inconclusive';
      case RhythmClassification.noAnalysis:
        return 'No Analysis';
    }
  }

  @override
  List<Object?> get props => [
        id,
        userId,
        timestamp,
        rawData,
        duration,
        heartRate,
        hrv,
        classification,
        signalQuality,
        intervals,
        riskScore,
        detectedAnomalies,
        notes,
        symptoms,
        activity,
        sharedWithDoctor,
      ];
}
