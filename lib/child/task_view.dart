import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/task.dart';
import '../services/session.dart';

class ChildTasksPage extends StatefulWidget {

  const ChildTasksPage({
    super.key,
  });

  @override
  State<ChildTasksPage> createState() =>
      _ChildTasksPageState();
}

class _ChildTasksPageState
    extends State<ChildTasksPage> {

  final supabase =
      Supabase.instance.client;

  List<Task> tasks = [];

  String childName = "";
  String childPic = "";

  @override
  void initState() {
    super.initState();
    loadChildData();
  }

  /// LOAD CHILD + TASKS
  Future<void> loadChildData() async {

    final childId =
        AppSession.childId;

    if (childId == null) return;

    try {

      /// FETCH CHILD INFO
      final childRes =
          await supabase
              .from('child')
              .select()
              .eq(
                'child_id',
                childId,
              )
              .single();

      /// FETCH TASKS
      final taskRes =
          await supabase
              .from('tasks')
              .select()
              .eq(
                'assigned_to_child',
                childId,
              );

      final fetchedTasks =
          taskRes
              .map<Task>(
                (task) =>
                    Task.fromMap(task),
              )
              .toList();

      setState(() {

        childName =
            childRes['child_name'] ?? "";

        childPic =
            childRes['child_pic'] ?? "";

        tasks = fetchedTasks;
      });

      /// AUTO RESET
      await resetRecurringTasks();

    } catch (e) {

      debugPrint(
        "Error loading child data: $e",
      );
    }
  }

  /// SHOULD SHOW TASK
  bool shouldShowTask(Task task) {

    final now = DateTime.now();

    final created =
        task.createdDate;

    if (created == null) {
      return true;
    }

    /// DAILY
    if (task.repeat == 'Daily') {

      return true;
    }

    /// WEEKLY
    if (task.repeat == 'Weekly') {

      return now.weekday ==
          created.weekday;
    }

    return true;
  }

  /// SHOULD RESET TASK
  bool shouldResetTask(Task task) {

    final now = DateTime.now();

    final completedAt =
        task.completedAt;

    if (completedAt == null) {
      return false;
    }

    /// ONLY COMPLETED TASKS
    if (task.status !=
        'completed') {

      return false;
    }

    /// DAILY RESET
    if (task.repeat == 'Daily') {

      return now
              .difference(
                completedAt,
              )
              .inHours >=
          24;
    }

    /// WEEKLY RESET
    if (task.repeat == 'Weekly') {

      return now
              .difference(
                completedAt,
              )
              .inDays >=
          7;
    }

    return false;
  }

  /// RESET RECURRING TASKS
  Future<void>
      resetRecurringTasks() async {

    for (final task in tasks) {

      if (shouldResetTask(task)) {

        /// UPDATE DATABASE
        await supabase
            .from('tasks')
            .update({

              'Task_status':
                  'pending',

              'completed_at':
                  null,
            })

            .eq(
              'Task_id',
              task.id,
            );

        /// UPDATE LOCAL TASK
        task.status = 'pending';
      }
    }

    setState(() {});
  }

  /// TOGGLE TASK
  void toggleTask(Task task) async {

    final newStatus =
        task.status == 'completed'
            ? 'pending'
            : 'completed';

    /// UPDATE DATABASE
    await supabase
        .from('tasks')
        .update({

          'Task_status':
              newStatus,

          'completed_at':

              newStatus ==
                      'completed'

                  ? DateTime.now()
                        .toIso8601String()

                  : null,
        })

        .eq(
          'Task_id',
          task.id,
        );

    /// UPDATE UI
    setState(() {

      tasks = tasks.map((t) {

        if (t.id == task.id) {

          return Task(

            id: t.id,

            title: t.title,

            status: newStatus,

            assignedTo:
                t.assignedTo,

            createdDate:
                t.createdDate,

            dueDate:
                t.dueDate,

            cashAmount:
                t.cashAmount,

            pointAmount:
                t.pointAmount,

            repeat:
                t.repeat,

            completedAt:

                newStatus ==
                        'completed'

                    ? DateTime.now()

                    : null,
          );
        }

        return t;

      }).toList();
    });

    /// REWARD POPUPS
    if (newStatus ==
        'completed') {

      /// POINTS POPUP
      if ((task.pointAmount ?? 0) >
          0) {

        await showDialog(

          context: context,

          builder: (context) {

            return AlertDialog(

              shape:
                  RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.circular(
                  20,
                ),
              ),

              title: const Text(
                "🎉 Great Job!",
              ),

              content: Text(
                "You earned ${task.pointAmount} points!",
                style:
                    const TextStyle(
                  fontSize: 18,
                ),
              ),

              actions: [

                TextButton(
                  onPressed: () {
                    Navigator.pop(
                      context,
                    );
                  },
                  child:
                      const Text(
                    "Yay!",
                  ),
                ),
              ],
            );
          },
        );
      }

      /// CASH POPUP
      if ((task.cashAmount ?? 0) >
          0) {

        await showDialog(

          context: context,

          builder: (context) {

            return AlertDialog(

              shape:
                  RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.circular(
                  20,
                ),
              ),

              title: const Text(
                "💰 Awesome!",
              ),

              content: Text(
                "You earned ${task.cashAmount} SAR!",
                style:
                    const TextStyle(
                  fontSize: 18,
                ),
              ),

              actions: [

                TextButton(
                  onPressed: () {
                    Navigator.pop(
                      context,
                    );
                  },
                  child:
                      const Text(
                    "Cool!",
                  ),
                ),
              ],
            );
          },
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {

    final completed = tasks

        .where(
          (t) =>
              t.status ==
                  'completed' &&
              shouldShowTask(t),
        )

        .toList();

    final pending = tasks

        .where(
          (t) =>
              t.status !=
                  'completed' &&
              shouldShowTask(t),
        )

        .toList();

    final progress =
        tasks.isEmpty

            ? 0.0

            : completed.length /
                tasks.length;

    return Scaffold(

      backgroundColor:
          const Color.fromARGB(
            255,
            209,
            231,
            243,
          ).withOpacity(0.90),

      body: SafeArea(

        child: Padding(

          padding:
              const EdgeInsets.all(
            16,
          ),

          child: Column(
            children: [

              /// TOP BAR
              Row(

                mainAxisAlignment:
                    MainAxisAlignment
                        .spaceBetween,

                children: [

                  /// LEFT SIDE
                  Row(
                    children: [

                      /// BACK BUTTON
                      GestureDetector(

                        onTap: () {
                          Navigator.pop(
                            context,
                          );
                        },

                        child: Container(

                          padding:
                              const EdgeInsets
                                  .all(8),

                          decoration:
                              BoxDecoration(

                            color: Colors.white
                                .withOpacity(
                              0.7,
                            ),

                            shape:
                                BoxShape.circle,
                          ),

                          child:
                              const Icon(
                            Icons.arrow_back,
                            size: 22,
                            color:
                                Colors.black,
                          ),
                        ),
                      ),

                      const SizedBox(
                        width: 12,
                      ),

                      /// GREETING
                      Text(

                        "Hi, $childName!",

                        style:
                            const TextStyle(
                          fontSize: 22,
                          fontWeight:
                              FontWeight
                                  .bold,
                        ),
                      ),
                    ],
                  ),

                  /// PROFILE IMAGE
                  CircleAvatar(

                    radius: 20,

                    backgroundImage:
                        childPic
                                .isNotEmpty
                            ? NetworkImage(
                                childPic,
                              )
                            : null,

                    child:
                        childPic.isEmpty

                            ? const Icon(
                                Icons
                                    .person,
                              )

                            : null,
                  ),
                ],
              ),

              const SizedBox(
                height: 20,
              ),

              /// PROGRESS TEXT
              Row(

                mainAxisAlignment:
                    MainAxisAlignment
                        .spaceBetween,

                children: [

                  const Text(
                    "Tasks Completed",
                  ),

                  Text(
                    "${completed.length} of ${tasks.length} tasks",
                  ),
                ],
              ),

              const SizedBox(
                height: 8,
              ),

              /// PROGRESS BAR
              Container(

                decoration:
                    BoxDecoration(

                  border: Border.all(
                    color:
                        const Color.fromARGB(
                      255,
                      63,
                      61,
                      61,
                    ),
                    width: 0.5,
                  ),

                  borderRadius:
                      BorderRadius.circular(
                    10,
                  ),
                ),

                child: ClipRRect(

                  borderRadius:
                      BorderRadius.circular(
                    10,
                  ),

                  child:
                      LinearProgressIndicator(

                    value: progress,

                    minHeight: 10,

                    backgroundColor:
                        const Color.fromARGB(
                      255,
                      237,
                      236,
                      236,
                    ),

                    valueColor:
                        const AlwaysStoppedAnimation(
                      Colors.yellow,
                    ),
                  ),
                ),
              ),

              const SizedBox(
                height: 20,
              ),

              /// TODO TITLE
              const Align(

                alignment:
                    Alignment.centerLeft,

                child: Text(

                  "To-Do",

                  style: TextStyle(
                    fontSize: 18,
                    fontWeight:
                        FontWeight.bold,
                  ),
                ),
              ),

              const SizedBox(
                height: 10,
              ),

              /// TASKS
              Expanded(

                child:
                    SingleChildScrollView(

                  child: Column(
                    children: [

                      /// PENDING TASKS
                      ...List.generate(
                        pending.length,
                        (index) {

                          final task =
                              pending[
                                  index];

                          final isRed =
                              index % 2 ==
                                  0;

                          return buildTaskCard(

                            task,

                            isRed

                                ? const Color.fromARGB(
                                    255,
                                    246,
                                    147,
                                    139,
                                  )

                                : const Color.fromARGB(
                                    255,
                                    247,
                                    238,
                                    158,
                                  ),

                            false,
                          );
                        },
                      ),

                      const SizedBox(
                        height: 20,
                      ),

                      /// DONE TITLE
                      const Align(

                        alignment:
                            Alignment
                                .centerLeft,

                        child: Text(

                          "All Done!",

                          style:
                              TextStyle(
                            fontSize:
                                18,
                            fontWeight:
                                FontWeight
                                    .bold,
                          ),
                        ),
                      ),

                      const SizedBox(
                        height: 10,
                      ),

                      /// COMPLETED TASKS
                      ...completed.map(
                        (task) {

                          return buildTaskCard(
                            task,
                            Colors.grey
                                .shade300,
                            true,
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildTaskCard(
    Task task,
    Color color,
    bool done,
  ) {

    return Container(

      margin:
          const EdgeInsets.symmetric(
        vertical: 6,
      ),

      padding:
          const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 14,
      ),

      decoration: BoxDecoration(

        color: color,

        borderRadius:
            BorderRadius.circular(
          12,
        ),
      ),

      child: Row(

        mainAxisAlignment:
            MainAxisAlignment
                .spaceBetween,

        children: [

          Expanded(

            child: Text(

              task.title,

              style:
                  const TextStyle(
                fontWeight:
                    FontWeight.w600,
              ),
            ),
          ),

          GestureDetector(

            onTap: () =>
                toggleTask(task),

            child: Container(

              width: 26,
              height: 26,

              decoration:
                  BoxDecoration(

                shape:
                    BoxShape.circle,

                color: done

                    ? Colors.green

                    : Colors.white
                        .withOpacity(
                        0.6,
                      ),

                border: Border.all(
                  color:
                      Colors.grey
                          .shade300,
                ),
              ),

              child: done

                  ? const Icon(
                      Icons.check,
                      size: 18,
                      color:
                          Colors.white,
                    )

                  : null,
            ),
          ),
        ],
      ),
    );
  }
}