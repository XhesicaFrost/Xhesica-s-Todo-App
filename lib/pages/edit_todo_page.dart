import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import '../models/todo.dart';
import '../models/repeat_schedule.dart';
import '../models/deadline.dart';
import '../widgets/priority_mark.dart';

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
  late bool _repeating;
  late bool _weekly;
  late TimeOfDay _time;
  late Set<int> _weekdays;

  RepeatSchedule get _schedule => RepeatSchedule(
    hour: _time.hour,
    minute: _time.minute,
    weekdays: _weekly ? _weekdays : const {},
  );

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
    final schedule = widget.todo?.repeat;
    _repeating = schedule != null;
    _weekly = schedule != null && !schedule.daily;
    _weekdays = _weekly ? {...schedule!.weekdays} : {now.weekday};
    _time =
        schedule != null
            ? TimeOfDay(hour: schedule.hour, minute: schedule.minute)
            : TimeOfDay.fromDateTime(
              widget.todo?.dateTime ??
                  DateTime(now.year, now.month, now.day, now.hour + 1),
            );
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

  Future<void> _selectRepeatTime() async {
    final chosen = await showTimePicker(
      context: context,
      initialTime: _time,
      builder:
          (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
            child: child!,
          ),
    );
    if (chosen != null && mounted) setState(() => _time = chosen);
  }

  Widget _weekdayButton(int day) {
    final label = '周${'一二三四五六日'[day - 1]}';
    final selected = _weekdays.contains(day);
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      selected: selected,
      child: TextButton(
        style: TextButton.styleFrom(
          minimumSize: const Size(44, 44),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          backgroundColor: selected ? colors.primary : colors.surface,
          foregroundColor:
              selected ? colors.onPrimary : colors.onSurfaceVariant,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        onPressed:
            () => setState(() {
              if (selected) {
                _weekdays.remove(day);
              } else {
                _weekdays.add(day);
              }
            }),
        child: Text(label),
      ),
    );
  }

  bool get _missingDay => _repeating && _weekly && _weekdays.isEmpty;

  Widget _repeatFields() {
    final schedule = _schedule;
    final now = DateTime.now();
    final due =
        schedule.sameAs(widget.todo?.repeat)
            ? widget.todo!.dateTime
            : schedule.firstAfter(now);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text('重复频率'),
            for (final weekly in [false, true])
              ChoiceChip(
                showCheckmark: false,
                label: Text(weekly ? '每周' : '每天'),
                selected: _weekly == weekly,
                onSelected: (_) => setState(() => _weekly = weekly),
              ),
          ],
        ),
        if (_weekly) ...[
          const SizedBox(height: 8),
          Text(
            _weekdays.isEmpty ? '请至少选择一天' : '重复日期（可多选）',
            style: TextStyle(
              color:
                  _weekdays.isEmpty
                      ? Theme.of(context).colorScheme.error
                      : null,
            ),
          ),
          const SizedBox(height: 6),
          LayoutBuilder(
            builder: (context, box) {
              final large = MediaQuery.textScalerOf(context).scale(14) > 16;
              final columns = box.maxWidth >= 320 && !large ? 7 : 4;
              final gap = box.maxWidth < 332 && columns == 7 ? 2.0 : 4.0;
              final width = (box.maxWidth - gap * (columns - 1)) / columns;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (int day = 1; day <= 7; day++)
                    SizedBox(
                      width: width.floorToDouble(),
                      child: _weekdayButton(day),
                    ),
                ],
              );
            },
          ),
        ],
        const SizedBox(height: 12),
        ListTile(
          tileColor: Theme.of(context).colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          leading: const Icon(Icons.schedule_rounded),
          title: const Text('执行时间'),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${two(_time.hour)}:${two(_time.minute)}',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w600,
                  fontSize: 18,
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
          onTap: _selectRepeatTime,
        ),
        const SizedBox(height: 10),
        if (!_missingDay)
          Text(
            '本次 ${dueLabel(due, now)}，当天结束后自动刷新。',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 13,
            ),
          ),
      ],
    );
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
            content: Text(
              widget.todo?.repeat == null
                  ? '删除的任务会保留 7 天。'
                  : '将停止整组重复任务，7 天内可从回收站恢复。',
            ),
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
    final original = widget.todo;
    final schedule = _repeating ? _schedule : null;
    final changed = schedule != null && !schedule.sameAs(original?.repeat);
    final due =
        schedule == null
            ? (_duration == null ? _due : now.add(_duration!))
            : changed
            ? schedule.firstAfter(now)
            : original!.dateTime;
    Navigator.pop(
      context,
      Todo(
        title: _title.text.trim(),
        description: _description.text.trim(),
        color: _color,
        priority: _priority,
        createdAt: original?.createdAt ?? now,
        pinned: original?.pinned ?? false,
        manualOrder: original?.manualOrder,
        dateTime: due,
        repeat: schedule,
        cycleStartedAt:
            schedule == null
                ? null
                : changed
                ? now
                : original?.cycleStartedAt,
        isDone: !changed && (original?.isDone ?? false),
        completedAt: changed ? null : original?.completedAt,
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
                    const SizedBox(height: 18),
                    SegmentedButton<bool>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: false,
                          label: Text('普通任务'),
                          icon: Icon(Icons.event_outlined),
                        ),
                        ButtonSegment(
                          value: true,
                          label: Text('重复任务'),
                          icon: Icon(Icons.repeat_rounded),
                        ),
                      ],
                      selected: {_repeating},
                      onSelectionChanged: (values) {
                        FocusScope.of(context).unfocus();
                        setState(() => _repeating = values.single);
                      },
                    ),
                    const SizedBox(height: 12),
                    if (_repeating)
                      _repeatFields()
                    else ...[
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
                    ],
                    const SizedBox(height: 20),
                    DropdownButtonFormField<Priority>(
                      initialValue: _priority,
                      decoration: const InputDecoration(labelText: '优先级'),
                      items: [
                        for (final priority in Priority.values)
                          DropdownMenuItem(
                            value: priority,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (priority !=
                                    Priority.notImportantNotUrgent) ...[
                                  ExcludeSemantics(
                                    child: PriorityMark(priority),
                                  ),
                                  const SizedBox(width: 10),
                                ],
                                Flexible(child: Text(priority.displayName)),
                              ],
                            ),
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
                      onPressed: _missingDay ? null : _save,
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
