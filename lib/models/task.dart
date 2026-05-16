class Task {

  final int id;

  final String title;

  String status;

  final String assignedTo;

  final DateTime? createdDate;

  final DateTime? dueDate;

  final int? cashAmount;

  final int? pointAmount;

  final String? repeat;

  final DateTime? completedAt;

  Task({

    required this.id,

    required this.title,

    required this.status,

    required this.assignedTo,

    this.createdDate,

    this.dueDate,

    this.cashAmount,

    this.pointAmount,

    this.repeat,

    this.completedAt,
  });

  factory Task.fromMap(
    Map<String, dynamic> map,
  ) {

    return Task(

      id: map['Task_id'],

      title:
          map['Task_title'] ?? "",

      status:
          map['Task_status'] ??
              "pending",

      assignedTo:
          map['assigned_to_child']
              .toString(),

      createdDate:
          map['created_date'] != null

              ? DateTime.parse(
                  map['created_date'],
                )

              : null,

      dueDate:
          map['due_date'] != null

              ? DateTime.parse(
                  map['due_date'],
                )

              : null,

      cashAmount:
          map['Cash_amount'],

      pointAmount:
          map['point_amount'],

      repeat:
          map['task_repeat'],

      completedAt:
          map['completed_at'] != null

              ? DateTime.parse(
                  map['completed_at'],
                )

              : null,
    );
  }
}