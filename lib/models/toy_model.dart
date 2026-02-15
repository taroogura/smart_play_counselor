import 'package:cloud_firestore/cloud_firestore.dart';
import 'growth_metrics.dart';

class Toy {
  final String id;
  final String name;
  final String category;
  final String? imageUri;
  final Map<String, double> growthBoost; // Key: Metric Name, Value: Boost Amount
  final List<String> associatedInterests;

  Toy({
    required this.id,
    required this.name,
    required this.category,
    this.imageUri,
    required this.growthBoost,
    required this.associatedInterests,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'imageUri': imageUri,
      'growthBoost': growthBoost,
      'associatedInterests': associatedInterests,
    };
  }

  factory Toy.fromMap(Map<String, dynamic> map, String id) {
    return Toy(
      id: id,
      name: map['name'] ?? '',
      category: map['category'] ?? '',
      imageUri: map['imageUri'],
      growthBoost: Map<String, double>.from(map['growthBoost']?.map((k, v) => MapEntry(k, (v as num).toDouble())) ?? {}),
      associatedInterests: List<String>.from(map['associatedInterests'] ?? []),
    );
  }
}
