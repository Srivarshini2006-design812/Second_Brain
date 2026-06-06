import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../theme/app_colors.dart';
import '../../models/task_model.dart';
import '../../providers/app_providers.dart';
import '../../services/notification_service.dart';
import '../../widgets/task_card.dart';
import '../tasks/add_task_screen.dart';

class FocusScreen extends ConsumerStatefulWidget {
  const FocusScreen({super.key});

  @override
  ConsumerState<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends ConsumerState<FocusScreen> {
  // Per-task elapsed seconds
  final Map<String, int> _elapsed = {};
  final Map<String, bool> _paused = {};
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() {
        for (final id in _elapsed.keys.toList()) {
          if (_paused[id] != true) _elapsed[id] = (_elapsed[id] ?? 0) + 1;
        }
      });
    });

    // Remind about forgotten active tasks every 30 mins
    Timer.periodic(const Duration(minutes: 30), (_) {
      final active = ref.read(activeTasksProvider);
      for (final t in active) {
        NotificationService.showFocusReminder(t.title);
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  String _formatTime(int seconds) {
    final h = seconds ~/ 3600;
    final m = (seconds % 3600) ~/ 60;
    final s = seconds % 60;
    if (h > 0) return '${h}h ${m.toString().padLeft(2, '0')}m';
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  void _togglePause(String id) {
    setState(() => _paused[id] = !(_paused[id] ?? false));
  }

  void _openEdit(TaskModel task) async {
    final result = await Navigator.push<TaskModel>(
      context,
      MaterialPageRoute(builder: (_) => AddTaskScreen(existingTask: task)),
    );
    if (result != null) ref.read(taskProvider.notifier).update(result);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeTasks = ref.watch(activeTasksProvider);

    // Start timers for newly active tasks
    for (final t in activeTasks) {
      _elapsed.putIfAbsent(t.id, () => 0);
      _paused.putIfAbsent(t.id, () => false);
    }

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 56, 20, 24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: isDark
                      ? [AppColors.bgCardDark, AppColors.bgSectionDark]
                      : [const Color(0xFF0EA5E9), const Color(0xFF0284C7)],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Current Focus',
                      style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: -0.5)),
                  const SizedBox(height: 4),
                  Text('What are you working on right now?',
                      style: TextStyle(fontSize: 14, color: Colors.white.withOpacity(0.8))),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
                    child: Row(
                      children: [
                        const Icon(Icons.play_circle_rounded, color: Colors.white, size: 20),
                        const SizedBox(width: 10),
                        Text('${activeTasks.length} active activit${activeTasks.length == 1 ? 'y' : 'ies'}',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (activeTasks.isEmpty)
            const SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.self_improvement_rounded, size: 64, color: AppColors.textSecondary),
                    SizedBox(height: 16),
                    Text('No active tasks', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
                    SizedBox(height: 8),
                    Text('Go to Tasks and tap ▶ to start working on one', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                  ],
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.only(top: 8),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) {
                    final task = activeTasks[i];
                    final elapsed = _elapsed[task.id] ?? 0;
                    final isPaused = _paused[task.id] ?? false;

                    return Column(
                      children: [
                        TaskCard(
                          task: task,
                          onToggle: () => ref.read(taskProvider.notifier).toggle(task.id),
                          onDelete: () {
                            ref.read(taskProvider.notifier).toggleActive(task.id);
                            _elapsed.remove(task.id);
                            _paused.remove(task.id);
                          },
                          onTap: () => _openEdit(task),
                        ),
                        // Timer row
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: AppColors.info.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.timer_rounded, size: 14, color: AppColors.info),
                                    const SizedBox(width: 6),
                                    Text(_formatTime(elapsed),
                                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.info)),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              GestureDetector(
                                onTap: () => _togglePause(task.id),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: (isPaused ? AppColors.warning : AppColors.success).withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                                          size: 14, color: isPaused ? AppColors.warning : AppColors.success),
                                      const SizedBox(width: 4),
                                      Text(isPaused ? 'Resume' : 'Pause',
                                          style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: isPaused ? AppColors.warning : AppColors.success)),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                  childCount: activeTasks.length,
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
          if (result != null) {
            final active = result.copyWith(isActive: true);
            ref.read(taskProvider.notifier).add(active);
            _elapsed[active.id] = 0;
            _paused[active.id] = false;
          }
        },
        backgroundColor: const Color(0xFF0EA5E9),
        child: const Icon(Icons.add_rounded),
      ),
    );
  }
}
