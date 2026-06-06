import 'enums.dart';

class TaskModel {
  String id;
  String title;
  String description;
  String notes;
  TaskCategory category;
  TaskPriority priority;
  DateTime? deadline;
  DateTime? reminderTime;
  RecurringType recurring;
  int estimatedMinutes;
  bool isDone;
  bool isArchived;
  bool isActive;
  DateTime createdAt;
  DateTime? completedAt;

  TaskModel({
    required this.id,
    required this.title,
    this.description = '',
    this.notes = '',
    this.category = TaskCategory.personal,
    this.priority = TaskPriority.medium,
    this.deadline,
    this.reminderTime,
    this.recurring = RecurringType.none,
    this.estimatedMinutes = 0,
    this.isDone = false,
    this.isArchived = false,
    this.isActive = false,
    DateTime? createdAt,
    this.completedAt,
  }) : createdAt = createdAt ?? DateTime.now();

  bool get isOverdue =>
      !isDone && deadline != null && deadline!.isBefore(DateTime.now());

  bool get isDueToday {
    if (deadline == null) return false;
    final now = DateTime.now();
    return deadline!.year == now.year &&
        deadline!.month == now.month &&
        deadline!.day == now.day;
  }

  int get smartScore {
    int score = 0;
    score += (3 - priority.sortOrder) * 30;
    if (isOverdue) score += 50;
    if (isDueToday) score += 25;
    if (isActive) score += 20;
    if (deadline != null) {
      final hoursLeft = deadline!.difference(DateTime.now()).inHours;
      if (hoursLeft < 24 && hoursLeft >= 0) score += 15;
    }
    return score;
  }

  TaskModel copyWith({
    String? title,
    String? description,
    String? notes,
    TaskCategory? category,
    TaskPriority? priority,
    DateTime? deadline,
    DateTime? reminderTime,
    RecurringType? recurring,
    int? estimatedMinutes,
    bool? isDone,
    bool? isArchived,
    bool? isActive,
    DateTime? completedAt,
  }) {
    return TaskModel(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      notes: notes ?? this.notes,
      category: category ?? this.category,
      priority: priority ?? this.priority,
      deadline: deadline ?? this.deadline,
      reminderTime: reminderTime ?? this.reminderTime,
      recurring: recurring ?? this.recurring,
      estimatedMinutes: estimatedMinutes ?? this.estimatedMinutes,
      isDone: isDone ?? this.isDone,
      isArchived: isArchived ?? this.isArchived,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
      completedAt: completedAt ?? this.completedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'description': description,
        'notes': notes,
        'category': category.index,
        'priority': priority.index,
        'deadline': deadline?.millisecondsSinceEpoch,
        'reminderTime': reminderTime?.millisecondsSinceEpoch,
        'recurring': recurring.index,
        'estimatedMinutes': estimatedMinutes,
        'isDone': isDone,
        'isArchived': isArchived,
        'isActive': isActive,
        'createdAt': createdAt.millisecondsSinceEpoch,
        'completedAt': completedAt?.millisecondsSinceEpoch,
      };

  factory TaskModel.fromMap(Map<String, dynamic> map, [String? docId]) {
    return TaskModel(
      id: docId ?? map['id'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      notes: map['notes'] ?? '',
      category: TaskCategory.values[map['category'] ?? 6],
      priority: TaskPriority.values[map['priority'] ?? 2],
      deadline: map['deadline'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['deadline'])
          : null,
      reminderTime: map['reminderTime'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['reminderTime'])
          : null,
      recurring: RecurringType.values[map['recurring'] ?? 0],
      estimatedMinutes: map['estimatedMinutes'] ?? 0,
      isDone: map['isDone'] ?? false,
      isArchived: map['isArchived'] ?? false,
      isActive: map['isActive'] ?? false,
      createdAt: map['createdAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['createdAt'])
          : DateTime.now(),
      completedAt: map['completedAt'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['completedAt'])
          : null,
    );
  }
}
