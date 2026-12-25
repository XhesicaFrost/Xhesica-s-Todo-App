import 'dart:async';
import 'package:flutter/material.dart';
import '../models/todo.dart';
import '../models/task_order.dart';
import '../widgets/reorderable_task.dart';
import '../models/deadline.dart';
import '../widgets/deadline_panel.dart';
import '../widgets/completion_log.dart';
import '../widgets/panel_style.dart';
import '../services/storage_helper.dart';
import '../services/hitokoto_service.dart';
import '../widgets/live_clock.dart';
import '../widgets/task_card.dart';
import 'edit_todo_page.dart';
import 'search_page.dart';
import 'trash_page.dart';

class MyHomePage extends StatefulWidget {
  const MyHomePage({
    super.key,
    required this.title,
    this.clock = DateTime.now,
    this.fetchQuote = HitokotoService.fetchHitokoto,
    this.load = StorageHelper.loadTodoList,
    this.save = StorageHelper.saveTodoList,
  });
  final DateTime Function() clock;
  final Future<String?> Function() fetchQuote;
  final Future<List<Todo>> Function() load;
  final Future<void> Function(List<Todo>) save;
  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> with WidgetsBindingObserver {
  final _quote = ValueNotifier<({String? text, bool loading})>((
    text: null,
    loading: false,
  ));
  Timer? _midnight;
  List<Todo> _todos = [];
  bool _loading = true;
  bool _failed = false;
  bool _showDone = false;
  DateTime? _historyDate;
  final _finishing = <Todo, Timer>{};
  TaskOrder _order = TaskOrder.deadline;
  bool _grid = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    _refreshQuote();
  }

  @override
  void dispose() {
    for (final timer in _finishing.values) {
      timer.cancel();
    }
    _quote.dispose();
    _midnight?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refreshDay();
  }

  void _refreshDay() {
    if (_refreshRepeats()) {
      setState(() {});
      _persist();
    }
  }

  bool _refreshRepeats() {
    _midnight?.cancel();
    final now = widget.clock();
    var changed = false;
    var hasRepeat = false;
    final archived = <Todo>[];
    for (final todo in _todos) {
      if (todo.repeat == null || todo.isDeleted) continue;
      hasRepeat = true;
      if (todo.refreshRepeat(now, onArchive: archived.add)) changed = true;
    }
    if (archived.isNotEmpty) _todos.addAll(archived);
    if (hasRepeat) {
      final next = DateTime(now.year, now.month, now.day + 1);
      _midnight = Timer(next.difference(now), _refreshDay);
    }
    return changed;
  }

  Future<void> _load() async {
    try {
      final todos = await widget.load();
      if (!mounted) return;
      setState(() {
        _todos = todos;
        if (todos.any((t) => t.manualOrder != null)) _order = TaskOrder.manual;
        _loading = _failed = false;
      });
      if (_refreshRepeats()) await _persist();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  Future<void> _change(VoidCallback update) {
    setState(() {
      update();
      _refreshRepeats();
    });
    return _persist();
  }

  Future<void> _persist() async {
    try {
      await widget.save(_todos);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('保存失败，修改暂时只保留在当前页面'),
          action: SnackBarAction(label: '重试', onPressed: _persist),
        ),
      );
    }
  }

  Future<void> _edit([Todo? todo]) async {
    final result = await Navigator.push<Object>(
      context,
      MaterialPageRoute(builder: (_) => EditTodoPage(todo: todo)),
    );
    if (!mounted) return;
    if (result == 'delete' && todo != null) {
      await _trash(todo);
    } else if (result is Todo) {
      await _change(() {
        if (todo == null) {
          _todos.add(result);
          _showDone = false;
          _historyDate = null;
        } else {
          if (todo.isDone && !result.isDone) {
            _todos.add(todo.completedOccurrence());
          }
          _todos[_todos.indexOf(todo)] = result;
        }
      });
    }
  }

  Future<void> _trash(Todo todo) async {
    await _change(() {
      todo.pinned = false;
      todo.deletedAt = DateTime.now();
    });
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('已移入回收站'),
        action: SnackBarAction(label: '撤销', onPressed: () => _restore(todo)),
      ),
    );
  }

  Future<void> _toggle(Todo todo) => _change(() {
    todo.toggleDone(widget.clock());
  });

  void _complete(Todo todo) {
    if (todo.isDone || _finishing.containsKey(todo)) return;
    if (!MediaQuery.disableAnimationsOf(context)) {
      // Save immediately. Only the outgoing card stays for the animation.
      _finishing[todo] = Timer(TaskCard.finishDuration, () {
        setState(() => _finishing.remove(todo));
      });
    }
    _toggle(todo);
  }

  Future<void> _pickHistoryDate(CompletionHistory history) async {
    final dates = history.byDay.keys.whereType<DateTime>().toList()..sort();
    if (dates.isEmpty) return;
    final picked = await showDatePicker(
      context: context,
      helpText: '选择完成日期',
      firstDate: dates.first,
      lastDate: dates.last,
      currentDate: widget.clock(),
      initialDate:
          history.byDay.containsKey(_historyDate) && _historyDate != null
              ? _historyDate
              : dates.last,
      selectableDayPredicate: history.byDay.containsKey,
    );
    if (mounted && picked != null) setState(() => _historyDate = picked);
  }

  Future<void> _chooseTracked(List<Todo> active, DateTime now) async {
    final options = [...active]..sort(TaskOrder.deadline.compare);
    final index = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: PanelStyle.surface,
      showDragHandle: true,
      builder:
          (context) => SafeArea(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: options.length + 1,
              itemBuilder: (context, i) {
                final task = i == 0 ? null : options[i - 1];
                final selected = task?.pinned ?? !options.any((t) => t.pinned);
                return ListTile(
                  onTap: () => Navigator.pop(context, i),
                  selected: selected,
                  leading: Icon(
                    task == null
                        ? Icons.schedule_rounded
                        : Icons.push_pin_outlined,
                  ),
                  title: Text(task?.title ?? '自动追踪'),
                  subtitle: Text(
                    task == null ? '最近即将截止的任务' : dueLabel(task.dateTime, now),
                  ),
                  trailing: selected ? const Icon(Icons.check_rounded) : null,
                );
              },
            ),
          ),
    );
    if (!mounted || index == null) return;
    final choice = index == 0 ? null : options[index - 1];
    await _change(() {
      for (final t in _todos) {
        t.pinned = t == choice && !t.isDone && !t.isDeleted;
      }
    });
  }

  void _reorder(List<Todo> items, Todo source, Todo target) {
    if (!TaskOrder.move(_todos, items, source, target)) return;
    setState(() => _order = TaskOrder.manual);
    _persist();
  }

  Future<void> _restore(Todo todo) => _change(() => todo.deletedAt = null);

  void _openTrash() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (_) => TrashPage(
              trashedTodos:
                  _todos
                      .where((t) => t.isDeleted && !t.isExpiredInTrash)
                      .toList(),
              onRestore: _restore,
              onDeleteForever: (todo) => _change(() => _todos.remove(todo)),
            ),
      ),
    );
  }

  void _search() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (_) => SearchPage(todos: _todos, onEdit: _edit, onToggle: _toggle),
      ),
    );
  }

  Future<void> _refreshQuote() async {
    final previous = _quote.value;
    if (previous.loading) return;
    _quote.value = (text: previous.text, loading: true);
    final text = await widget.fetchQuote();
    if (!mounted) return;
    _quote.value = (text: text ?? 'Time is running out', loading: false);
  }

  void _showQuote() {
    if (_quote.value.text == null) {
      _refreshQuote();
      return;
    }
    showDialog<void>(
      context: context,
      builder:
          (context) => ValueListenableBuilder(
            valueListenable: _quote,
            builder:
                (context, quote, _) => AlertDialog(
                  title: const Text('每日一言'),
                  scrollable: true,
                  content: SelectableText(quote.text!),
                  actions: [
                    TextButton(
                      onPressed: quote.loading ? null : _refreshQuote,
                      child: const Text('换一句'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('关闭'),
                    ),
                  ],
                ),
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading || _failed) {
      return Scaffold(
        body: Center(
          child:
              _loading
                  ? const CircularProgressIndicator()
                  : TextButton(
                    onPressed: _load,
                    child: const Text('读取任务失败，点击重试'),
                  ),
        ),
      );
    }
    final active = _todos.where((t) => !t.isDeleted && !t.isDone).toList();
    final done = _todos.where((t) => !t.isDeleted && t.isDone).toList();
    active.sort(_order.compare);
    final repeatingDone = done.where((t) => t.repeat != null).toList();
    final history = CompletionHistory(done);
    final entries = _showDone ? history.entries(_historyDate) : const <Todo>[];
    final visible =
        _finishing.isEmpty
            ? active
            : ([
              ...active,
              ..._finishing.keys.where((t) => t.isDone && !t.isDeleted),
            ]..sort(_order.compare));
    final size = MediaQuery.sizeOf(context);
    final split = size.width >= 600 && size.height < 510;
    return Scaffold(
      body: SafeArea(
        bottom: split,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1040),
            child: LiveClock(
              clock: widget.clock,
              builder: (now) {
                final overview = DeadlineOverview(
                  active,
                  now,
                  completed: repeatingDone,
                );
                final items =
                    _order == TaskOrder.priority
                        ? [
                          ...visible.where((t) => !t.dateTime.isAfter(now)),
                          ...visible.where((t) => t.dateTime.isAfter(now)),
                        ]
                        : visible;
                final panel = Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: DeadlinePanel(
                    overview: overview,
                    now: now,
                    onEdit: _edit,
                    onSwitch:
                        active.isEmpty
                            ? null
                            : () => _chooseTracked(active, now),
                  ),
                );
                final tasks = CustomScrollView(
                  slivers: [
                    if (!split) ...[
                      SliverToBoxAdapter(child: _header(now)),
                      SliverToBoxAdapter(child: panel),
                    ],
                    SliverToBoxAdapter(
                      child: _toolbar(active.length, history, now),
                    ),
                    if (_showDone && entries.isNotEmpty)
                      CompletionLog(
                        entries: entries,
                        today: now,
                        onReopen: _toggle,
                        onEdit: _edit,
                        onTrash: _trash,
                      )
                    else if (_showDone || items.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: _empty(done.isNotEmpty),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                        sliver: _tasks(items, now),
                      ),
                  ],
                );
                if (!split) return tasks;
                return Row(
                  children: [
                    SizedBox(
                      width: size.width.clamp(600, 840) * .47,
                      child: ListView(
                        primary: false,
                        children: [_header(now), panel],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        children: [Expanded(child: tasks), _createButton()],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
      bottomNavigationBar:
          split ? null : SafeArea(top: false, child: _createButton()),
    );
  }

  Widget _createButton() => Center(
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 540),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: PanelStyle.mint,
            foregroundColor: PanelStyle.background,
            minimumSize: const Size.fromHeight(50),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          onPressed: () => _edit(),
          icon: const Icon(Icons.add_rounded, size: 22),
          label: const Text(
            '新任务',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ),
      ),
    ),
  );

  Widget _tasks(List<Todo> items, DateTime now) {
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.crossAxisExtent;
        final textScale = MediaQuery.textScalerOf(context).scale(16) / 16;
        final columns = ((width + 10) / 148).floor().clamp(1, 4);
        final compact = _grid && columns > 1 && textScale <= 1.15;
        Widget buildTile(BuildContext context, int index) {
          final todo = items[index];
          if (_finishing.containsKey(todo) && todo.isDone) {
            return TaskCard(
              key: ObjectKey(todo),
              todo: todo.copyWith(isDone: false),
              now: now,
              compact: compact,
              finishing: true,
              onEdit: () {},
              onToggle: () {},
            );
          }
          return ReorderableTask(
            key: ObjectKey(todo),
            todo: todo,
            index: index,
            length: items.length,
            onDrop: (source) => _reorder(items, source, todo),
            onMove:
                (direction) => _reorder(items, todo, items[index + direction]),
            child: Dismissible(
              key: ObjectKey(todo),
              direction: DismissDirection.endToStart,
              background: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.delete_outline),
              ),
              onDismissed: (_) => _trash(todo),
              child: TaskCard(
                todo: todo,
                now: now,
                compact: compact,
                onEdit: () => _edit(todo),
                onToggle: () => _complete(todo),
              ),
            ),
          );
        }

        if (!compact) {
          return SliverList.separated(
            itemCount: items.length,
            itemBuilder: buildTile,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
          );
        }
        return SliverGrid.builder(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            mainAxisExtent: 146 + (textScale - 1).clamp(0.0, 1.0) * 110,
          ),
          itemCount: items.length,
          itemBuilder: buildTile,
        );
      },
    );
  }

  Widget _header(DateTime now) {
    final date = '${now.month}月${now.day}日  周${'一二三四五六日'[now.weekday - 1]}';
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 8, 10),
      child: ValueListenableBuilder(
        valueListenable: _quote,
        builder:
            (context, quote, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 12,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            widget.title,
                            style: const TextStyle(
                              fontFamily: PanelStyle.titleFont,
                              fontSize: 29,
                              height: 1.18,
                            ),
                          ),
                          Text(
                            date,
                            style: const TextStyle(
                              fontSize: 13,
                              color: PanelStyle.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: '刷新一言',
                      onPressed: quote.loading ? null : _refreshQuote,
                      icon: const Icon(Icons.refresh_rounded, size: 22),
                    ),
                    IconButton(
                      tooltip: '搜索任务',
                      onPressed: _search,
                      icon: const Icon(Icons.search_rounded, size: 25),
                    ),
                    PopupMenuButton<String>(
                      tooltip: '更多',
                      icon: const Icon(Icons.more_horiz_rounded, size: 27),
                      onSelected:
                          (value) =>
                              value == 'trash' ? _openTrash() : _showQuote(),
                      itemBuilder:
                          (_) => const [
                            PopupMenuItem(value: 'trash', child: Text('回收站')),
                            PopupMenuItem(value: 'quote', child: Text('每日一言')),
                          ],
                    ),
                  ],
                ),
                if (quote.text != null)
                  Padding(
                    padding: const EdgeInsets.only(right: 10, bottom: 4),
                    child: InkWell(
                      onTap: _showQuote,
                      child: Text(
                        quote.text!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.45,
                          color: PanelStyle.muted,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
      ),
    );
  }

  Widget _toolbar(int active, CompletionHistory history, DateTime now) {
    final done = history.countToday(now);
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 8, 8, 6),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Wrap(
            spacing: 18,
            children: [_tab(false, '进行中 $active'), _tab(true, '已完成 $done')],
          ),
          if (_showDone)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_historyDate != null)
                  IconButton(
                    tooltip: '显示全部日期',
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: () => setState(() => _historyDate = null),
                  ),
                IconButton(
                  tooltip: '选择完成日期',
                  icon: Icon(
                    Icons.calendar_month_outlined,
                    size: 22,
                    color: _historyDate == null ? null : PanelStyle.mint,
                  ),
                  onPressed:
                      history.byDay.keys.any((d) => d != null)
                          ? () => _pickHistoryDate(history)
                          : null,
                ),
              ],
            )
          else
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                PopupMenuButton<TaskOrder>(
                  tooltip: '排序方式',
                  initialValue: _order,
                  onSelected: (value) => setState(() => _order = value),
                  icon: Icon(switch (_order) {
                    TaskOrder.deadline => Icons.sort_rounded,
                    TaskOrder.priority => Icons.flag_outlined,
                    TaskOrder.manual => Icons.drag_indicator_rounded,
                  }),
                  itemBuilder:
                      (_) => [
                        for (final order in TaskOrder.values)
                          PopupMenuItem(value: order, child: Text(order.title)),
                      ],
                ),
                IconButton(
                  tooltip: _grid ? '切换到列表' : '切换到网格',
                  icon: Icon(
                    _grid
                        ? Icons.view_agenda_outlined
                        : Icons.grid_view_rounded,
                    size: 21,
                  ),
                  onPressed: () => setState(() => _grid = !_grid),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _tab(bool done, String text) {
    final selected = done == _showDone;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap:
            () => setState(() {
              _showDone = done;
              _historyDate = null;
            }),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 13),
          child: Text(
            text,
            style: TextStyle(
              color: selected ? PanelStyle.text : PanelStyle.muted,
              fontSize: 16,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }

  Widget _empty(bool hasDone) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _historyDate != null
                ? '这一天没有完成记录'
                : _showDone
                ? '还没有完成的任务'
                : hasDone
                ? '任务已全部完成'
                : '还没有任务',
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          if (_historyDate != null)
            TextButton(
              onPressed: () => setState(() => _historyDate = null),
              child: const Text('查看全部记录'),
            )
          else
            Text(
              _showDone ? '点任务右侧的圆圈即可完成' : '点「新任务」开始倒计时',
              style: const TextStyle(color: PanelStyle.muted),
            ),
        ],
      ),
    ),
  );
}
