class ThresholdModel {
  final int count;
  final String action;

  ThresholdModel({
    required this.count,
    required this.action,
  });

  factory ThresholdModel.fromMap(Map<String, dynamic> map) {
    return ThresholdModel(
      count: map['count'] ?? 0,
      action: map['action'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'count': count,
      'action': action,
    };
  }
}