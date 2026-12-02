/// Preferensi status FTUE (First Time User Experience / Coach Marks).
class FtuePreferences {
  final bool enabled;
  final bool homeTourCompleted;
  final bool scanTourCompleted;
  final bool historyTourCompleted;

  const FtuePreferences({
    this.enabled = true,
    this.homeTourCompleted = false,
    this.scanTourCompleted = false,
    this.historyTourCompleted = false,
  });

  FtuePreferences copyWith({
    bool? enabled,
    bool? homeTourCompleted,
    bool? scanTourCompleted,
    bool? historyTourCompleted,
  }) {
    return FtuePreferences(
      enabled: enabled ?? this.enabled,
      homeTourCompleted: homeTourCompleted ?? this.homeTourCompleted,
      scanTourCompleted: scanTourCompleted ?? this.scanTourCompleted,
      historyTourCompleted: historyTourCompleted ?? this.historyTourCompleted,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'enabled': enabled,
      'homeTourCompleted': homeTourCompleted,
      'scanTourCompleted': scanTourCompleted,
      'historyTourCompleted': historyTourCompleted,
    };
  }

  factory FtuePreferences.fromJson(Map<String, dynamic> json) {
    return FtuePreferences(
      enabled: json['enabled'] is bool ? json['enabled'] as bool : true,
      homeTourCompleted: json['homeTourCompleted'] is bool
          ? json['homeTourCompleted'] as bool
          : false,
      scanTourCompleted: json['scanTourCompleted'] is bool
          ? json['scanTourCompleted'] as bool
          : false,
      historyTourCompleted: json['historyTourCompleted'] is bool
          ? json['historyTourCompleted'] as bool
          : false,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is FtuePreferences &&
        other.enabled == enabled &&
        other.homeTourCompleted == homeTourCompleted &&
        other.scanTourCompleted == scanTourCompleted &&
        other.historyTourCompleted == historyTourCompleted;
  }

  @override
  int get hashCode => Object.hash(
        enabled,
        homeTourCompleted,
        scanTourCompleted,
        historyTourCompleted,
      );
}
