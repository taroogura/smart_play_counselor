import 'package:cloud_firestore/cloud_firestore.dart';

class PlaySession {
  final String id;
  final String title;
  final double funRating;
  final double durationPercent;
  final DateTime timestamp;
  final Map<String, double> growthDeltas;

  PlaySession({
    required this.id,
    required this.title,
    required this.funRating,
    required this.durationPercent,
    required this.timestamp,
    required this.growthDeltas,
  });

  factory PlaySession.fromMap(Map<String, dynamic> map, String id) {
    return PlaySession(
      id: id,
      title: map['title'] ?? '',
      funRating: (map['funRating'] as num?)?.toDouble() ?? 0.0,
      durationPercent: (map['durationPercent'] as num?)?.toDouble() ?? 0.0,
      timestamp: (map['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      growthDeltas: Map<String, double>.from(map['growthDeltas']?.map((k, v) => MapEntry(k, (v as num).toDouble())) ?? {}),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'funRating': funRating,
      'durationPercent': durationPercent,
      'timestamp': FieldValue.serverTimestamp(),
      'growthDeltas': growthDeltas,
    };
  }
}
