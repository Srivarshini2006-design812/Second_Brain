import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

enum TaskPriority { critical, high, medium, low }

enum TaskCategory { study, coding, career, health, finance, personal, projects, other }

enum RecurringType { none, daily, weekly, monthly }

extension TaskPriorityExt on TaskPriority {
  String get label {
    switch (this) {
      case TaskPriority.critical: return 'Critical';
      case TaskPriority.high: return 'High';
      case TaskPriority.medium: return 'Medium';
      case TaskPriority.low: return 'Low';
    }
  }

  Color get color {
    switch (this) {
      case TaskPriority.critical: return AppColors.critical;
      case TaskPriority.high: return AppColors.high;
      case TaskPriority.medium: return AppColors.medium;
      case TaskPriority.low: return AppColors.low;
    }
  }

  IconData get icon {
    switch (this) {
      case TaskPriority.critical: return Icons.local_fire_department_rounded;
      case TaskPriority.high: return Icons.keyboard_double_arrow_up_rounded;
      case TaskPriority.medium: return Icons.remove_rounded;
      case TaskPriority.low: return Icons.keyboard_double_arrow_down_rounded;
    }
  }

  int get sortOrder => index;
}

extension TaskCategoryExt on TaskCategory {
  String get label {
    switch (this) {
      case TaskCategory.study: return 'Study';
      case TaskCategory.coding: return 'Coding';
      case TaskCategory.career: return 'Career';
      case TaskCategory.health: return 'Health';
      case TaskCategory.finance: return 'Finance';
      case TaskCategory.personal: return 'Personal';
      case TaskCategory.projects: return 'Projects';
      case TaskCategory.other: return 'Other';
    }
  }

  Color get color {
    switch (this) {
      case TaskCategory.study: return AppColors.study;
      case TaskCategory.coding: return AppColors.coding;
      case TaskCategory.career: return AppColors.career;
      case TaskCategory.health: return AppColors.health;
      case TaskCategory.finance: return AppColors.finance;
      case TaskCategory.personal: return AppColors.personal;
      case TaskCategory.projects: return AppColors.projects;
      case TaskCategory.other: return AppColors.textSecondary;
    }
  }

  IconData get icon {
    switch (this) {
      case TaskCategory.study: return Icons.menu_book_rounded;
      case TaskCategory.coding: return Icons.code_rounded;
      case TaskCategory.career: return Icons.work_rounded;
      case TaskCategory.health: return Icons.favorite_rounded;
      case TaskCategory.finance: return Icons.account_balance_wallet_rounded;
      case TaskCategory.personal: return Icons.person_rounded;
      case TaskCategory.projects: return Icons.rocket_launch_rounded;
      case TaskCategory.other: return Icons.label_rounded;
    }
  }
}
