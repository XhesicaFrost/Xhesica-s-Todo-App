import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import '../models/todo.dart';
import '../models/deadline.dart';

class EditTodoPage extends StatefulWidget {
  const EditTodoPage({super.key, this.todo});
  final Todo? todo;

  @override
  State<EditTodoPage> createState() => _EditTodoPageState();
}

class _EditTodoPageState extends State<EditTodoPage> {
  final _form = GlobalKey<FormState>();
  final _nameFocus = FocusNode();
  late final _title = TextEditingController(text: widget.todo?.title);
  late final _description = TextEditingController(
    text: widget.todo?.description,
  );
  late Color? _color = widget.todo?.color;
  late Priority _priority =
      widget.todo?.priority ?? Priority.notImportantNotUrgent;
  late DateTime _due;
  Duration? _duration;
  static const _presets = {
    '30 分钟': Duration(minutes: 30),
    '1 小时': Duration(hours: 1),
    '1 天': Duration(days: 1),
    '7 天': Duration(days: 7),
  };

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final tonight = DateTime(now.year, now.month, now.day, 23, 59);
    _due =
        widget.todo?.dateTime ??
        (tonight.isAfter(now) ? tonight : tonight.add(const Duration(days: 1)));
  }

  @override
  void dispose() {
    _nameFocus.dispose();
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _due,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100, 12, 31),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_due),
    );
    if (time == null || !mounted) return;
    setState(() {
      _duration = null;
      _due = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  Future<void> _selectColor() async {
    Color? draft = _color ?? Theme.of(context).colorScheme.primary;
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('任务颜色'),
            content: SingleChildScrollView(
              child: ColorPicker(
                pickerColor: draft!,
                onColorChanged: (color) => draft = color,
                labelTypes: const [],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  draft = null;
                  Navigator.pop(context, true);
                },
                child: const Text('清除颜色'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('取消'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('确定'),
              ),
            ],
          ),
    );
    if (confirmed == true && mounted) setState(() => _color = draft);
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('移入回收站？'),
            content: const Text('删除的任务会保留 7 天。'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('取消'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('移入回收站'),
              ),
            ],
          ),
    );
    if (mounted && confirmed == true) Navigator.pop(context, 'delete');
  }

  void _save() {
    if (!_form.currentState!.validate()) {
      _nameFocus.requestFocus();
      return;
    }
    final now = DateTime.now();
    Navigator.pop(
      context,
      Todo(
        title: _title.text.trim(),
        description: _description.text.trim(),
        color: _color,
        priority: _priority,
        createdAt: widget.todo?.createdAt ?? now,
        dateTime: _duration == null ? _due : now.add(_duration!),
        isDone: widget.todo?.isDone ?? false,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final adding = widget.todo == null;
    return Scaffold(
      appBar: AppBar(
        title: Text(adding ? '新建任务' : '编辑任务'),
        actions: [
          if (!adding)
            IconButton(
              onPressed: _delete,
              tooltip: '删除任务',
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Form(
              key: _form,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      autofocus: adding,
                      focusNode: _nameFocus,
                      controller: _title,
                      decoration: const InputDecoration(labelText: '任务名称'),
                      validator:
                          (value) =>
                              value == null || value.trim().isEmpty
                                  ? '请输入任务名称'
                                  : null,
                    ),
                    const SizedBox(height: 22),
                    ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      tileColor: Theme.of(context).colorScheme.surface,
                      leading: const Icon(Icons.schedule_rounded),
                      title: const Text('截止时间'),
                      subtitle: Text(
                        _duration == null
                            ? dueLabel(_due, DateTime.now())
                            : '保存后 ${_presets.entries.firstWhere((e) => e.value == _duration).key} 截止',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: _selectDate,
                    ),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final entry in _presets.entries)
                          ChoiceChip(
                            label: Text(entry.key),
                            showCheckmark: false,
                            selected: _duration == entry.value,
                            onSelected:
                                (_) => setState(() {
                                  _duration = entry.value;
                                  _due = DateTime.now().add(entry.value);
                                }),
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    DropdownButtonFormField<Priority>(
                      initialValue: _priority,
                      decoration: const InputDecoration(labelText: '优先级'),
                      items: [
                        for (final priority in Priority.values)
                          DropdownMenuItem(
                            value: priority,
                            child: Text(priority.displayName),
                          ),
                      ],
                      onChanged: (value) => setState(() => _priority = value!),
                    ),
                    const SizedBox(height: 16),
                    ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      tileColor: Theme.of(context).colorScheme.surface,
                      leading: Icon(Icons.palette_outlined, color: _color),
                      title: const Text('任务颜色'),
                      trailing:
                          _color == null
                              ? const Text('未设置')
                              : CircleAvatar(
                                radius: 11,
                                backgroundColor: _color,
                              ),
                      onTap: _selectColor,
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _description,
                      minLines: 3,
                      maxLines: null,
                      decoration: const InputDecoration(
                        labelText: '备注（选填）',
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                      ),
                      onPressed: _save,
                      child: Text(adding ? '创建任务' : '保存修改'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
