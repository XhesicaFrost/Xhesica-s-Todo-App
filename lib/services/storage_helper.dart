import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../models/todo.dart';

class StorageHelper {
  static Future<File> _getLocalFile() async {
    final directory = await getApplicationDocumentsDirectory();
    return File('${directory.path}/todo_list.json');
  }

  // Serialize quick successive changes and never truncate the existing file
  // until the entire new snapshot has been written.
  static Future<void> _pending = Future.value();

  static Future<void> saveTodoList(List<Todo> todos) {
    final data = jsonEncode(
      todos.where((todo) => !todo.isExpiredInTrash).toList(),
    );
    final write = _pending.then((_) async {
      final file = await _getLocalFile();
      final temp = File('${file.path}.tmp');
      await temp.writeAsString(data, flush: true);
      await temp.rename(file.path);
    });
    _pending = write.catchError((Object _) {});
    return write;
  }

  static Future<List<Todo>> loadTodoList() async {
    await _pending;
    final file = await _getLocalFile();
    if (!await file.exists()) return [];
    final jsonData = await file.readAsString();
    if (jsonData.trim().isEmpty) return [];
    final data = jsonDecode(jsonData) as List;
    final todos =
        data.map((item) => Todo.fromJson(item)).toList()
          ..removeWhere((todo) => todo.isExpiredInTrash);
    // Older versions did not record creation dates. Persist the first-open
    // baseline once so reopening the app cannot refill a task's bar.
    if (todos.length != data.length ||
        data.any((item) => item['createdAt'] == null)) {
      await saveTodoList(todos);
    }
    return todos;
  }
}
