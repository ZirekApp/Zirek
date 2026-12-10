enum TaskPriority { low, medium, high }

/// Represents a homework task or deadline (personal or synced from a Class Group).
class TaskItem {
  final String id;
  final String title;
  final String subject;
  final String description;
  final DateTime dueDate;
  final TaskPriority priority;
  final bool isCompleted;
  final String? groupId;
  final String? groupName;
  final DateTime createdAt;

  const TaskItem({
    required this.id,
    required this.title,
    required this.subject,
    this.description = '',
    required this.dueDate,
    this.priority = TaskPriority.medium,
    this.isCompleted = false,
    this.groupId,
    this.groupName,
    required this.createdAt,
  });

  bool get isFromGroup => groupId != null && groupId!.isNotEmpty;

  bool get isOverdue => !isCompleted && dueDate.isBefore(DateTime.now());

  TaskItem copyWith({
    String? id,
    String? title,
    String? subject,
    String? description,
    DateTime? dueDate,
    TaskPriority? priority,
    bool? isCompleted,
    String? groupId,
    String? groupName,
    DateTime? createdAt,
  }) {
    return TaskItem(
      id: id ?? this.id,
      title: title ?? this.title,
      subject: subject ?? this.subject,
      description: description ?? this.description,
      dueDate: dueDate ?? this.dueDate,
      priority: priority ?? this.priority,
      isCompleted: isCompleted ?? this.isCompleted,
      groupId: groupId ?? this.groupId,
      groupName: groupName ?? this.groupName,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'subject': subject,
        'description': description,
        'dueDate': dueDate.toIso8601String(),
        'priority': priority.name,
        'isCompleted': isCompleted,
        'groupId': groupId,
        'groupName': groupName,
        'createdAt': createdAt.toIso8601String(),
      };

  factory TaskItem.fromJson(Map<String, dynamic> json) => TaskItem(
        id: json['id'] as String,
        title: json['title'] as String,
        subject: (json['subject'] as String?) ?? '',
        description: (json['description'] as String?) ?? '',
        dueDate: DateTime.parse(json['dueDate'] as String),
        priority: TaskPriority.values.firstWhere(
          (p) => p.name == json['priority'],
          orElse: () => TaskPriority.medium,
        ),
        isCompleted: (json['isCompleted'] as bool?) ?? false,
        groupId: json['groupId'] as String?,
        groupName: json['groupName'] as String?,
        createdAt: json['createdAt'] != null
            ? DateTime.parse(json['createdAt'] as String)
            : DateTime.now(),
      );
}
