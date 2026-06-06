import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../theme/app_colors.dart';
import '../../models/habit_model.dart';
import '../../providers/app_providers.dart';

class HabitsScreen extends ConsumerWidget {
  const HabitsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habits = ref.watch(habitStreamProvider).value ?? [];
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final completed = habits.where((h) => h.doneToday).length;
    final progress = habits.isEmpty ? 0.0 : completed / habits.length;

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
                      : [AppColors.success, const Color(0xFF059669)],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Habits & Routines',
                      style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: -0.5)),
                  const SizedBox(height: 4),
                  Text('Build consistency, one day at a time',
                      style: TextStyle(fontSize: 14, color: Colors.white.withOpacity(0.8))),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Text('$completed/${habits.length} done today',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
                      const Spacer(),
                      Text('${(progress * 100).round()}%',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: progress,
                      backgroundColor: Colors.white.withOpacity(0.25),
                      valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                      minHeight: 8,
                    ),
                  ),
                ],
              ),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (ctx, i) => _HabitCard(
                  habit: habits[i],
                  isDark: isDark,
                  onToggle: () => ref.read(habitProvider.notifier).toggle(habits[i].id),
                  onDelete: () => ref.read(habitProvider.notifier).delete(habits[i].id),
                ),
                childCount: habits.length,
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddDialog(context, ref),
        backgroundColor: AppColors.success,
        child: const Icon(Icons.add_rounded),
      ),
    );
  }

  void _showAddDialog(BuildContext context, WidgetRef ref) {
    final ctrl = TextEditingController();
    String selectedIcon = 'star';
    int selectedColor = AppColors.primary.toARGB32();

    final iconOptions = ['star', 'fitness', 'book', 'code', 'water', 'meditation', 'heart', 'run', 'sleep', 'food', 'money'];
    final colorOptions = [
      AppColors.primary.toARGB32(), AppColors.health.toARGB32(), AppColors.study.toARGB32(),
      AppColors.coding.toARGB32(), AppColors.info.toARGB32(), AppColors.personal.toARGB32(),
      AppColors.accent.toARGB32(), AppColors.success.toARGB32(),
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('New Habit', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 16),
              TextField(
                controller: ctrl,
                autofocus: true,
                decoration: const InputDecoration(hintText: 'Habit name...'),
              ),
              const SizedBox(height: 16),
              const Text('Icon', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: iconOptions.map((name) {
                  final h = HabitModel(id: '', title: '', iconName: name, colorValue: selectedColor);
                  final sel = selectedIcon == name;
                  return GestureDetector(
                    onTap: () => setModalState(() => selectedIcon = name),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: sel ? Color(selectedColor).withValues(alpha: 0.2) : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: sel ? Color(selectedColor) : AppColors.divider),
                      ),
                      child: Icon(h.icon, size: 20, color: Color(selectedColor)),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              const Text('Color', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
              const SizedBox(height: 8),
              Row(
                children: colorOptions.map((c) {
                  final sel = selectedColor == c;
                  return GestureDetector(
                    onTap: () => setModalState(() => selectedColor = c),
                    child: Container(
                      margin: const EdgeInsets.only(right: 8),
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: Color(c),
                        shape: BoxShape.circle,
                        border: Border.all(color: sel ? Colors.white : Colors.transparent, width: 3),
                        boxShadow: sel ? [BoxShadow(color: Color(c).withValues(alpha: 0.5), blurRadius: 6)] : [],
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () {
                    if (ctrl.text.trim().isNotEmpty) {
                      ref.read(habitProvider.notifier).add(HabitModel(
                        id: DateTime.now().millisecondsSinceEpoch.toString(),
                        title: ctrl.text.trim(),
                        iconName: selectedIcon,
                        colorValue: selectedColor,
                      ));
                      Navigator.pop(ctx);
                    }
                  },
                  child: const Text('Add Habit'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HabitCard extends StatelessWidget {
  final HabitModel habit;
  final bool isDark;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  const _HabitCard({required this.habit, required this.isDark, required this.onToggle, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: Key(habit.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(color: AppColors.error.withOpacity(0.1), borderRadius: BorderRadius.circular(16)),
        child: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
      ),
      onDismissed: (_) => onDelete(),
      child: GestureDetector(
        onTap: onToggle,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: habit.doneToday ? habit.color.withOpacity(0.12) : (isDark ? AppColors.bgCardDark : Colors.white),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: habit.doneToday ? habit.color : Colors.transparent, width: 1.5),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.3 : 0.05), blurRadius: 10, offset: const Offset(0, 3))],
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: habit.color.withOpacity(habit.doneToday ? 0.2 : 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(habit.icon, color: habit.color, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(habit.title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                          decoration: habit.doneToday ? TextDecoration.lineThrough : null,
                          decorationColor: AppColors.textSecondary,
                        )),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.local_fire_department_rounded, size: 13, color: AppColors.high),
                        const SizedBox(width: 3),
                        Text('${habit.streak} day streak',
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w500)),
                      ],
                    ),
                  ],
                ),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: habit.doneToday ? habit.color : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: habit.doneToday ? habit.color : AppColors.textSecondary, width: 2),
                ),
                child: habit.doneToday ? const Icon(Icons.check_rounded, size: 16, color: Colors.white) : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
