
class GrowthMetrics {
  final double creativity;
  final double logic;
  final double physical;
  final double language;
  final double social;
  final double focus;

  GrowthMetrics({
    this.creativity = 0,
    this.logic = 0,
    this.physical = 0,
    this.language = 0,
    this.social = 0,
    this.focus = 0,
  });

  Map<String, double> toMap() {
    return {
      'creativity': creativity,
      'logic': logic,
      'physical': physical,
      'language': language,
      'social': social,
      'focus': focus,
    };
  }

  factory GrowthMetrics.fromMap(Map<String, dynamic> map) {
    return GrowthMetrics(
      creativity: (map['creativity'] ?? 0).toDouble(),
      logic: (map['logic'] ?? 0).toDouble(),
      physical: (map['physical'] ?? 0).toDouble(),
      language: (map['language'] ?? 0).toDouble(),
      social: (map['social'] ?? 0).toDouble(),
      focus: (map['focus'] ?? 0).toDouble(),
    );
  }
}

class InterestMetrics {
  final double construction;
  final double pretendPlay;
  final double artsCrafts;
  final double puzzle;
  final double music;
  final double nature;

  InterestMetrics({
    this.construction = 0,
    this.pretendPlay = 0,
    this.artsCrafts = 0,
    this.puzzle = 0,
    this.music = 0,
    this.nature = 0,
  });

  Map<String, double> toMap() {
    return {
      'construction': construction,
      'pretendPlay': pretendPlay,
      'artsCrafts': artsCrafts,
      'puzzle': puzzle,
      'music': music,
      'nature': nature,
    };
  }

  factory InterestMetrics.fromMap(Map<String, dynamic> map) {
    return InterestMetrics(
      construction: (map['construction'] ?? 0).toDouble(),
      pretendPlay: (map['pretendPlay'] ?? 0).toDouble(),
      artsCrafts: (map['artsCrafts'] ?? 0).toDouble(),
      puzzle: (map['puzzle'] ?? 0).toDouble(),
      music: (map['music'] ?? 0).toDouble(),
      nature: (map['nature'] ?? 0).toDouble(),
    );
  }
}
