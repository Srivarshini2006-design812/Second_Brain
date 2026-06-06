import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class HabitModel {
  final String id;
  String title;
  String iconName;
  int colorValue;
  int streak;
  bool doneToday;
  DateTime? lastDoneDate;

  HabitModel({
    required this.id,
    required this.title,
    this.iconName = 'star',
    this.colorValue = 0xFF6366F1,
    this.streak = 0,
    this.doneToday = false,
    this.lastDoneDate,
  });

  Color get color => Color(colorValue);

  IconData get icon {
    switch (iconName) {
      case 'fitness': return Icons.fitness_center_rounded;
      case 'book': return Icons.menu_book_rounded;
      case 'code': return Icons.code_rounded;
      case 'water': return Icons.water_drop_rounded;
      case 'meditation': return Icons.self_improvement_rounded;
      case 'heart': return Icons.favorite_rounded;
      case 'run': return Icons.directions_run_rounded;
      case 'sleep': return Icons.bedtime_rounded;
      case 'food': return Icons.restaurant_rounded;
      case 'money': return Icons.account_balance_wallet_rounded;
      default: return Icons.star_rounded;
    }
  }

  // Reset doneToday if last done was not today
  void checkAndResetDaily() {
    final now = DateTime.now();
    if (lastDoneDate != null) {
      final last = lastDoneDate!;
      final isToday = last.year == now.year && last.month == now.month && last.day == now.day;
      if (!isToday) doneToday = false;
    }
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'iconName': iconName,
        'colorValue': colorValue,
        'streak': streak,
        'doneToday': doneToday,
        'lastDoneDate': lastDoneDate?.millisecondsSinceEpoch,
      };

  factory HabitModel.fromMap(Map<String, dynamic> map) {
    final h = HabitModel(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      iconName: map['iconName'] ?? 'star',
      colorValue: map['colorValue'] ?? 0xFF6366F1,
      streak: map['streak'] ?? 0,
      doneToday: map['doneToday'] ?? false,
      lastDoneDate: map['lastDoneDate'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['lastDoneDate'])
          : null,
    );
    h.checkAndResetDaily();
    return h;
  }

  static List<HabitModel> defaults() => [];
}
