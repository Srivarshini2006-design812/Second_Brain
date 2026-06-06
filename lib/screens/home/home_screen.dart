import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../theme/app_colors.dart';
import '../../models/task_model.dart';
import '../../providers/app_providers.dart';
import '../../widgets/task_card.dart';
import '../tasks/add_task_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  Timer? _overdueTimer;

  @override
  void initState() {
    super.initState();
    // Check overdue every 5 minutes
    _overdueTimer = Timer.periodic(const Duration(minutes: 5), (_) {
      ref.read(taskProvider.notifier).checkOverdue();
    });
  }

  @override
  void dispose() {
    _overdueTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hour = DateTime.now().hour;
    final greeting = hour < 12 ? 'Good morning' : hour < 17 ? 'Good afternoon' : 'Good evening';

    final allTasks = ref.watch(taskStreamProvider).value ?? [];
    final overdue = ref.watch(overdueTasksProvider);
    final today = ref.watch(todayTasksProvider);
    final active = ref.watch(activeTasksProvider);
    final upcoming = ref.watch(upcomingTasksProvider);
    final completed = ref.watch(completedTasksProvider);
    final suggestions = ref.watch(guidanceSuggestionsProvider);
    final settings = ref.watch(settingsProvider);
    final profile = settings['profile'] as Map<String, String>;

    final completedToday = allTasks.where((t) =>
        t.isDone && t.completedAt != null &&
        t.completedAt!.day == DateTime.now().day).length;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // ── Header ──────────────────────────────────────
          SliverToBoxAdapter(
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 56, 20, 24),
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(greeting,
                                style: TextStyle(fontSize: 14, color: Colors.white.withOpacity(0.8), fontWeight: FontWeight.w500)),
                            const SizedBox(height: 2),
                            Text(profile['name'] ?? 'Your Second Brain',
                                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: -0.5)),
                          ],
                        ),
                      ),
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: Colors.white.withOpacity(0.2),
                        child: Text(
                          (profile['name'] ?? 'U').substring(0, 1).toUpperCase(),
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      _StatChip(label: 'Total', value: allTasks.where((t) => !t.isArchived).length.toString(), icon: Icons.list_rounded),
                      const SizedBox(width: 10),
                      _StatChip(label: 'Done today', value: completedToday.toString(), icon: Icons.check_circle_rounded),
                      const SizedBox(width: 10),
                      _StatChip(label: 'Overdue', value: overdue.length.toString(), icon: Icons.warning_rounded, isAlert: overdue.isNotEmpty),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // ── Smart Guidance Banner ────────────────────────
          if (suggestions.isNotEmpty)
            SliverToBoxAdapter(
              child: Container(
                margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.bgSectionDark : AppColors.primary.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.primary.withOpacity(0.2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.psychology_rounded, size: 16, color: AppColors.primary),
                        const SizedBox(width: 6),
                        const Text('Smart Guidance', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ...suggestions.map((s) => Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(s, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                        )),
                  ],
                ),
              ),
            ),

          // ── Sections ────────────────────────────────────
          if (overdue.isNotEmpty) ...[
            _sectionHeader('Overdue', overdue.length, AppColors.error, Icons.warning_amber_rounded),
            _taskList(overdue, ref),
          ],

          if (today.isNotEmpty) ...[
            _sectionHeader("Today's Focus", today.length, AppColors.warning, Icons.today_rounded),
            _taskList(today, ref),
          ],

          if (active.isNotEmpty) ...[
            _sectionHeader('Currently Active', active.length, AppColors.info, Icons.play_circle_rounded),
            _taskList(active, ref),
          ],

          if (upcoming.isNotEmpty) ...[
            _sectionHeader('Upcoming', upcoming.length, AppColors.primary, Icons.upcoming_rounded),
            _taskList(upcoming, ref),
          ],

          if (completed.isNotEmpty) ...[
            _sectionHeader('Completed', completed.length, AppColors.success, Icons.check_circle_rounded),
            _taskList(completed, ref),
          ],

          if (allTasks.isEmpty)
            const SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.task_alt_rounded, size: 64, color: AppColors.textSecondary),
                    SizedBox(height: 16),
                    Text('No tasks yet', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
                    SizedBox(height: 8),
                    Text('Tap + to add your first task', style: TextStyle(color: AppColors.textSecondary)),
                  ],
                ),
              ),
            ),

          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result = await Navigator.push<TaskModel>(
            context,
            MaterialPageRoute(builder: (_) => const AddTaskScreen()),
          );
          if (result != null) ref.read(taskProvider.notifier).add(result);
        },
        child: const Icon(Icons.add_rounded),
      ),
    );
  }

  SliverToBoxAdapter _sectionHeader(String title, int count, Color color, IconData icon) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(8)),
              child: Icon(icon, size: 16, color: color),
            ),
            const SizedBox(width: 10),
            Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: color)),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(20)),
              child: Text('$count', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color)),
            ),
          ],
        ),
      ),
    );
  }

  SliverList _taskList(List<TaskModel> tasks, WidgetRef ref) {
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (ctx, i) => TaskCard(
          task: tasks[i],
          onToggle: () => ref.read(taskProvider.notifier).toggle(tasks[i].id),
          onDelete: () => ref.read(taskProvider.notifier).delete(tasks[i].id),
          onToggleActive: () => ref.read(taskProvider.notifier).toggleActive(tasks[i].id),
          onTap: () => _openEdit(tasks[i]),
        ),
        childCount: tasks.length,
      ),
    );
  }

  void _openEdit(TaskModel task) async {
    final result = await Navigator.push<TaskModel>(
      context,
      MaterialPageRoute(builder: (_) => AddTaskScreen(existingTask: task)),
    );
    if (result != null) ref.read(taskProvider.notifier).update(result);
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final bool isAlert;

  const _StatChip({required this.label, required this.value, required this.icon, this.isAlert = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: isAlert ? AppColors.accentLight : Colors.white),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: isAlert ? AppColors.accentLight : Colors.white)),
              Text(label, style: TextStyle(fontSize: 9, color: Colors.white.withOpacity(0.7))),
            ],
          ),
        ],
      ),
    );
  }
}
