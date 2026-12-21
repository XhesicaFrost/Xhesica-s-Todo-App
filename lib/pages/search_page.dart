import 'package:flutter/material.dart';
import '../models/deadline.dart';
import '../models/todo.dart';
import '../widgets/live_clock.dart';
import '../widgets/task_card.dart';

enum _Status { active, overdue, done }

class SearchPage extends StatefulWidget {
  const SearchPage({
    super.key,
    required this.todos,
    required this.onEdit,
    required this.onToggle,
  });
  final List<Todo> todos;
  final Future<void> Function(Todo todo) onEdit;
  final Future<void> Function(Todo todo) onToggle;

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _query = TextEditingController();
  Priority? _priority;
  _Status? _status;
  bool? _hasColor;
  bool? _repeating;
  DateTimeRange? _dates;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  bool _matches(Todo todo, DateTime now, String query) {
    if (todo.isDeleted) return false;
    if (_repeating != null && (todo.repeat != null) != _repeating) return false;
    if (_priority != null && todo.priority != _priority) return false;
    if (_hasColor != null && (todo.color != null) != _hasColor) return false;
    if (_dates != null) {
      final date = DateUtils.dateOnly(todo.dateTime);
      if (date.isBefore(_dates!.start) || date.isAfter(_dates!.end)) {
        return false;
      }
    }
    final status =
        todo.isDone
            ? _Status.done
            : Deadline(todo, now).overdue
            ? _Status.overdue
            : _Status.active;
    if (_status != null && _status != status) return false;
    return todo.title.toLowerCase().contains(query) ||
        todo.description.toLowerCase().contains(query);
  }

  Future<void> _selectDates() async {
    final dates = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100, 12, 31),
      initialDateRange: _dates,
    );
    if (mounted && dates != null) setState(() => _dates = dates);
  }

  Widget _filter<T>(
    String name,
    T? value,
    Map<T, String> options,
    ValueChanged<T?> onChange,
  ) {
    return PopupMenuButton<T>(
      tooltip: name,
      onSelected: (v) => setState(() => onChange(v)),
      itemBuilder:
          (_) => [
            for (final item in options.entries)
              PopupMenuItem(value: item.key, child: Text(item.value)),
          ],
      child: _chip(
        options[value] ?? name,
        value == null ? null : () => setState(() => onChange(null)),
      ),
    );
  }

  Widget _chip(String title, VoidCallback? clear) => Container(
    padding: const EdgeInsets.only(left: 12, right: 4),
    decoration: BoxDecoration(
      color:
          clear == null
              ? Theme.of(context).colorScheme.surface
              : Theme.of(context).colorScheme.primaryContainer,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(title),
        if (clear != null)
          IconButton(
            onPressed: clear,
            icon: const Icon(Icons.close, size: 18),
            tooltip: '清除$title',
          )
        else
          const SizedBox(
            height: 48,
            width: 28,
            child: Icon(Icons.arrow_drop_down),
          ),
      ],
    ),
  );

  Future<void> _update(Future<void> action) async {
    await action;
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final query = _query.text.trim().toLowerCase();
    final range = _dates;
    return Scaffold(
      appBar: AppBar(
        title: const Text('搜索任务'),
        actions: [
          TextButton(
            onPressed:
                () => setState(() {
                  _query.clear();
                  _priority = null;
                  _hasColor = null;
                  _repeating = null;
                  _status = null;
                  _dates = null;
                }),
            child: const Text('重置'),
          ),
        ],
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: LiveClock(
              builder: (now) {
                final matches =
                    widget.todos.where((t) => _matches(t, now, query)).toList();
                return CustomScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.all(16),
                      sliver: SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TextField(
                              controller: _query,
                              autofocus: true,
                              onChanged: (_) => setState(() {}),
                              decoration: const InputDecoration(
                                hintText: '搜索任务名称或备注',
                                prefixIcon: Icon(Icons.search),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _filter('任务类型', _repeating, const {
                                  false: '普通任务',
                                  true: '重复任务',
                                }, (v) => _repeating = v),
                                _filter('优先级', _priority, {
                                  for (final p in Priority.values)
                                    p: p.displayName,
                                }, (v) => _priority = v),
                                _filter('状态', _status, const {
                                  _Status.active: '未逾期',
                                  _Status.overdue: '已逾期',
                                  _Status.done: '已完成',
                                }, (v) => _status = v),
                                _filter('颜色', _hasColor, const {
                                  true: '有颜色',
                                  false: '无颜色',
                                }, (v) => _hasColor = v),
                                InkWell(
                                  onTap: _selectDates,
                                  child: _chip(
                                    range == null
                                        ? '日期范围'
                                        : '${range.start.month}/${range.start.day} – ${range.end.month}/${range.end.day}',
                                    range == null
                                        ? null
                                        : () => setState(() => _dates = null),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (matches.isEmpty)
                      const SliverFillRemaining(
                        hasScrollBody: false,
                        child: Center(child: Text('没有匹配的任务')),
                      )
                    else
                      SliverList.builder(
                        itemCount: matches.length,
                        itemBuilder: (_, index) {
                          final todo = matches[index];
                          return Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                            child: TaskCard(
                              todo: todo,
                              now: now,
                              onEdit: () => _update(widget.onEdit(todo)),
                              onToggle: () => _update(widget.onToggle(todo)),
                            ),
                          );
                        },
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
