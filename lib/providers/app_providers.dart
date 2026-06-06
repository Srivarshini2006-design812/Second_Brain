import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/task_model.dart';
import '../models/habit_model.dart';
import '../models/enums.dart';
import '../services/storage_service.dart';
import '../services/notification_service.dart';
import '../services/firebase_service.dart';

// ── Theme Provider ─────────────────────────────────────────────────────────
class ThemeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    final saved = StorageService.loadThemeMode();
    switch (saved) {
      case 'light': return ThemeMode.light;
      case 'dark': return ThemeMode.dark;
      default: return ThemeMode.light;
    }
  }

  void setMode(ThemeMode mode) {
    state = mode;
    final key = mode == ThemeMode.light ? 'light' : mode == ThemeMode.dark ? 'dark' : 'system';
    StorageService.saveThemeMode(key);
  }

  void toggle() {
    final next = state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    setMode(next);
  }
}

final themeProvider = NotifierProvider<ThemeNotifier, ThemeMode>(ThemeNotifier.new);

// ── Task Provider — Firestore real-time stream ─────────────────────────────
// StreamProvider listens to Firestore in real time.
// All writes go directly to Firestore; the stream updates the UI automatically.
final taskStreamProvider = StreamProvider<List<TaskModel>>((ref) {
  return FirebaseService.tasksStream;
});

// Writable notifier that mirrors Firestore — used for mutations only
class TaskNotifier extends Notifier<List<TaskModel>> {
  @override
  List<TaskModel> build() => [];

  void setAll(List<TaskModel> tasks) {
    state = tasks;
  }

  Future<void> add(TaskModel task) async {
    NotificationService.scheduleTaskReminder(task);
    NotificationService.scheduleEscalating(task);
    await FirebaseService.saveTask(task);
    // Stream will update state automatically
  }

  Future<void> update(TaskModel updated) async {
    NotificationService.cancel(updated.id.hashCode);
    NotificationService.scheduleTaskReminder(updated);
    NotificationService.scheduleEscalating(updated);
    await FirebaseService.saveTask(updated);
  }

  Future<void> delete(String id) async {
    NotificationService.cancel(id.hashCode);
    await FirebaseService.deleteTask(id);
  }

  Future<void> toggle(String id) async {
    final task = state.firstWhere((t) => t.id == id);
    final updated = task.copyWith(
      isDone: !task.isDone,
      completedAt: !task.isDone ? DateTime.now() : null,
    );
    if (updated.isDone) NotificationService.cancel(id.hashCode);
    await FirebaseService.saveTask(updated);
  }

  Future<void> toggleActive(String id) async {
    final task = state.firstWhere((t) => t.id == id);
    await FirebaseService.saveTask(task.copyWith(isActive: !task.isActive));
  }

  Future<void> archive(String id) async {
    final task = state.firstWhere((t) => t.id == id);
    await FirebaseService.saveTask(task.copyWith(isArchived: true));
  }

  void checkOverdue() {
    for (final t in state) {
      if (t.isOverdue && !t.isDone) NotificationService.showOverdueAlert(t);
    }
  }
}

final taskProvider = NotifierProvider<TaskNotifier, List<TaskModel>>(TaskNotifier.new);

// ── Derived task lists — driven by real-time stream ───────────────────────
final activeTasksProvider = Provider<List<TaskModel>>((ref) {
  final tasks = ref.watch(taskStreamProvider).value ?? [];
  return tasks.where((t) => t.isActive && !t.isDone && !t.isArchived).toList()
    ..sort((a, b) => b.smartScore.compareTo(a.smartScore));
});

final overdueTasksProvider = Provider<List<TaskModel>>((ref) {
  final tasks = ref.watch(taskStreamProvider).value ?? [];
  return tasks.where((t) => t.isOverdue && !t.isDone && !t.isArchived).toList()
    ..sort((a, b) => b.smartScore.compareTo(a.smartScore));
});

final todayTasksProvider = Provider<List<TaskModel>>((ref) {
  final tasks = ref.watch(taskStreamProvider).value ?? [];
  return tasks.where((t) => t.isDueToday && !t.isOverdue && !t.isDone && !t.isArchived).toList()
    ..sort((a, b) => b.smartScore.compareTo(a.smartScore));
});

final upcomingTasksProvider = Provider<List<TaskModel>>((ref) {
  final tasks = ref.watch(taskStreamProvider).value ?? [];
  return tasks.where((t) => !t.isOverdue && !t.isDueToday && !t.isDone && !t.isArchived).toList()
    ..sort((a, b) => b.smartScore.compareTo(a.smartScore));
});

final completedTasksProvider = Provider<List<TaskModel>>((ref) {
  final tasks = ref.watch(taskStreamProvider).value ?? [];
  return tasks.where((t) => t.isDone).toList();
});

// ── Smart Guidance Provider ────────────────────────────────────────────────
final guidanceSuggestionsProvider = Provider<List<String>>((ref) {
  final tasks = ref.watch(taskStreamProvider).value ?? [];
  final suggestions = <String>[];
  final now = DateTime.now();

  final overdue = tasks.where((t) => t.isOverdue && !t.isDone).toList();
  if (overdue.isNotEmpty) {
    suggestions.add('🚨 You have ${overdue.length} overdue task${overdue.length > 1 ? 's' : ''}. Address them first!');
  }

  final criticalToday = tasks.where((t) =>
      t.priority == TaskPriority.critical && !t.isDone && !t.isArchived).toList();
  if (criticalToday.isNotEmpty) {
    suggestions.add('🔥 Critical task waiting: "${criticalToday.first.title}"');
  }

  final forgottenActive = tasks.where((t) =>
      t.isActive && !t.isDone &&
      t.createdAt.isBefore(now.subtract(const Duration(hours: 2)))).toList();
  if (forgottenActive.isNotEmpty) {
    suggestions.add('🧠 Still working on "${forgottenActive.first.title}"? You started it a while ago.');
  }

  final dueIn2h = tasks.where((t) =>
      !t.isDone && t.deadline != null &&
      t.deadline!.isAfter(now) &&
      t.deadline!.isBefore(now.add(const Duration(hours: 2)))).toList();
  if (dueIn2h.isNotEmpty) {
    suggestions.add('⏰ "${dueIn2h.first.title}" is due in less than 2 hours!');
  }

  if (suggestions.isEmpty) {
    final pending = tasks.where((t) => !t.isDone && !t.isArchived).length;
    suggestions.add(pending > 0
        ? '✅ You have $pending pending tasks. Keep going!'
        : '🎉 All caught up! Great work today.');
  }

  return suggestions;
});

// ── Habit Provider — Firestore real-time stream ────────────────────────────
final habitStreamProvider = StreamProvider<List<HabitModel>>((ref) {
  return FirebaseService.habitsStream;
});

class HabitNotifier extends Notifier<List<HabitModel>> {
  static const _demoIds = {'h1', 'h2', 'h3', 'h4', 'h5'};

  @override
  List<HabitModel> build() => [];

  Future<void> toggle(String id) async {
    final h = state.firstWhere((h) => h.id == id);
    final wasDone = h.doneToday;
    h.doneToday = !wasDone;
    h.streak = wasDone ? (h.streak - 1).clamp(0, 9999) : h.streak + 1;
    h.lastDoneDate = h.doneToday ? DateTime.now() : h.lastDoneDate;
    await FirebaseService.saveHabit(h);
  }

  Future<void> add(HabitModel habit) async {
    await FirebaseService.saveHabit(habit);
  }

  Future<void> delete(String id) async {
    if (_demoIds.contains(id)) return; // ignore demo ids
    await FirebaseService.deleteHabit(id);
  }

  Future<void> update(HabitModel updated) async {
    await FirebaseService.saveHabit(updated);
  }
}

final habitProvider = NotifierProvider<HabitNotifier, List<HabitModel>>(HabitNotifier.new);

// ── Settings Provider ──────────────────────────────────────────────────────
class SettingsNotifier extends Notifier<Map<String, dynamic>> {
  @override
  Map<String, dynamic> build() => {
        'reminderIntensity': StorageService.loadReminderIntensity(),
        'notificationsEnabled': StorageService.loadNotificationsEnabled(),
        'profile': StorageService.loadProfile(),
        'pin': StorageService.loadPin(),
        'profilePhoto': StorageService.loadProfilePhoto(),
      };

  void setReminderIntensity(String v) {
    state = {...state, 'reminderIntensity': v};
    StorageService.saveReminderIntensity(v);
  }

  void setNotificationsEnabled(bool v) {
    state = {...state, 'notificationsEnabled': v};
    StorageService.saveNotificationsEnabled(v);
  }

  void setProfile(Map<String, String> profile) {
    state = {...state, 'profile': profile};
    StorageService.saveProfile(profile);
  }

  void setProfilePhoto(String base64) {
    state = {...state, 'profilePhoto': base64};
    StorageService.saveProfilePhoto(base64);
  }

  void clearProfilePhoto() {
    state = {...state, 'profilePhoto': null};
    StorageService.clearProfilePhoto();
  }

  void setPin(String pin) {
    state = {...state, 'pin': pin};
    StorageService.savePin(pin);
  }

  void clearPin() {
    state = {...state, 'pin': null};
    StorageService.clearPin();
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, Map<String, dynamic>>(SettingsNotifier.new);
