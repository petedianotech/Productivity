import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProductivityApp());
}

class ProductivityApp extends StatelessWidget {
  const ProductivityApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Productivity',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.grey[50],
      ),
      home: const HomeScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selectedIndex = 0;
  final notes = <NoteItem>[];
  final reminders = <ReminderItem>[];
  bool loaded = false;

  @override
  void initState() {
    super.initState();
    loadSavedData();
  }

  Future<void> loadSavedData() async {
    final prefs = await SharedPreferences.getInstance();
    final notesJson = prefs.getString('notes') ?? '[]';
    final remindersJson = prefs.getString('reminders') ?? '[]';
    final noteList = (jsonDecode(notesJson) as List<dynamic>)
        .map((item) => NoteItem.fromJson(item as Map<String, dynamic>))
        .toList();
    final reminderList = (jsonDecode(remindersJson) as List<dynamic>)
        .map((item) => ReminderItem.fromJson(item as Map<String, dynamic>))
        .toList();
    setState(() {
      notes
        ..clear()
        ..addAll(noteList);
      reminders
        ..clear()
        ..addAll(reminderList);
      loaded = true;
    });
  }

  Future<void> saveData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('notes', jsonEncode(notes.map((n) => n.toJson()).toList()));
    await prefs.setString('reminders', jsonEncode(reminders.map((r) => r.toJson()).toList()));
  }

  void addNote(String text) {
    if (text.trim().isEmpty) return;
    setState(() {
      notes.insert(0, NoteItem(text: text.trim(), createdAt: DateTime.now()));
    });
    saveData();
  }

  void deleteNoteAt(int index) {
    setState(() {
      notes.removeAt(index);
    });
    saveData();
  }

  void addReminder(String title, DateTime dateTime) {
    setState(() {
      reminders.insert(
        0,
        ReminderItem(title: title.trim(), dateTime: dateTime),
      );
    });
    saveData();
  }

  void deleteReminderAt(int index) {
    setState(() {
      reminders.removeAt(index);
    });
    saveData();
  }

  void openNewNoteDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        final controller = TextEditingController();
        return Padding(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 24,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Add a quick note', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: 'Write anything important...', 
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                ),
                autofocus: true,
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    addNote(controller.text);
                    Navigator.of(context).pop();
                  },
                  child: const Text('Save note'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> openNewReminderDialog() async {
    final titleController = TextEditingController();
    DateTime? selectedDate;
    TimeOfDay? selectedTime;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(builder: (context, setSheetState) {
          Future<void> pickDate() async {
            final today = DateTime.now();
            final picked = await showDatePicker(
              context: context,
              initialDate: today,
              firstDate: today,
              lastDate: today.add(const Duration(days: 365)),
            );
            if (picked != null) {
              setSheetState(() {
                selectedDate = picked;
              });
            }
          }

          Future<void> pickTime() async {
            final picked = await showTimePicker(
              context: context,
              initialTime: TimeOfDay.now(),
            );
            if (picked != null) {
              setSheetState(() {
                selectedTime = picked;
              });
            }
          }

          final dateText = selectedDate == null
              ? 'Choose date'
              : DateFormat.yMMMEd().format(selectedDate!);
          final timeText = selectedTime == null
              ? 'Choose time'
              : selectedTime!.format(context);

          return Padding(
            padding: EdgeInsets.only(
              left: 24,
              right: 24,
              top: 24,
              bottom: MediaQuery.of(context).viewInsets.bottom + 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Set a reminder', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                TextField(
                  controller: titleController,
                  decoration: InputDecoration(
                    hintText: 'Reminder title',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  autofocus: true,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: pickDate,
                        child: Text(dateText),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: pickTime,
                        child: Text(timeText),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: selectedDate != null && selectedTime != null && titleController.text.trim().isNotEmpty
                        ? () {
                            final dateTime = DateTime(
                              selectedDate!.year,
                              selectedDate!.month,
                              selectedDate!.day,
                              selectedTime!.hour,
                              selectedTime!.minute,
                            );
                            addReminder(titleController.text, dateTime);
                            Navigator.of(context).pop();
                          }
                        : null,
                    child: const Text('Save reminder'),
                  ),
                ),
              ],
            ),
          );
        });
      },
    );
  }

  Widget buildNotesContent() {
    if (!loaded) {
      return const Center(child: CircularProgressIndicator());
    }

    if (notes.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 32),
          child: Text(
            'Add your first note and keep your ideas, tasks, and reminders in one place.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16),
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: notes.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final note = notes[index];
        return Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          elevation: 2,
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            title: Text(note.text, style: const TextStyle(fontSize: 16, height: 1.4)),
            subtitle: Text('Saved ${DateFormat.yMMMd().add_jm().format(note.createdAt)}'),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () => deleteNoteAt(index),
              tooltip: 'Delete note',
            ),
          ),
        );
      },
    );
  }

  Widget buildRemindersContent() {
    if (!loaded) {
      return const Center(child: CircularProgressIndicator());
    }

    if (reminders.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 32),
          child: Text(
            'Create reminders for appointments, routines, or habits and never lose track of what matters.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16),
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: reminders.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final reminder = reminders[index];
        final isPast = reminder.dateTime.isBefore(DateTime.now());
        return Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          elevation: 2,
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            title: Text(reminder.title, style: const TextStyle(fontSize: 16, height: 1.4)),
            subtitle: Text(
              '${DateFormat.yMMMd().format(reminder.dateTime)} • ${DateFormat.jm().format(reminder.dateTime)}',
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => deleteReminderAt(index),
                  tooltip: 'Delete reminder',
                ),
                if (isPast)
                  const Text('Due', style: TextStyle(color: Colors.redAccent, fontSize: 12)),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final pageTitle = selectedIndex == 0 ? 'Notes' : 'Reminders';
    final pageContent = selectedIndex == 0 ? buildNotesContent() : buildRemindersContent();

    return Scaffold(
      appBar: AppBar(
        title: Text(pageTitle),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.indigo.shade900,
        scrolledUnderElevation: 4,
        surfaceTintColor: Colors.white,
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            decoration: BoxDecoration(
              color: Colors.indigo.shade50,
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Easy productivity for every day',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.indigo.shade900),
                ),
                const SizedBox(height: 8),
                Text(
                  selectedIndex == 0
                      ? 'Write notes, save ideas, and delete them when you are done.'
                      : 'Set reminders for important moments and stay on track.',
                  style: TextStyle(fontSize: 15, color: Colors.indigo.shade700),
                ),
              ],
            ),
          ),
          Expanded(child: pageContent),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: selectedIndex == 0 ? openNewNoteDialog : openNewReminderDialog,
        icon: Icon(selectedIndex == 0 ? Icons.note_add : Icons.alarm_add),
        label: Text(selectedIndex == 0 ? 'New note' : 'New reminder'),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) => setState(() => selectedIndex = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.note), label: 'Notes'),
          NavigationDestination(icon: Icon(Icons.notifications), label: 'Reminders'),
        ],
      ),
    );
  }
}

class NoteItem {
  final String text;
  final DateTime createdAt;

  NoteItem({required this.text, required this.createdAt});

  Map<String, dynamic> toJson() => {
        'text': text,
        'createdAt': createdAt.toIso8601String(),
      };

  factory NoteItem.fromJson(Map<String, dynamic> json) {
    return NoteItem(
      text: json['text'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}

class ReminderItem {
  final String title;
  final DateTime dateTime;

  ReminderItem({required this.title, required this.dateTime});

  Map<String, dynamic> toJson() => {
        'title': title,
        'dateTime': dateTime.toIso8601String(),
      };

  factory ReminderItem.fromJson(Map<String, dynamic> json) {
    return ReminderItem(
      title: json['title'] as String,
      dateTime: DateTime.parse(json['dateTime'] as String),
    );
  }
}
