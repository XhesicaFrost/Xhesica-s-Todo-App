import 'package:flutter/material.dart';
import 'repeat_schedule.dart';

enum Priority {
  importantUrgent, // 重要且紧急
  importantNotUrgent, // 重要不紧急
  notImportantUrgent, // 不重要紧急
  notImportantNotUrgent, // 不重要不紧急
}

extension PriorityExtension on Priority {
  String get displayName {
    switch (this) {
      case Priority.importantUrgent:
        return '重要且紧急';
      case Priority.importantNotUrgent:
        return '重要不紧急';
      case Priority.notImportantUrgent:
        return '不重要紧急';
      case Priority.notImportantNotUrgent:
        return '不重要不紧急';
    }
  }

  String get shortName {
    switch (this) {
      case Priority.importantUrgent:
        return '重急';
      case Priority.importantNotUrgent:
        return '重缓';
      case Priority.notImportantUrgent:
        return '急';
      case Priority.notImportantNotUrgent:
        return '缓';
    }
  }

  Color get color {
    switch (this) {
      case Priority.importantUrgent:
        return Colors.red; // 红色 - 最高优先级
      case Priority.importantNotUrgent:
        return Colors.orange; // 橙色 - 重要但不急
      case Priority.notImportantUrgent:
        return Colors.yellow.shade700; // 黄色 - 紧急但不重要
      case Priority.notImportantNotUrgent:
        return Colors.green; // 绿色 - 最低优先级
    }
  }

  IconData get icon {
    switch (this) {
      case Priority.importantUrgent:
        return Icons.priority_high;
      case Priority.importantNotUrgent:
        return Icons.star;
      case Priority.notImportantUrgent:
        return Icons.schedule;
      case Priority.notImportantNotUrgent:
        return Icons.low_priority;
    }
  }
}

class Todo {
  String title;
  String description;
  DateTime dateTime;
  final DateTime createdAt;
  final RepeatSchedule? repeat;
  DateTime? cycleStartedAt;
  bool isDone;
  bool pinned;
  int? manualOrder;
  Color? color;
  Priority priority; // 新增优先级字段
  DateTime? deletedAt; // 软删除时间

  Todo({
    required this.title,
    required this.description,
    required this.dateTime,
    DateTime? createdAt,
    this.repeat,
    this.cycleStartedAt,
    this.isDone = false,
    this.pinned = false,
    this.manualOrder,
    this.color,
    this.priority = Priority.notImportantNotUrgent, // 默认为最低优先级
    this.deletedAt,
  }) : createdAt = createdAt ?? DateTime.now();

  static const int trashRetentionDays = 7;

  bool get isDeleted => deletedAt != null;

  /// Keep one record per series. Jump straight to the current cycle after
  /// time away, without generating missed tasks or modifying the trash.
  bool refreshRepeat(DateTime now) {
    final schedule = repeat;
    if (schedule == null ||
        isDeleted ||
        !dateTime.isBefore(DateTime(now.year, now.month, now.day))) {
      return false;
    }
    dateTime = schedule.onOrAfterDay(now);
    cycleStartedAt = schedule.cycleStart(dateTime);
    isDone = false;
    return true;
  }

  bool get isExpiredInTrash {
    if (deletedAt == null) return false;
    final now = DateTime.now();
    return now.isAfter(
      deletedAt!.add(const Duration(days: trashRetentionDays)),
    );
  }

  Todo copyWith({
    String? title,
    String? description,
    DateTime? dateTime,
    bool? isDone,
    Color? color,
    Priority? priority,
    DateTime? deletedAt,
  }) {
    return Todo(
      createdAt: createdAt,
      repeat: repeat,
      pinned: pinned,
      manualOrder: manualOrder,
      cycleStartedAt: cycleStartedAt,
      title: title ?? this.title,
      description: description ?? this.description,
      dateTime: dateTime ?? this.dateTime,
      isDone: isDone ?? this.isDone,
      color: color ?? this.color,
      priority: priority ?? this.priority,
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }

  // 转换为 JSON
  Map<String, dynamic> toJson() {
    return {
      'createdAt': createdAt.toIso8601String(),
      if (repeat != null) 'repeat': repeat!.toJson(),
      if (cycleStartedAt != null)
        'cycleStartedAt': cycleStartedAt!.toIso8601String(),
      if (pinned) 'pinned': true,
      if (manualOrder != null) 'manualOrder': manualOrder,
      'title': title,
      'description': description,
      'dateTime': dateTime.toIso8601String(),
      'isDone': isDone,
      'color': color?.toARGB32(), // 保存颜色值，可为null
      'priority': priority.index, // 保存枚举索引
      'deletedAt': deletedAt?.toIso8601String(),
    };
  }

  // 从 JSON 创建实例
  factory Todo.fromJson(Map<String, dynamic> json) {
    return Todo(
      createdAt: DateTime.tryParse(json['createdAt'] ?? ''),
      repeat:
          json['repeat'] == null
              ? null
              : RepeatSchedule.fromJson(json['repeat']),
      cycleStartedAt: DateTime.tryParse(json['cycleStartedAt'] ?? ''),
      pinned: json['pinned'] == true,
      manualOrder: json['manualOrder'] as int?,
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      dateTime: DateTime.parse(json['dateTime']),
      isDone: json['isDone'] ?? false,
      color: json['color'] != null ? Color(json['color']) : null,
      priority:
          json['priority'] != null
              ? Priority.values[json['priority']]
              : Priority.notImportantNotUrgent,
      deletedAt:
          json['deletedAt'] != null && json['deletedAt'].toString().isNotEmpty
              ? DateTime.parse(json['deletedAt'])
              : null,
    );
  }
}
