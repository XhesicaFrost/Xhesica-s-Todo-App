import 'package:flutter/material.dart';
import '../models/todo.dart';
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
    this.load = StorageHelper.loadTodoList,
    this.save = StorageHelper.saveTodoList,
  });
  final Future<List<Todo>> Function() load;
  final Future<void> Function(List<Todo>) save;
  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  List<Todo> _todos = [];
  bool _loading = true;
  bool _failed = false;
  bool _showDone = false;
  bool _byPriority = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final todos = await widget.load();
      if (!mounted) return;
      setState(() {
        _todos = todos;
        _loading = _failed = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  Future<void> _change(VoidCallback update) async {
    setState(update);
    try {
      await widget.save(_todos);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('保存失败，修改暂时只保留在当前页面'),
          action: SnackBarAction(label: '重试', onPressed: () => _change(() {})),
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
        } else {
          _todos[_todos.indexOf(todo)] = result;
        }
      });
    }
  }

  Future<void> _trash(Todo todo) async {
    await _change(() => todo.deletedAt = DateTime.now());
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('已移入回收站'),
        action: SnackBarAction(label: '撤销', onPressed: () => _restore(todo)),
      ),
    );
  }

  Future<void> _toggle(Todo todo) => _change(() => todo.isDone = !todo.isDone);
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

  void _quote() {
    var quote = HitokotoService.fetchHitokoto();
    showDialog<void>(
      context: context,
      builder:
          (context) => StatefulBuilder(
            builder:
                (context, refresh) => AlertDialog(
                  title: const Text('每日一言'),
                  content: FutureBuilder<String>(
                    future: quote,
                    builder: (_, snapshot) => Text(snapshot.data ?? '正在加载…'),
                  ),
                  actions: [
                    TextButton(
                      onPressed:
                          () => refresh(
                            () => quote = HitokotoService.fetchHitokoto(),
                          ),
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
    final sorted = _showDone ? done : active;
    sorted.sort((a, b) {
      final priority = a.priority.index.compareTo(b.priority.index);
      if (_byPriority && priority != 0) return priority;
      return a.dateTime.compareTo(b.dateTime);
    });
    return Scaffold(
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: LiveClock(
              builder: (now) {
                final items =
                    _byPriority && !_showDone
                        ? [
                          ...sorted.where((t) => !t.dateTime.isAfter(now)),
                          ...sorted.where((t) => t.dateTime.isAfter(now)),
                        ]
                        : sorted;
                return CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: _header(now, active.length, done.length),
                    ),
                    if (items.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: _empty(done.isNotEmpty),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                        sliver: SliverList.builder(
                          itemCount: items.length,
                          itemBuilder: (context, index) {
                            final todo = items[index];
                            return Padding(
                              key: ObjectKey(todo),
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Dismissible(
                                key: ObjectKey(todo),
                                direction: DismissDirection.endToStart,
                                background: Container(
                                  decoration: BoxDecoration(
                                    color:
                                        Theme.of(
                                          context,
                                        ).colorScheme.errorContainer,
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                  alignment: Alignment.centerRight,
                                  padding: const EdgeInsets.all(20),
                                  child: const Icon(Icons.delete_outline),
                                ),
                                onDismissed: (_) => _trash(todo),
                                child: TaskCard(
                                  todo: todo,
                                  now: now,
                                  featured: index == 0 && !_showDone,
                                  onEdit: () => _edit(todo),
                                  onToggle: () => _toggle(todo),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: () => _edit(),
                icon: const Icon(Icons.add_rounded, size: 22),
                label: const Text(
                  '新任务',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(DateTime now, int active, int done) {
    final colors = Theme.of(context).colorScheme;
    final date = '${now.month}月${now.day}日  星期${'一二三四五六日'[now.weekday - 1]}';
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      date,
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.title,
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: '搜索任务',
                onPressed: _search,
                icon: const Icon(Icons.search_rounded, size: 27),
              ),
              PopupMenuButton<String>(
                tooltip: '更多',
                icon: const Icon(Icons.more_horiz_rounded, size: 28),
                onSelected:
                    (value) => value == 'trash' ? _openTrash() : _quote(),
                itemBuilder:
                    (_) => const [
                      PopupMenuItem(value: 'trash', child: Text('回收站')),
                      PopupMenuItem(value: 'quote', child: Text('每日一言')),
                    ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Wrap(
                spacing: 18,
                children: [_tab(false, '进行中 $active'), _tab(true, '已完成 $done')],
              ),
              PopupMenuButton<bool>(
                tooltip: '排序方式',
                initialValue: _byPriority,
                onSelected: (value) => setState(() => _byPriority = value),
                itemBuilder:
                    (_) => const [
                      PopupMenuItem(value: false, child: Text('截止时间')),
                      PopupMenuItem(value: true, child: Text('优先级')),
                    ],
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 13,
                    horizontal: 8,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.sort_rounded,
                        size: 18,
                        color: colors.onSurfaceVariant,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _byPriority ? '优先级' : '截止时间',
                        style: TextStyle(
                          color: colors.onSurfaceVariant,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _tab(bool done, String text) {
    final selected = _showDone == done;
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: () => setState(() => _showDone = done),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: selected ? colors.primary : Colors.transparent,
                width: 3,
              ),
            ),
          ),
          child: Text(
            text,
            style: TextStyle(
              color: selected ? colors.primary : colors.onSurfaceVariant,
              fontSize: 16,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  Widget _empty(bool hasDone) => Center(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 100),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _showDone
                ? '还没有完成的任务'
                : hasDone
                ? '任务已全部完成'
                : '还没有任务',
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          Text(
            _showDone ? '点任务右侧的圆圈即可完成' : '点「新任务」开始倒计时',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    ),
  );
}
