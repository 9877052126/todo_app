import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:table_calendar/table_calendar.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final TextEditingController _nameController = TextEditingController();
  final FocusNode _textFieldFocusNode = FocusNode();

  List<String> tasks = [];
  List<bool> checkboxes = [];

  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  @override
  void initState() {
    super.initState();
    fetchTasksFromFirestore();
  }

  Future<void> addItemToList() async {
    final taskName = _nameController.text.trim();
    if (taskName.isEmpty) return;

    await _firestore.collection("tasks").add({
      "name": taskName,
      "completed": false,
    });

    setState(() {
      tasks.add(taskName);
      checkboxes.add(false);
      _nameController.clear();
    });
  }

  Future<void> removeItem(int index) async {
    final taskName = tasks[index];
    final query = await _firestore
        .collection("tasks")
        .where("name", isEqualTo: taskName)
        .get();

    for (var doc in query.docs) {
      await doc.reference.delete();
    }

    setState(() {
      tasks.removeAt(index);
      checkboxes.removeAt(index);
    });
  }

  Future<void> fetchTasksFromFirestore() async {
    final query = await _firestore.collection("tasks").get();

    List<String> newTasks = [];
    List<bool> newStatuses = [];

    for (var doc in query.docs) {
      newTasks.add(doc["name"]);
      newStatuses.add(doc["completed"]);
    }

    setState(() {
      tasks = newTasks;
      checkboxes = newStatuses;
    });
  }

  Future<void> updateTaskCompletionStatus(int index, bool newValue) async {
    final taskName = tasks[index];
    final query = await _firestore
        .collection("tasks")
        .where("name", isEqualTo: taskName)
        .get();

    for (var doc in query.docs) {
      await doc.reference.update({"completed": newValue});
    }

    setState(() {
      checkboxes[index] = newValue;
    });
  }

  void clearTextField() {
    _nameController.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 136, 174, 239), // Pink AppBar
        title: SizedBox(height: 60, child: Image.asset('assets/rdp-2.png')),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            children: [
              // Calendar
              TableCalendar(
                firstDay: DateTime.utc(2000, 1, 1),
                lastDay: DateTime.utc(2100, 12, 31),
                focusedDay: _focusedDay,
                calendarFormat: CalendarFormat.month,
                selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                onDaySelected: (selectedDay, focusedDay) {
                  setState(() {
                    _selectedDay = selectedDay;
                    _focusedDay = focusedDay;
                  });
                },
                headerStyle: const HeaderStyle(
                  formatButtonVisible: false,
                  titleCentered: true,
                  titleTextStyle: TextStyle(color: Colors.yellow, fontSize: 20),
                  leftChevronIcon: Icon(Icons.chevron_left, color: Colors.yellow),
                  rightChevronIcon: Icon(Icons.chevron_right, color: Colors.yellow),
                ),
                calendarStyle: CalendarStyle(
                  todayDecoration: BoxDecoration(
                    color: Colors.yellow,
                    shape: BoxShape.circle,
                  ),
                  selectedDecoration: BoxDecoration(
                    color: const Color.fromARGB(255, 85, 164, 213),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Task List
              ListView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.all(4),
                itemCount: tasks.length,
                itemBuilder: (context, index) {
                  return Card(
                    color: Colors.red[50], // Light red background
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: ListTile(
                      leading: Icon(
                        checkboxes[index]
                            ? Icons.playlist_add_check_circle
                            : Icons.manage_history,
                        color: checkboxes[index] ? Colors.green : Colors.grey,
                      ),
                      title: Text(tasks[index]),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Checkbox(
                            value: checkboxes[index],
                            onChanged: (newValue) {
                              updateTaskCompletionStatus(index, newValue!);
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Color.fromRGBO(60, 55, 202, 1)),
                            onPressed: () => removeItem(index),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 20),

              // Input field
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _nameController,
                        focusNode: _textFieldFocusNode,
                        decoration: const InputDecoration(
                          labelText: "Enter task",
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: clearTextField,
                    ),
                  ],
                ),
              ),

              // Add button
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.yellow, // Yellow button
                    foregroundColor: Colors.black,
                  ),
                  onPressed: () {
                    addItemToList();
                    _textFieldFocusNode.unfocus();
                  },
                  child: const Text("Add To-Do Item"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
