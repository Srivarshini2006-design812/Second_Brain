import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../theme/app_colors.dart';
import '../../providers/app_providers.dart';
import '../../services/firebase_service.dart';
import '../lock/app_lock_screen.dart';
import '../auth/login_screen.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  Future<void> _pickPhoto() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, maxWidth: 512, maxHeight: 512, imageQuality: 80);
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    final b64 = base64Encode(bytes);
    ref.read(settingsProvider.notifier).setProfilePhoto(b64);
  }

  void _editProfile() {
    final settings = ref.read(settingsProvider);
    final profile = Map<String, String>.from(settings['profile'] as Map);
    final nameCtrl = TextEditingController(text: profile['name']);
    final emailCtrl = TextEditingController(text: profile['email']);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Edit Profile', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            TextField(controller: nameCtrl, decoration: const InputDecoration(hintText: 'Your name', labelText: 'Name')),
            const SizedBox(height: 12),
            TextField(controller: emailCtrl, decoration: const InputDecoration(hintText: 'Email', labelText: 'Email'), keyboardType: TextInputType.emailAddress),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () {
                  ref.read(settingsProvider.notifier).setProfile({
                    'name': nameCtrl.text.trim(),
                    'email': emailCtrl.text.trim(),
                  });
                  // Sync to Firebase Auth + Firestore
                  FirebaseService.updateProfile({
                    'name': nameCtrl.text.trim(),
                    'email': emailCtrl.text.trim(),
                  });
                  Navigator.pop(ctx);
                },
                child: const Text('Save'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _changePassword() {
    final oldCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Change Password', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            TextField(controller: oldCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Current password')),
            const SizedBox(height: 12),
            TextField(controller: newCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'New password')),
            const SizedBox(height: 12),
            TextField(controller: confirmCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Confirm new password')),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () async {
                  if (newCtrl.text != confirmCtrl.text) {
                    ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Passwords do not match')));
                    return;
                  }
                  if (newCtrl.text.length < 6) {
                    ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Password too short (min 6 chars)')));
                    return;
                  }
                  Navigator.pop(ctx);
                  final result = await FirebaseService.changePassword(
                    currentPassword: oldCtrl.text,
                    newPassword: newCtrl.text,
                  );
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(result.success ? (result.message ?? 'Password updated!') : (result.error ?? 'Failed'))),
                  );
                },
                child: const Text('Update Password'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _setupPin(bool currentlyEnabled) async {
    if (currentlyEnabled) {
      ref.read(settingsProvider.notifier).clearPin();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('App lock disabled')));
      return;
    }
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const AppLockScreen(correctPin: '', isSetup: true)),
    );
    if (result != null && result.isNotEmpty) {
      ref.read(settingsProvider.notifier).setPin(result);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('App lock enabled ✓')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final themeMode = ref.watch(themeProvider);
    final settings = ref.watch(settingsProvider);
    final profile = settings['profile'] as Map<String, String>;
    final profilePhotoB64 = settings['profilePhoto'] as String?;
    final reminderIntensity = settings['reminderIntensity'] as String;
    final notificationsEnabled = settings['notificationsEnabled'] as bool;
    final pin = settings['pin'] as String?;
    final appLockEnabled = pin != null && pin.isNotEmpty;

    final tasks = ref.watch(taskStreamProvider).value ?? [];
    final completedCount = tasks.where((t) => t.isDone).length;
    final habits = ref.watch(habitStreamProvider).value ?? [];

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 56, 20, 32),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: isDark
                      ? [AppColors.bgCardDark, AppColors.bgSectionDark]
                      : [AppColors.primary, AppColors.primaryDark],
                ),
              ),
              child: Column(
                children: [
                  Stack(
                    children: [
                      CircleAvatar(
                        radius: 44,
                        backgroundColor: Colors.white.withOpacity(0.2),
                        backgroundImage: profilePhotoB64 != null
                            ? MemoryImage(base64Decode(profilePhotoB64))
                            : null,
                        child: profilePhotoB64 == null
                            ? Text(
                                (profile['name'] ?? 'U').substring(0, 1).toUpperCase(),
                                style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w800, color: Colors.white),
                              )
                            : null,
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: GestureDetector(
                          onTap: _pickPhoto,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: const BoxDecoration(color: AppColors.accent, shape: BoxShape.circle),
                            child: const Icon(Icons.camera_alt_rounded, size: 14, color: Colors.white),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  GestureDetector(
                    onTap: _editProfile,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(profile['name'] ?? 'Your Name',
                            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white)),
                        const SizedBox(width: 6),
                        const Icon(Icons.edit_rounded, size: 15, color: Colors.white70),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(profile['email'] ?? '',
                      style: TextStyle(fontSize: 14, color: Colors.white.withOpacity(0.75))),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _Stat(label: 'Tasks Done', value: completedCount.toString()),
                      _VDivider(),
                      _Stat(label: 'Habits', value: habits.length.toString()),
                      _VDivider(),
                      _Stat(label: 'Best Streak', value: habits.isEmpty ? '0d' : '${habits.map((h) => h.streak).reduce((a, b) => a > b ? a : b)}d'),
                    ],
                  ),
                ],
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Appearance
                  _Section(title: 'Appearance', children: [
                    _Tile(
                      icon: Icons.dark_mode_rounded,
                      iconColor: AppColors.primaryLight,
                      title: 'Dark Mode',
                      trailing: Switch(
                        value: isDark,
                        onChanged: (v) => ref.read(themeProvider.notifier).setMode(
                          v ? ThemeMode.dark : ThemeMode.light,
                        ),
                        activeThumbColor: AppColors.primary,
                      ),
                    ),
                  ]),
                  const SizedBox(height: 16),

                  // Notifications
                  _Section(title: 'Notifications', children: [
                    _Tile(
                      icon: Icons.notifications_rounded,
                      iconColor: AppColors.warning,
                      title: 'Enable Notifications',
                      trailing: Switch(
                        value: notificationsEnabled,
                        onChanged: (v) => ref.read(settingsProvider.notifier).setNotificationsEnabled(v),
                        activeThumbColor: AppColors.primary,
                      ),
                    ),
                    _Tile(
                      icon: Icons.volume_up_rounded,
                      iconColor: AppColors.info,
                      title: 'Reminder Intensity',
                      trailing: DropdownButton<String>(
                        value: reminderIntensity,
                        underline: const SizedBox(),
                        items: ['Low', 'Medium', 'High', 'Escalating']
                            .map((v) => DropdownMenuItem(value: v, child: Text(v, style: const TextStyle(fontSize: 13))))
                            .toList(),
                        onChanged: (v) => ref.read(settingsProvider.notifier).setReminderIntensity(v!),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 16),

                  // Security
                  _Section(title: 'Security', children: [
                    _Tile(
                      icon: Icons.lock_rounded,
                      iconColor: AppColors.error,
                      title: 'App Lock (PIN)',
                      trailing: Switch(
                        value: appLockEnabled,
                        onChanged: (_) => _setupPin(appLockEnabled),
                        activeThumbColor: AppColors.primary,
                      ),
                    ),
                    _Tile(
                      icon: Icons.password_rounded,
                      iconColor: AppColors.high,
                      title: 'Change Password',
                      trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
                      onTap: _changePassword,
                    ),
                  ]),
                  const SizedBox(height: 16),

                  // Data
                  _Section(title: 'Data & Sync', children: [
                    _Tile(
                      icon: Icons.cloud_done_rounded,
                      iconColor: AppColors.success,
                      title: 'Real-time Sync',
                      subtitle: FirebaseService.isLoggedIn ? 'All data syncs automatically' : 'Sign in to enable sync',
                      trailing: Icon(
                        FirebaseService.isLoggedIn ? Icons.check_circle_rounded : Icons.info_outline_rounded,
                        color: FirebaseService.isLoggedIn ? AppColors.success : AppColors.textSecondary,
                        size: 20,
                      ),
                    ),
                  ]),
                  const SizedBox(height: 16),

                  // About
                  _Section(title: 'About', children: [
                    _Tile(
                      icon: Icons.info_outline_rounded,
                      iconColor: AppColors.textSecondary,
                      title: 'Version',
                      subtitle: '1.0.0',
                      trailing: const SizedBox(),
                    ),
                  ]),
                  const SizedBox(height: 16),

                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await FirebaseService.signOut();
                        if (!mounted) return;
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(builder: (_) => const LoginScreen()),
                          (_) => false,
                        );
                      },
                      icon: const Icon(Icons.logout_rounded, color: AppColors.error),
                      label: const Text('Sign Out', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w600)),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.error),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label, value;
  const _Stat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          children: [
            Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white)),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(0.7))),
          ],
        ),
      );
}

class _VDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      Container(width: 1, height: 36, color: Colors.white.withOpacity(0.25));
}

class _Section extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _Section({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(title.toUpperCase(),
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSecondary, letterSpacing: 1)),
        ),
        Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.bgCardDark : Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.3 : 0.04), blurRadius: 10, offset: const Offset(0, 3))],
          ),
          child: Column(children: children),
        ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String? subtitle;
  final Widget trailing;
  final VoidCallback? onTap;

  const _Tile({required this.icon, required this.iconColor, required this.title, required this.trailing, this.subtitle, this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: iconColor.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, size: 18, color: iconColor),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary)),
                  if (subtitle != null)
                    Text(subtitle!, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                ],
              ),
            ),
            trailing,
          ],
        ),
      ),
    );
  }
}
