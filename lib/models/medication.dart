import 'package:equatable/equatable.dart';

class Medication extends Equatable {
  final String id;
  final String userId;
  final String name;
  final String dosage;
  final String frequency; // e.g., "Once daily", "Twice daily"
  final List<String> times; // e.g., ["08:00", "20:00"]
  final String? purpose;
  final DateTime startDate;
  final DateTime? endDate;
  final bool isActive;
  final List<String> sideEffects;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Medication({
    required this.id,
    required this.userId,
    required this.name,
    required this.dosage,
    required this.frequency,
    required this.times,
    this.purpose,
    required this.startDate,
    this.endDate,
    this.isActive = true,
    this.sideEffects = const [],
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  @override
  List<Object?> get props => [
        id,
        userId,
        name,
        dosage,
        frequency,
        times,
        purpose,
        startDate,
        endDate,
        isActive,
        sideEffects,
        notes,
        createdAt,
        updatedAt,
      ];

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'name': name,
        'dosage': dosage,
        'frequency': frequency,
        'times': times,
        'purpose': purpose,
        'startDate': startDate.toIso8601String(),
        'endDate': endDate?.toIso8601String(),
        'isActive': isActive,
        'sideEffects': sideEffects,
        'notes': notes,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory Medication.fromJson(Map<String, dynamic> json) => Medication(
        id: json['id'] as String,
        userId: json['userId'] as String,
        name: json['name'] as String,
        dosage: json['dosage'] as String,
        frequency: json['frequency'] as String,
        times: (json['times'] as List<dynamic>).map((e) => e as String).toList(),
        purpose: json['purpose'] as String?,
        startDate: DateTime.parse(json['startDate'] as String),
        endDate: json['endDate'] != null ? DateTime.parse(json['endDate'] as String) : null,
        isActive: json['isActive'] as bool? ?? true,
        sideEffects: (json['sideEffects'] as List<dynamic>?)?.map((e) => e as String).toList() ?? [],
        notes: json['notes'] as String?,
        createdAt: DateTime.parse(json['createdAt'] as String),
        updatedAt: DateTime.parse(json['updatedAt'] as String),
      );

  Medication copyWith({
    String? id,
    String? userId,
    String? name,
    String? dosage,
    String? frequency,
    List<String>? times,
    String? purpose,
    DateTime? startDate,
    DateTime? endDate,
    bool? isActive,
    List<String>? sideEffects,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Medication(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      dosage: dosage ?? this.dosage,
      frequency: frequency ?? this.frequency,
      times: times ?? this.times,
      purpose: purpose ?? this.purpose,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      isActive: isActive ?? this.isActive,
      sideEffects: sideEffects ?? this.sideEffects,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
