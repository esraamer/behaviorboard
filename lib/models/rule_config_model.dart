import 'package:cloud_firestore/cloud_firestore.dart';
import 'threshold_model.dart';

class RuleConfigModel {
  final List<ThresholdModel> positiveThresholds;
  final List<ThresholdModel> negativeThresholds;

  RuleConfigModel({
    required this.positiveThresholds,
    required this.negativeThresholds,
  });

  factory RuleConfigModel.defaultConfig() {
    return RuleConfigModel(
      positiveThresholds: [
        ThresholdModel(count: 5, action: 'Verbal praise'),
        ThresholdModel(count: 10, action: 'Sticker reward'),
        ThresholdModel(count: 15, action: 'Class helper privilege'),
        ThresholdModel(count: 20, action: 'Certificate of excellence'),
      ],
      negativeThresholds: [
        ThresholdModel(count: 3, action: 'Verbal warning'),
        ThresholdModel(count: 5, action: '5 minute break'),
        ThresholdModel(count: 7, action: 'Time out'),
        ThresholdModel(count: 10, action: 'Parent contact'),
      ],
    );
  }

  factory RuleConfigModel.fromFirestore(DocumentSnapshot doc) {
    if (!doc.exists) {
      return RuleConfigModel.defaultConfig();
    }

    final data = doc.data() as Map<String, dynamic>;

    final positiveList = (data['positiveThresholds'] as List?)
            ?.map((item) => ThresholdModel.fromMap(item as Map<String, dynamic>))
            .toList() ??
        [];

    final negativeList = (data['negativeThresholds'] as List?)
            ?.map((item) => ThresholdModel.fromMap(item as Map<String, dynamic>))
            .toList() ??
        [];

    return RuleConfigModel(
      positiveThresholds: positiveList.isEmpty
          ? RuleConfigModel.defaultConfig().positiveThresholds
          : positiveList,
      negativeThresholds: negativeList.isEmpty
          ? RuleConfigModel.defaultConfig().negativeThresholds
          : negativeList,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'positiveThresholds':
          positiveThresholds.map((t) => t.toMap()).toList(),
      'negativeThresholds':
          negativeThresholds.map((t) => t.toMap()).toList(),
    };
  }

  String? getRewardForCount(int positiveCount) {
    ThresholdModel? lastAchieved;
    for (final threshold in positiveThresholds) {
      if (positiveCount >= threshold.count) {
        lastAchieved = threshold;
      }
    }
    return lastAchieved?.action;
  }

  String? getConsequenceForCount(int negativeCount) {
    ThresholdModel? lastAchieved;
    for (final threshold in negativeThresholds) {
      if (negativeCount >= threshold.count) {
        lastAchieved = threshold;
      }
    }
    return lastAchieved?.action;
  }

  ThresholdModel? getNextPositiveThreshold(int positiveCount) {
    for (final threshold in positiveThresholds) {
      if (positiveCount < threshold.count) {
        return threshold;
      }
    }
    return null;
  }

  ThresholdModel? getNextNegativeThreshold(int negativeCount) {
    for (final threshold in negativeThresholds) {
      if (negativeCount < threshold.count) {
        return threshold;
      }
    }
    return null;
  }
}