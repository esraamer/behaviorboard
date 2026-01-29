import 'package:flutter/material.dart';

class PublicStudentModel {
  final String displayName;
  final int positiveCount;
  final String statusLabel;

  PublicStudentModel({
    required this.displayName,
    required this.positiveCount,
    required this.statusLabel,
  });

  factory PublicStudentModel.fromMap(Map<String, dynamic> map) {
    return PublicStudentModel(
      displayName: map['displayName'] ?? '',
      positiveCount: map['positiveCount'] ?? 0,
      statusLabel: map['statusLabel'] ?? 'On track',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'displayName': displayName,
      'positiveCount': positiveCount,
      'statusLabel': statusLabel,
    };
  }

  static String getStatusLabel(int negativeCount) {
    if (negativeCount <= 2) return 'On track';
    if (negativeCount <= 4) return 'Reminder';
    if (negativeCount <= 9) return 'Conference';
    return 'Action needed';
  }

  Color getStatusColor() {
    switch (statusLabel) {
      case 'On track':
        return const Color(0xFF4CAF50);
      case 'Reminder':
        return const Color(0xFFFFC107);
      case 'Conference':
        return const Color(0xFFFF9800);
      case 'Action needed':
        return const Color(0xFFF44336);
      default:
        return const Color(0xFF9E9E9E);
    }
  }
}