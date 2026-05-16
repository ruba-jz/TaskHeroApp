import 'package:flutter/material.dart';
import 'package:taskhero/services/conn.dart';
import 'package:taskhero/services/session.dart';
import 'manage_children_page.dart';
import 'parent_chat_list_page.dart';
import 'manage_task_screen.dart';
import 'edit_profile_page.dart';
import 'help.dart';
import 'package:taskhero/services/chat/chatting_servise.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ParentProgressScreen extends StatefulWidget {
  const ParentProgressScreen({super.key});

  @override
  State<ParentProgressScreen> createState() => _ParentProgressScreenState();
}

class _ParentProgressScreenState extends State<ParentProgressScreen> {
  bool isMenuOpen = false;
  final ChatService _chatService = ChatService(); //added for message

  bool hasUnreadMessages = false;
  bool isLoading = true;

  String parentName = "";

  String parentPic = "";

  List<Map<String, dynamic>> childrenData = [];

  @override
  void initState() {
    super.initState();
    fetchChildrenAndTasks();
    listenForMessages();
  }

  /// FETCH DATA
  Future<void> fetchChildrenAndTasks() async {
    final parentId = AppSession.parentId;

    if (parentId == null) {
      return;
    }

    try {
      /// FETCH PARENT
      final parentResponse = await supabase
          .from('parent')
          .select('parent_name, parent_pic')
          .eq('parent_id', parentId);

      if (parentResponse.isNotEmpty && mounted) {
        setState(() {
          parentName = parentResponse[0]['parent_name'] ?? "";

          parentPic = parentResponse[0]['parent_pic'] ?? "";
        });
      }

      /// FETCH FAMILY
      final familyResponse = await supabase
          .from('Family')
          .select('child_id')
          .eq('parent_id', parentId);

      List<dynamic> familyList = familyResponse as List;

      /// UUID FIX
      List<String> childIds = familyList
          .map((e) => e['child_id'].toString())
          .toList();

      List<Map<String, dynamic>> tempChildren = [];

      for (String childId in childIds) {
        /// FETCH CHILD
        final childResponse = await supabase
            .from('child')
            .select('child_name')
            .eq('child_id', childId);

        if (childResponse.isEmpty) {
          continue;
        }

        /// FETCH TASKS
        final tasksResponse = await supabase
            .from('tasks')
            .select()
            .eq('assigned_to_child', childId)
            .eq('created_by_parent', parentId);

        tempChildren.add({
          "child_id": childId,

          "child_name": childResponse[0]['child_name'],

          "tasks": tasksResponse,
        });
      }

      if (mounted) {
        setState(() {
          childrenData = tempChildren;

          isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("ERROR: $e");

      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;

    double menuWidth = screenWidth * 0.65;

    return Scaffold(
      body: Stack(
        children: [
          /// MAIN CONTENT
          Container(
            color: const Color(0xFFA9CDE3),

            padding: const EdgeInsets.symmetric(horizontal: 20),

            child: SafeArea(
              child: Column(
                children: [
                  /// TOP BAR
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,

                    children: [
                      /// CHAT
                      Stack(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.chat_bubble_outline),

                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ParentChatListPage(),
                                ),
                              );
                            },
                          ),

                          if (hasUnreadMessages)
                            Positioned(
                              right: 10,
                              top: 10,
                              child: Container(
                                width: 10,
                                height: 10,
                                decoration: const BoxDecoration(
                                  color: Colors.red,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                        ],
                      ),

                      /// MENU
                      IconButton(
                        icon: const Icon(Icons.menu),

                        onPressed: () {
                          setState(() {
                            isMenuOpen = true;
                          });
                        },
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  /// TITLE
                  const Align(
                    alignment: Alignment.centerLeft,

                    child: Text(
                      "My children's progress",

                      style: TextStyle(
                        fontSize: 20,

                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  /// LOADING
                  if (isLoading)
                    const Expanded(
                      child: Center(child: CircularProgressIndicator()),
                    )
                  /// NO CHILDREN
                  else if (childrenData.isEmpty)
                    const Expanded(
                      child: Center(child: Text("No children found")),
                    )
                  /// CHILDREN LIST
                  else
                    Expanded(
                      child: ListView.builder(
                        itemCount: childrenData.length,

                        itemBuilder: (context, index) {
                          return buildChildSection(childrenData[index]);
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),

          /// SIDE MENU
          AnimatedPositioned(
            duration: const Duration(milliseconds: 300),

            right: isMenuOpen ? 0 : -menuWidth,

            top: 0,
            bottom: 0,

            width: menuWidth,

            child: _buildSideMenu(context),
          ),
        ],
      ),
    );
  }

  /// SIDE MENU
  Widget _buildSideMenu(BuildContext context) {
    return Container(
      color: const Color(0xFFE0B93B),

      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            /// CLOSE
            Align(
              alignment: Alignment.topRight,

              child: IconButton(
                icon: const Icon(Icons.close),

                onPressed: () {
                  setState(() {
                    isMenuOpen = false;
                  });
                },
              ),
            ),

            const SizedBox(height: 10),

            /// PARENT INFO
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),

              child: Row(
                children: [
                  CircleAvatar(
                    radius: 20,

                    backgroundColor: Colors.black,

                    backgroundImage: parentPic.isNotEmpty
                        ? NetworkImage(parentPic)
                        : null,

                    child: parentPic.isEmpty
                        ? const Icon(Icons.person, color: Colors.white)
                        : null,
                  ),

                  const SizedBox(width: 10),

                  Expanded(
                    child: Text(
                      parentName.isEmpty ? "Loading..." : parentName,

                      overflow: TextOverflow.ellipsis,

                      style: const TextStyle(
                        fontWeight: FontWeight.bold,

                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            const Divider(),

            buildMenuItem(
              context,
              "Task Management",
              ChildTasksPage(
                parentId: AppSession.parentId!,
                childId: '',
                childName: '',
              ),
            ),

            buildMenuItem(
              context,

              "Manage children's accounts",

              ManageChildrenPage(parentId: AppSession.parentId!),
            ),

            buildMenuItem(
              context,

              "Manage my profile",

              const EditProfilePage(),
            ),

            const Spacer(),

            const Divider(),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),

              child: InkWell(
                onTap: () {
                  Navigator.push(
                    context,

                    MaterialPageRoute(builder: (context) => const HelpPage()),
                  );
                },

                child: const Row(
                  children: [
                    Icon(Icons.help_outline),

                    SizedBox(width: 10),

                    Text("Help", style: TextStyle(fontWeight: FontWeight.w500)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// MENU ITEM
  Widget buildMenuItem(
    BuildContext context,

    String title,

    Widget? destination,
  ) {
    return InkWell(
      onTap: () {
        setState(() {
          isMenuOpen = false;
        });

        if (destination != null) {
          Navigator.push(
            context,

            MaterialPageRoute(builder: (_) => destination),
          ).then((_) {
            /// REFRESH DATA
            fetchChildrenAndTasks();
          });
        }
      },

      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            Text(
              title,

              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),

            const SizedBox(height: 8),

            const Divider(),
          ],
        ),
      ),
    );
  }

  void listenForMessages() {
    //for messaging
    FirebaseFirestore.instance
        .collectionGroup('messages')
        .where('receiverId', isEqualTo: AppSession.userId)
        .where('isRead', isEqualTo: false)
        .snapshots()
        .listen((snapshot) {
          if (mounted) {
            setState(() {
              hasUnreadMessages = snapshot.docs.isNotEmpty;
            });
          }
        });
  }

  /// CHILD SECTION
  Widget buildChildSection(Map<String, dynamic> child) {
    List tasks = child["tasks"];

    return Padding(
      padding: const EdgeInsets.only(bottom: 25),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          /// CHILD NAME
          Text(
            child["child_name"],

            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 10),

          /// TASKS
          SizedBox(
            height: 80,

            child: ListView.builder(
              scrollDirection: Axis.horizontal,

              itemCount: tasks.length < 4 ? 4 : tasks.length,

              itemBuilder: (context, index) {
                if (index >= tasks.length) {
                  return buildTaskBox("", false);
                }

                bool completed = tasks[index]["Task_status"] == "completed";

                return buildTaskBox(
                  tasks[index]["Task_title"] ?? "",

                  completed,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// TASK BOX
  Widget buildTaskBox(String title, bool completed) {
    return Container(
      width: 90,

      margin: const EdgeInsets.only(right: 10),

      padding: const EdgeInsets.all(8),

      decoration: BoxDecoration(
        color: completed ? Colors.lightGreen[300] : Colors.white,

        borderRadius: BorderRadius.circular(8),
      ),

      child: Center(
        child: Text(
          title,

          textAlign: TextAlign.center,

          style: const TextStyle(fontSize: 10),
        ),
      ),
    );
  }
}
