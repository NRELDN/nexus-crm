enum TaskPriority { low, normal, high, critical }

class TaskItem {
  const TaskItem({
    required this.id,
    required this.title,
    required this.project,
    required this.due,
    required this.done,
    required this.priority,
    required this.owner,
    this.ownerId = '',
  });

  final String id;
  final String title;
  final String project;
  final DateTime due;
  final bool done;
  final TaskPriority priority;
  final String owner;
  final String ownerId;

  bool get overdue => !done && due.isBefore(DateTime.now());

  TaskItem copyWith({bool? done, String? ownerId}) => TaskItem(
        id: id,
        title: title,
        project: project,
        due: due,
        done: done ?? this.done,
        priority: priority,
        owner: owner,
        ownerId: ownerId ?? this.ownerId,
      );

  factory TaskItem.fromJson(Map<String, dynamic> json) => TaskItem(
        id: json['id'] as String,
        title: json['title'] as String,
        project: json['project'] as String? ?? '',
        due: DateTime.tryParse(json['due'] as String? ?? '') ?? DateTime.now(),
        done: json['done'] as bool? ?? false,
        priority: TaskPriority.values.firstWhere(
          (TaskPriority p) => p.name == (json['priority'] as String? ?? 'normal'),
          orElse: () => TaskPriority.normal,
        ),
        owner: json['owner'] as String? ?? '',
        ownerId: json['owner_id']?.toString() ?? '',
      );
}
