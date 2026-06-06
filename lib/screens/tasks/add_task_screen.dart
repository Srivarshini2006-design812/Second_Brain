import 'package:flutter/material.dart';
import '../../models/task_model.dart';
import '../../models/enums.dart';
import '../../theme/app_colors.dart';

class AddTaskScreen extends StatefulWidget {
  final TaskModel? existingTask;
  const AddTaskScreen({super.key, this.existingTask});

  @override
  State<AddTaskScreen> createState() => _AddTaskScreenState();
}

class _AddTaskScreenState extends State<AddTaskScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _notesCtrl;

  late TaskPriority _priority;
  late TaskCategory _category;
  late RecurringType _recurring;
  DateTime? _deadline;
  DateTime? _reminderTime;
  late int _estimatedMinutes;

  bool get _isEditing => widget.existingTask != null;

  @override
  void initState() {
    super.initState();
    final t = widget.existingTask;
    _titleCtrl = TextEditingController(text: t?.title ?? '');
    _descCtrl = TextEditingController(text: t?.description ?? '');
    _notesCtrl = TextEditingController(text: t?.notes ?? '');
    _priority = t?.priority ?? TaskPriority.medium;
    _category = t?.category ?? TaskCategory.personal;
    _recurring = t?.recurring ?? RecurringType.none;
    _deadline = t?.deadline;
    _reminderTime = t?.reminderTime;
    _estimatedMinutes = t?.estimatedMinutes ?? 0;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final task = TaskModel(
      id: widget.existingTask?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      title: _titleCtrl.text.trim(),
      description: _descCtrl.text.trim(),
      notes: _notesCtrl.text.trim(),
      priority: _priority,
      category: _category,
      deadline: _deadline,
      reminderTime: _reminderTime,
      recurring: _recurring,
      estimatedMinutes: _estimatedMinutes,
      isDone: widget.existingTask?.isDone ?? false,
      isActive: widget.existingTask?.isActive ?? false,
      isArchived: widget.existingTask?.isArchived ?? false,
      createdAt: widget.existingTask?.createdAt,
      completedAt: widget.existingTask?.completedAt,
    );
    Navigator.pop(context, task);
  }

  Future<void> _pickDeadline() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _deadline ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_deadline ?? DateTime.now()));
    if (time == null) return;
    setState(() => _deadline = DateTime(date.year, date.month, date.day, time.hour, time.minute));
  }

  Future<void> _pickReminder() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _reminderTime ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_reminderTime ?? DateTime.now()));
    if (time == null) return;
    setState(() => _reminderTime = DateTime(date.year, date.month, date.day, time.hour, time.minute));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Task' : 'New Task'),
        leading: IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(context)),
        actions: [
          TextButton(
            onPressed: _submit,
            child: Text(_isEditing ? 'Update' : 'Save',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Title
            TextFormField(
              controller: _titleCtrl,
              autofocus: !_isEditing,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              decoration: const InputDecoration(hintText: 'Task title...'),
              validator: (v) => v == null || v.trim().isEmpty ? 'Title is required' : null,
            ),
            const SizedBox(height: 12),

            // Description
            TextFormField(
              controller: _descCtrl,
              maxLines: 2,
              decoration: const InputDecoration(hintText: 'Description (optional)'),
            ),
            const SizedBox(height: 20),

            // Priority
            _Label('Priority'),
            const SizedBox(height: 8),
            Row(
              children: TaskPriority.values.map((p) {
                final sel = _priority == p;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _priority = p),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: sel ? p.color : p.color.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: sel ? p.color : Colors.transparent, width: 2),
                      ),
                      child: Column(
                        children: [
                          Icon(p.icon, size: 18, color: sel ? Colors.white : p.color),
                          const SizedBox(height: 4),
                          Text(p.label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: sel ? Colors.white : p.color)),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            // Category
            _Label('Category'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: TaskCategory.values.map((c) {
                final sel = _category == c;
                return GestureDetector(
                  onTap: () => setState(() => _category = c),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: sel ? c.color : c.color.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: sel ? c.color : Colors.transparent, width: 1.5),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(c.icon, size: 14, color: sel ? Colors.white : c.color),
                        const SizedBox(width: 6),
                        Text(c.label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: sel ? Colors.white : c.color)),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            // Deadline
            _Label('Deadline'),
            const SizedBox(height: 8),
            _DatePickerTile(
              icon: Icons.calendar_today_rounded,
              value: _deadline,
              placeholder: 'Set deadline',
              onTap: _pickDeadline,
              onClear: () => setState(() => _deadline = null),
              isDark: isDark,
            ),
            const SizedBox(height: 14),

            // Reminder
            _Label('Reminder'),
            const SizedBox(height: 8),
            _DatePickerTile(
              icon: Icons.notifications_rounded,
              value: _reminderTime,
              placeholder: 'Set reminder',
              onTap: _pickReminder,
              onClear: () => setState(() => _reminderTime = null),
              isDark: isDark,
            ),
            const SizedBox(height: 20),

            // Recurring
            _Label('Recurring'),
            const SizedBox(height: 8),
            Row(
              children: RecurringType.values.map((r) {
                final sel = _recurring == r;
                final labels = ['None', 'Daily', 'Weekly', 'Monthly'];
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _recurring = r),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: sel ? AppColors.primary : AppColors.primary.withOpacity(0.06),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(labels[r.index],
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: sel ? Colors.white : AppColors.primary)),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            // Estimated duration
            _Label('Estimated Duration'),
            const SizedBox(height: 8),
            Row(
              children: [30, 60, 90, 120].map((min) {
                final sel = _estimatedMinutes == min;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _estimatedMinutes = sel ? 0 : min),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: sel ? AppColors.accent : AppColors.accent.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text('${min}m',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: sel ? Colors.white : AppColors.accent)),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            // Notes
            TextFormField(
              controller: _notesCtrl,
              maxLines: 3,
              decoration: const InputDecoration(hintText: 'Notes (optional)'),
            ),
            const SizedBox(height: 32),

            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _submit,
                child: Text(_isEditing ? 'Update Task' : 'Add Task'),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(text,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textSecondary, letterSpacing: 0.5));
  }
}

class _DatePickerTile extends StatelessWidget {
  final IconData icon;
  final DateTime? value;
  final String placeholder;
  final VoidCallback onTap;
  final VoidCallback onClear;
  final bool isDark;

  const _DatePickerTile({
    required this.icon,
    required this.value,
    required this.placeholder,
    required this.onTap,
    required this.onClear,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final label = value != null
        ? '${value!.day}/${value!.month}/${value!.year}  ${value!.hour.toString().padLeft(2, '0')}:${value!.minute.toString().padLeft(2, '0')}'
        : placeholder;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isDark ? AppColors.bgSectionDark : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: value != null ? AppColors.primary : AppColors.divider),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: value != null ? AppColors.primary : AppColors.textSecondary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(label,
                  style: TextStyle(
                      color: value != null ? (isDark ? AppColors.textPrimaryDark : AppColors.textPrimary) : AppColors.textSecondary,
                      fontWeight: value != null ? FontWeight.w600 : FontWeight.w400)),
            ),
            if (value != null)
              GestureDetector(
                onTap: onClear,
                child: const Icon(Icons.close_rounded, size: 18, color: AppColors.textSecondary),
              ),
          ],
        ),
      ),
    );
  }
}
