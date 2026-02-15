import 'package:cloud_firestore/cloud_firestore.dart';
import 'growth_metrics.dart';

class Child {
  final String id;
  final String name;
  final DateTime birthDate;
  final String gender;
  final GrowthMetrics growthMetrics;
  final InterestMetrics interestMetrics;

  Child({
    required this.id,
    required this.name,
    required this.birthDate,
    required this.gender,
    required this.growthMetrics,
    required this.interestMetrics,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'birthDate': Timestamp.fromDate(birthDate),
      'gender': gender,
      'growthMetrics': growthMetrics.toMap(),
      'interestMetrics': interestMetrics.toMap(),
    };
  }

  factory Child.fromMap(Map<String, dynamic> map, String id) {
    return Child(
      id: id,
      name: map['name'] ?? '',
      birthDate: (map['birthDate'] as Timestamp).toDate(),
      gender: map['gender'] ?? '',
      growthMetrics: GrowthMetrics.fromMap(map['growthMetrics'] ?? {}),
      interestMetrics: InterestMetrics.fromMap(map['interestMetrics'] ?? {}),
    );
  }
}
