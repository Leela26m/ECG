import 'package:equatable/equatable.dart';

class EmergencyContact extends Equatable {
  final String id;
  final String name;
  final String phoneNumber;
  final String relationship;
  final bool isPrimary;
  final bool notifyOnCritical;
  final DateTime createdAt;

  const EmergencyContact({
    required this.id,
    required this.name,
    required this.phoneNumber,
    required this.relationship,
    this.isPrimary = false,
    this.notifyOnCritical = true,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [
        id,
        name,
        phoneNumber,
        relationship,
        isPrimary,
        notifyOnCritical,
        createdAt,
      ];

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phoneNumber': phoneNumber,
        'relationship': relationship,
        'isPrimary': isPrimary,
        'notifyOnCritical': notifyOnCritical,
        'createdAt': createdAt.toIso8601String(),
      };

  factory EmergencyContact.fromJson(Map<String, dynamic> json) =>
      EmergencyContact(
        id: json['id'] as String,
        name: json['name'] as String,
        phoneNumber: json['phoneNumber'] as String,
        relationship: json['relationship'] as String,
        isPrimary: json['isPrimary'] as bool? ?? false,
        notifyOnCritical: json['notifyOnCritical'] as bool? ?? true,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );

  EmergencyContact copyWith({
    String? id,
    String? name,
    String? phoneNumber,
    String? relationship,
    bool? isPrimary,
    bool? notifyOnCritical,
    DateTime? createdAt,
  }) {
    return EmergencyContact(
      id: id ?? this.id,
      name: name ?? this.name,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      relationship: relationship ?? this.relationship,
      isPrimary: isPrimary ?? this.isPrimary,
      notifyOnCritical: notifyOnCritical ?? this.notifyOnCritical,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
