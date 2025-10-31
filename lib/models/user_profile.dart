import 'package:equatable/equatable.dart';

class UserProfile extends Equatable {
  final String id;
  final String email;
  final String name;
  final int age;
  final String sex; // 'male', 'female', 'other'
  final double? weight; // in kg
  final List<String> knownConditions;
  final List<String> medications;
  final DateTime createdAt;
  final DateTime updatedAt;

  const UserProfile({
    required this.id,
    required this.email,
    required this.name,
    required this.age,
    required this.sex,
    this.weight,
    this.knownConditions = const [],
    this.medications = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  UserProfile copyWith({
    String? id,
    String? email,
    String? name,
    int? age,
    String? sex,
    double? weight,
    List<String>? knownConditions,
    List<String>? medications,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserProfile(
      id: id ?? this.id,
      email: email ?? this.email,
      name: name ?? this.name,
      age: age ?? this.age,
      sex: sex ?? this.sex,
      weight: weight ?? this.weight,
      knownConditions: knownConditions ?? this.knownConditions,
      medications: medications ?? this.medications,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'name': name,
      'age': age,
      'sex': sex,
      'weight': weight,
      'knownConditions': knownConditions,
      'medications': medications,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'],
      email: json['email'],
      name: json['name'],
      age: json['age'],
      sex: json['sex'],
      weight: json['weight']?.toDouble(),
      knownConditions: List<String>.from(json['knownConditions'] ?? []),
      medications: List<String>.from(json['medications'] ?? []),
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: DateTime.parse(json['updatedAt']),
    );
  }

  @override
  List<Object?> get props => [
        id,
        email,
        name,
        age,
        sex,
        weight,
        knownConditions,
        medications,
        createdAt,
        updatedAt,
      ];
}
