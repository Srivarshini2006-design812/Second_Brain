import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/task_model.dart';
import '../models/habit_model.dart';

class StorageService {
  static const _tasksKey = 'tasks_v1';
  static const _habitsKey = 'habits_v1';
  static const _themeKey = 'theme_mode';
  static const _pinKey = 'app_pin';
  static const _profileKey = 'profile_v1';
  static const _reminderIntensityKey = 'reminder_intensity';
  static const _notificationsKey = 'notifications_enabled';
  static const _profilePhotoKey = 'profile_photo_b64';

  static late SharedPreferences _prefs;

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // ── Tasks ──────────────────────────────────────────────
  static Future<void> saveTasks(List<TaskModel> tasks) async {
    final data = tasks.map((t) => jsonEncode(t.toMap())).toList();
    await _prefs.setStringList(_tasksKey, data);
  }

  static List<TaskModel> loadTasks() {
    final data = _prefs.getStringList(_tasksKey) ?? [];
    return data.map((s) => TaskModel.fromMap(jsonDecode(s))).toList();
  }

  // ── Habits ─────────────────────────────────────────────
  static Future<void> saveHabits(List<HabitModel> habits) async {
    final data = habits.map((h) => jsonEncode(h.toMap())).toList();
    await _prefs.setStringList(_habitsKey, data);
  }

  static List<HabitModel> loadHabits() {
    final data = _prefs.getStringList(_habitsKey) ?? [];
    return data.map((s) => HabitModel.fromMap(jsonDecode(s))).toList();
  }

  // ── Theme ──────────────────────────────────────────────
  static Future<void> saveThemeMode(String mode) async {
    await _prefs.setString(_themeKey, mode);
  }

  static String loadThemeMode() {
    return _prefs.getString(_themeKey) ?? 'system';
  }

  // ── PIN ────────────────────────────────────────────────
  static Future<void> savePin(String pin) async {
    await _prefs.setString(_pinKey, pin);
  }

  static String? loadPin() => _prefs.getString(_pinKey);

  static Future<void> clearPin() async {
    await _prefs.remove(_pinKey);
  }

  // ── Profile ────────────────────────────────────────────
  static Future<void> saveProfile(Map<String, String> profile) async {
    await _prefs.setString(_profileKey, jsonEncode(profile));
  }

  static Map<String, String> loadProfile() {
    final s = _prefs.getString(_profileKey);
    if (s == null) return {'name': 'Your Name', 'email': 'user@example.com'};
    return Map<String, String>.from(jsonDecode(s));
  }

  // ── Settings ───────────────────────────────────────────
  static Future<void> saveReminderIntensity(String v) async {
    await _prefs.setString(_reminderIntensityKey, v);
  }

  static String loadReminderIntensity() {
    return _prefs.getString(_reminderIntensityKey) ?? 'Medium';
  }

  static Future<void> saveNotificationsEnabled(bool v) async {
    await _prefs.setBool(_notificationsKey, v);
  }

  static bool loadNotificationsEnabled() {
    return _prefs.getBool(_notificationsKey) ?? true;
  }

  // ── Profile Photo ──────────────────────────────────────
  static Future<void> saveProfilePhoto(String base64) async {
    await _prefs.setString(_profilePhotoKey, base64);
  }

  static String? loadProfilePhoto() => _prefs.getString(_profilePhotoKey);

  static Future<void> clearProfilePhoto() async {
    await _prefs.remove(_profilePhotoKey);
  }
}
