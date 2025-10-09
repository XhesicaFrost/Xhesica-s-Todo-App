import 'package:flutter/material.dart';
import '../models/todo.dart';

class TrashPage extends StatefulWidget {
  final List<Todo> trashedTodos;
  final Future<void> Function(Todo todo) onRestore;
  final Future<void> Function(Todo todo) onDeleteForever;

  const TrashPage({
    super.key,
    required this.trashedTodos,
    required this.onRestore,
    required this.onDeleteForever,
  });

  @override
  State<TrashPage> createState() => _TrashPageState();
}

class _TrashPageState extends State<TrashPage> {
  late List<Todo> _trashItems;
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    _trashItems = List<Todo>.from(widget.trashedTodos)..sort((a, b) {
      final aDeleted = a.deletedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bDeleted = b.deletedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bDeleted.compareTo(aDeleted);
    });
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        Navigator.pop(context, _changed);
        return false;
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('回收站'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context, _changed),
          ),
          actions: [
            if (_trashItems.isNotEmpty)
              IconButton(
                icon: const Icon(Icons.delete_sweep),
                tooltip: '清空回收站',
                onPressed: _confirmEmptyTrash,
              ),
          ],
        ),
        body: _trashItems.isEmpty ? _buildEmptyState() : _buildTrashList(),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.delete_outline, size: 64, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          Text(
            '回收站为空',
            style: TextStyle(fontSize: 18, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 8),
          Text(
            '删除的任务会在这里保留 7 天',
            style: TextStyle(color: Colors.grey.shade500),
          ),
        ],
      ),
    );
  }

  Widget _buildTrashList() {
    return ListView.builder(
      itemCount: _trashItems.length,
      itemBuilder: (context, index) {
        final todo = _trashItems[index];
        final deletedAt = todo.deletedAt ?? DateTime.now();
        final expiresAt = deletedAt.add(
          const Duration(days: Todo.trashRetentionDays),
        );
        final remaining = expiresAt.difference(DateTime.now());
        final remainingText =
            remaining.isNegative
                ? '即将被删除'
                : '将在 ${remaining.inDays >= 1 ? remaining.inDays : 0} 天后永久删除';

        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: ListTile(
            leading: const Icon(Icons.delete, color: Colors.redAccent),
            title: Text(
              todo.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '删除于 ${_formatDateTime(deletedAt)}',
                  style: const TextStyle(fontSize: 12),
                ),
                Text(
                  remainingText,
                  style: TextStyle(
                    fontSize: 12,
                    color: remaining.isNegative ? Colors.red : Colors.orange,
                  ),
                ),
              ],
            ),
            trailing: Wrap(
              spacing: 4,
              children: [
                IconButton(
                  icon: const Icon(Icons.restore),
                  tooltip: '恢复',
                  onPressed: () => _handleRestore(todo),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_forever),
                  color: Colors.red,
                  tooltip: '永久删除',
                  onPressed: () => _confirmDelete(todo),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _handleRestore(Todo todo) async {
    await widget.onRestore(todo);
    setState(() {
      _trashItems.remove(todo);
      _changed = true;
    });
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('已恢复 "${todo.title}"')));
  }

  Future<void> _confirmDelete(Todo todo) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('永久删除'),
            content: Text('确定要永久删除 "${todo.title}" 吗？该操作无法撤销。'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('取消'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('删除', style: TextStyle(color: Colors.red)),
              ),
            ],
          ),
    );

    if (shouldDelete == true) {
      await widget.onDeleteForever(todo);
      setState(() {
        _trashItems.remove(todo);
        _changed = true;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('已永久删除 "${todo.title}"')));
    }
  }

  Future<void> _confirmEmptyTrash() async {
    final shouldEmpty = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('清空回收站'),
            content: const Text('确定要永久删除回收站中的所有任务吗？'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('取消'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('清空', style: TextStyle(color: Colors.red)),
              ),
            ],
          ),
    );

    if (shouldEmpty == true) {
      final items = List<Todo>.from(_trashItems);
      for (final todo in items) {
        await widget.onDeleteForever(todo);
      }
      setState(() {
        _trashItems.clear();
        _changed = true;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('已清空回收站')));
    }
  }

  String _formatDateTime(DateTime dateTime) {
    final y = dateTime.year;
    final m = dateTime.month.toString().padLeft(2, '0');
    final d = dateTime.day.toString().padLeft(2, '0');
    final hh = dateTime.hour.toString().padLeft(2, '0');
    final mm = dateTime.minute.toString().padLeft(2, '0');
    return '$y-$m-$d $hh:$mm';
  }
}
