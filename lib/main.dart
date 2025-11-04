import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert'; // Cần thiết cho jsonEncode và jsonDecode

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Todo App',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        brightness: Brightness.dark, // Thêm giao diện tối cho đẹp hơn
        scaffoldBackgroundColor: const Color(0xFF1A1A1A),
        appBarTheme: const AppBarTheme(
          color: Color(0xFF2C2C2C),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: Colors.blue,
        ),
      ),
      home: const TodoScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

// ---------------------------------
// 1. MODEL CHO TASK
// ---------------------------------
class Task {
  String id;
  String title;
  bool isDone;

  Task({required this.id, required this.title, this.isDone = false});

  // Chuyển đổi Task -> Map (để encode thành JSON)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'isDone': isDone,
    };
  }

  // Chuyển đổi Map (đã decode từ JSON) -> Task
  factory Task.fromJson(Map<String, dynamic> json) {
    return Task(
      id: json['id'],
      title: json['title'],
      isDone: json['isDone'],
    );
  }
}

// ---------------------------------
// 2. MÀN HÌNH CHÍNH (STATEFULWIDGET)
// ---------------------------------
class TodoScreen extends StatefulWidget {
  const TodoScreen({super.key});

  @override
  State<TodoScreen> createState() => _TodoScreenState();
}

class _TodoScreenState extends State<TodoScreen> {
  // ---------------------------------
  // 3. STATE (TRẠNG THÁI) CỦA ỨNG DỤNG
  // ---------------------------------
  final List<Task> _tasks = [];
  final TextEditingController _taskController = TextEditingController();

  // ---------------------------------
  // 4. CHỨC NĂNG LƯU TRỮ (PERSISTENCE)
  // ---------------------------------

  @override
  void initState() {
    super.initState();
    // Tải các task đã lưu ngay khi app mở
    _loadTasks();
  }

  // HÀM LƯU TASKS (Async)
  Future<void> _saveTasks() async {
    final prefs = await SharedPreferences.getInstance();
    // Chuyển đổi List<Task> -> List<Map<String, dynamic>>
    final List<Map<String, dynamic>> tasksJson =
        _tasks.map((task) => task.toJson()).toList();
    // Encode List<Map> -> String
    final String tasksString = jsonEncode(tasksJson);
    // Lưu chuỗi vào shared_preferences
    await prefs.setString('tasks', tasksString);
  }

  // HÀM TẢI TASKS (Async)
  Future<void> _loadTasks() async {
    final prefs = await SharedPreferences.getInstance();
    // Lấy chuỗi JSON từ shared_preferences
    final String? tasksString = prefs.getString('tasks');

    if (tasksString != null) {
      // Decode String -> List<dynamic>
      final List<dynamic> tasksJson = jsonDecode(tasksString);

      setState(() {
        // Chuyển đổi List<dynamic> -> List<Task>
        _tasks.clear();
        _tasks.addAll(
            tasksJson.map((json) => Task.fromJson(json as Map<String, dynamic>)));
      });
    }
  }

  // ---------------------------------
  // 5. CÁC HÀM XỬ LÝ LOGIC (setState)
  // ---------------------------------

  // Thêm task mới
  void _addTask() {
    final String title = _taskController.text;
    if (title.isNotEmpty) {
      // Dùng setState() để cập nhật UI
      setState(() {
        _tasks.add(
          Task(
            id: DateTime.now().millisecondsSinceEpoch.toString(), // ID duy nhất
            title: title,
          ),
        );
      });
      _saveTasks(); // Lưu lại sau khi thêm
      _taskController.clear(); // Xóa text field
    }
  }

  // Đánh dấu hoàn thành
  void _toggleTask(Task task) {
    setState(() {
      task.isDone = !task.isDone;
    });
    _saveTasks(); // Lưu lại sau khi thay đổi
  }

  // Xóa task
  void _deleteTask(Task task) {
    setState(() {
      _tasks.remove(task);
    });
    _saveTasks(); // Lưu lại sau khi xóa
  }

  // Hiển thị hộp thoại thêm task
  void _showAddTaskDialog() {
    _taskController.clear();
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('New Task'),
          content: TextField(
            controller: _taskController,
            autofocus: true,
            decoration: const InputDecoration(labelText: 'Task name'),
            onSubmitted: (_) { // Cho phép submit bằng phím Enter
               _addTask();
               Navigator.pop(context);
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                _addTask();
                Navigator.pop(context);
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );
  }

  // ---------------------------------
  // 6. HÀM BUILD (GIAO DIỆN)
  // ---------------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My To-Do List'),
      ),
      body: Column(
        children: [
          Expanded(
            // Hiển thị thông báo nếu danh sách rỗng
            child: _tasks.isEmpty
                ? const Center(
                    child: Text(
                      'No tasks yet. Add one!',
                      style: TextStyle(fontSize: 18, color: Colors.grey),
                    ),
                  )
                // Yêu cầu kỹ thuật: ListView.builder
                : ListView.builder(
                    itemCount: _tasks.length,
                    itemBuilder: (context, index) {
                      final task = _tasks[index];
                      
                      // Dùng Dismissible để trượt-để-xóa
                      return Dismissible(
                        key: Key(task.id), // Key là BẮT BUỘC
                        direction: DismissDirection.startToEnd,
                        onDismissed: (direction) {
                          _deleteTask(task);
                          // Hiển thị SnackBar thông báo
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('${task.title} deleted'),
                              backgroundColor: Colors.red,
                              duration: const Duration(seconds: 1),
                            ),
                          );
                        },
                        // Nền màu đỏ khi trượt
                        background: Container(
                          color: Colors.red,
                          alignment: Alignment.centerLeft,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child:
                              const Icon(Icons.delete, color: Colors.white),
                        ),
                        // ListTile là nội dung chính
                        child: ListTile(
                          title: Text(
                            task.title,
                            style: TextStyle(
                              decoration: task.isDone
                                  ? TextDecoration.lineThrough
                                  : TextDecoration.none,
                              color: task.isDone ? Colors.grey : Colors.white
                            ),
                          ),
                          leading: Checkbox(
                            value: task.isDone,
                            onChanged: (bool? value) {
                              _toggleTask(task);
                            },
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddTaskDialog,
        tooltip: 'Add Task',
        child: const Icon(Icons.add),
      ),
    );
  }
}