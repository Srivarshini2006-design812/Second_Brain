import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../theme/app_colors.dart';
import '../../models/task_model.dart';
import '../../models/enums.dart';
import '../../providers/app_providers.dart';
import '../../widgets/task_card.dart';
import '../tasks/add_task_screen.dart';

class TasksListScreen extends ConsumerStatefulWidget {
  const TasksListScreen({super.key});

  @override
  ConsumerState<TasksListScreen> createState() => _TasksListScreenState();
}

class _TasksListScreenState extends ConsumerState<TasksListScreen> {
  TaskCategory? _filterCategory;
  TaskPriority? _filterPriority;
  String _search = '';
  bool _showArchived = false;

  List<TaskModel> _filtered(List<TaskModel> tasks) {
    return tasks.where((t) {
      if (!_showArchived && t.isArchived) return false;
      if (_filterCategory != null && t.category != _filterCategory) return false;
      if (_filterPriority != null && t.priority != _filterPriority) return false;
      if (_search.isNotEmpty && !t.title.toLowerCase().contains(_search.toLowerCase())) return false;
      return true;
    }).toList()
      ..sort((a, b) => b.smartScore.compareTo(a.smartScore));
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
    final tasks = ref.watch(taskStreamProvider).value ?? [];
    final filtered = _filtered(tasks);

    return Scaffold(
      appBar: AppBar(
        title: const Text('All Tasks'),
        actions: [
          IconButton(
            icon: Icon(_showArchived ? Icons.archive_rounded : Icons.archive_outlined, color: AppColors.textSecondary),
            onPressed: () => setState(() => _showArchived = !_showArchived),
            tooltip: 'Toggle archived',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextField(
              onChanged: (v) => setState(() => _search = v),
              decoration: InputDecoration(
                hintText: 'Search tasks...',
                prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textSecondary),
                suffixIcon: _search.isNotEmpty
                    ? IconButton(icon: const Icon(Icons.close_rounded, size: 18), onPressed: () => setState(() => _search = ''))
                    : null,
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _Chip(label: 'All', selected: _filterCategory == null, color: AppColors.primary, onTap: () => setState(() => _filterCategory = null)),
                const SizedBox(width: 8),
                ...TaskCategory.values.map((c) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: _Chip(label: c.label, selected: _filterCategory == c, color: c.color, icon: c.icon,
                          onTap: () => setState(() => _filterCategory = _filterCategory == c ? null : c)),
                    )),
              ],
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 32,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: TaskPriority.values.map((p) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _Chip(label: p.label, selected: _filterPriority == p, color: p.color, icon: p.icon,
                        onTap: () => setState(() => _filterPriority = _filterPriority == p ? null : p)),
                  )).toList(),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.search_off_rounded, size: 56, color: AppColors.textSecondary.withOpacity(0.5)),
                        const SizedBox(height: 12),
                        const Text('No tasks found', style: TextStyle(color: AppColors.textSecondary, fontSize: 16)),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: filtered.length,
                    itemBuilder: (ctx, i) => TaskCard(
                      task: filtered[i],
                      onToggle: () => ref.read(taskProvider.notifier).toggle(filtered[i].id),
                      onDelete: () => ref.read(taskProvider.notifier).delete(filtered[i].id),
                      onToggleActive: () => ref.read(taskProvider.notifier).toggleActive(filtered[i].id),
                      onTap: () => _openEdit(filtered[i]),
                    ),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result = await Navigator.push<TaskModel>(context, MaterialPageRoute(builder: (_) => const AddTaskScreen()));
          if (result != null) ref.read(taskProvider.notifier).add(result);
        },
        child: const Icon(Icons.add_rounded),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final IconData? icon;
  final VoidCallback onTap;

  const _Chip({required this.label, required this.selected, required this.color, required this.onTap, this.icon});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? color : color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? color : Colors.transparent, width: 1.5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[Icon(icon, size: 12, color: selected ? Colors.white : color), const SizedBox(width: 4)],
            Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: selected ? Colors.white : color)),
          ],
        ),
      ),
    );
  }
}
