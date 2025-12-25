import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_event_calendar/flutter_event_calendar.dart';
import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const MyCal());
}

class MyCal extends StatelessWidget {
  const MyCal({super.key});

  @override
  Widget build(BuildContext context) {
    double topBarSize;
    double topIconSize;
    double entryTitleSize;
    double entryBodySize;
    if (kIsWeb) {
      topBarSize = 30.0;
      topIconSize = 36.0;
      entryTitleSize = 24;
      entryBodySize = 20;
    } else {
      topBarSize = 24.0;
      topIconSize = 30.0;
      entryTitleSize = 20;
      entryBodySize = 18;
    }

    TextStyle textStyleEntryTitle = TextStyle(
      fontSize: entryTitleSize,
      fontWeight: FontWeight.bold,
    );

    TextStyle textStyleEntryBody = TextStyle(
      fontSize: entryBodySize,
    );

    return MaterialApp(
      title: 'Penny Pocket Final Project',
      theme: ThemeData(
        textTheme: TextTheme(
          bodyLarge: textStyleEntryTitle,
          bodyMedium: textStyleEntryBody,
        ),
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.lightGreen),
        appBarTheme: AppBarTheme(
          backgroundColor: Colors.lightGreen,
          titleTextStyle: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: topBarSize,
            color: Color(0xFFF3F4E9),
          ),
          iconTheme: IconThemeData(
            size: topIconSize,
            color: Color(0xFFF3F4E9),
          ),
        ),

      ),
      home: const MyHomePage(title: 'Penny Pocket Final Project'),
    );
  }
}

class Entry {
  String title;
  double cost; /// in US$
  int month;
  int day;
  int year;
  String label;
  int recurrence; /// in  days
  Entry({required this.title, required this.cost, required this.month, required this.day, required this.year, required this.label, required this.recurrence});

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'cost': cost,
      'month': month,
      'day': day,
      'year': year,
      'label': label,
      'recurrence': recurrence,
    };
  }

  static Entry fromJson(Map<String, dynamic> json) {
    return Entry(
      title: json['title'],
      cost: json['cost'],
      month: json['month'],
      day: json['day'],
      year: json['year'],
      label: json['label'],
      recurrence: json['recurrence'],
    );
  }
}

List<Event> convertEntriesToEvents(List<Entry> entries, BuildContext context) {
  return entries.map((entry) {
    return Event(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: 4),
          Text(
            entry.title,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          SizedBox(height: 2),
          Text(
            entry.label,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          if (entry.recurrence > 0) ...[
            SizedBox(height: 2),
            Text("Recurring in ${entry.recurrence.toString()} days",
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
          SizedBox(height: 2),
          Text("\$${entry.cost.toString()}",
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          SizedBox(height: 8),
        ],
      ),
      dateTime: CalendarDateTime(
        year: entry.year,
        month: entry.month,
        day: entry.day,
        calendarType: CalendarType.GREGORIAN,
      ),
    );
  }).toList();
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});
  final String title;

  @override
  State<MyHomePage> createState() => _PennyPocket();
}

class _PennyPocket extends State<MyHomePage> {
  List<Entry> entries = [];
  int currentPageIndex = 0;
  String _sortCriterion = 'Title';
  String _selectedLabel = 'All';
  final ScrollController _scrollController = ScrollController();
  final ValueNotifier<CalendarDateTime> _visibleDayNotifier = ValueNotifier(CalendarDateTime(
    year: DateTime.now().year,
    month: DateTime.now().month,
    day: DateTime.now().day,
    calendarType: CalendarType.GREGORIAN,
  ));

  @override
  void initState() {
    super.initState();
    _loadEntries();
  }

  Future<File> _getLocalFile() async {
    final directory = await getApplicationDocumentsDirectory();
    final path = directory.path;
    return File('$path/PennyPocketEntries.json');
  }

  Future<void> _loadEntries() async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString('PennyPocketEntries');
      if (jsonString != null) {
        final List<dynamic> jsonList = jsonDecode(jsonString);
        setState(() {
          entries = jsonList.map((item) => Entry.fromJson(item)).toList();
        });
      }
    } else {
      final file = await _getLocalFile();
      if (file.existsSync()) {
        final contents = await file.readAsString();
        final List<dynamic> jsonList = jsonDecode(contents);
        setState(() {
          entries = jsonList.map((json) => Entry.fromJson(json)).toList();
        });
      }
    }
  }

  Future<void> _saveEntries() async {
    final jsonList = entries.map((entry) => entry.toJson()).toList();
    final jsonString = jsonEncode(jsonList);

    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('PennyPocketEntries', jsonString);
    } else {
      final file = await _getLocalFile();
      await file.writeAsString(jsonString);
    }
  }

  void _addEntry() async {
    Entry? newEntry = await showDialog<Entry>(
      context: context,
      builder: (context) {
        return AddEntryDialog();
      },
    );

    if (newEntry != null) {
      setState(() {
        entries.add(newEntry);
      });
      _saveEntries();
    }
  }

  void _deleteEntry(int index) {
    setState(() {
      entries.removeAt(index);
    });
    _saveEntries();
  }

  void _editEntry(int index) async {
    Entry currentEntry = entries[index];
    Entry? updatedEntry = await showDialog<Entry>(
      context: context,
      builder: (context) {
        return AddEntryDialog(entryToEdit: currentEntry);
      },
    );

    if (updatedEntry != null) {
      setState(() {
        entries[index] = updatedEntry;
      });
      _saveEntries();
    }
  }

  void _sortEntries() {
    setState(() {
      if (_sortCriterion == 'Label') {
        entries.sort((a, b) => a.label.compareTo(b.label));
      } else if (_sortCriterion == 'Cost') {
        entries.sort((a, b) => a.cost.compareTo(b.cost));
      } else if (_sortCriterion == 'Title') {
        entries.sort((a, b) => a.title.compareTo(b.title));
      }
      else if (_sortCriterion == 'Date') {
        entries.sort((a, b) {
          final dateA = DateTime(a.year, a.month, a.day);
          final dateB = DateTime(b.year, b.month, b.day);
          return dateA.compareTo(dateB);
        });
      }
    });
  }

  List<String> getLabels() {
    Set<String> labelsSet = {};
    for (var entry in entries) {
      labelsSet.add(entry.label);
    }
    return ['All', ...labelsSet];
  }

  List<Entry> _filteredEntries() {
    if (_selectedLabel == 'All') {
      return entries;
    }
    return entries.where((entry) => entry.label == _selectedLabel).toList();
  }

  @override
  Widget build(BuildContext context) {
    _sortEntries();
    return Scaffold(
      appBar: AppBar(
        flexibleSpace: Center(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.monetization_on_outlined,
                size: Theme.of(context).appBarTheme.iconTheme?.size,
                color: Theme.of(context).appBarTheme.iconTheme?.color),
              SizedBox(width: 8),
              Text('Penny Pocket',
                style: Theme.of(context).appBarTheme.titleTextStyle,),
            ],
          ),
        ),
        actions: [
          Theme(
            data: Theme.of(context).copyWith(
              canvasColor: Colors.lightGreen,
            ),
            child: PopupMenuButton<String>(
              icon: Icon(
                  Icons.format_list_numbered,
                  color: Colors.white,
              ),
              color: Colors.lightGreen,
              onSelected: (value) {
                setState(() {
                  _sortCriterion = value;
                });
                _sortEntries();
              },
              itemBuilder: (BuildContext context) {
                return {'Title', 'Label', 'Date', 'Cost'}.map((String choice) {
                  return PopupMenuItem<String>(
                    value: choice,
                    child: Text(
                      choice,
                      style: TextStyle(
                        color: Colors.white,
                      ),
                    ),
                  );
                }).toList();
              },
            ),
          ),
          Theme(
            data: Theme.of(context).copyWith(
              canvasColor: Colors.lightGreen,
            ),
            child: DropdownButton<String>(
              value: _selectedLabel,
              icon: Icon(
                Icons.filter_alt,
                color: Colors.white,
              ),
              onChanged: (String? newValue) {
                setState(() {
                  _selectedLabel = newValue!;
                });
              },
              items: getLabels().map<DropdownMenuItem<String>>((String label) {
                return DropdownMenuItem<String>(
                  value: label,
                  child:  Text(
                    label,
                    style: TextStyle(
                      color: Colors.white,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        onDestinationSelected: (int index) {
          setState(() {
            currentPageIndex = index;
          });
        },
        selectedIndex: currentPageIndex,
        destinations: const <Widget>[
          NavigationDestination(
            icon: Icon(Icons.format_list_bulleted),
            label: 'Entries',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month),
            label: 'Calendar',
          ),
        ],
      ),
      body: <Widget>[
        /// Entries Screen
        Padding(
          padding: EdgeInsets.all(8.0),
          child: Column(
            children: <Widget>[
              Expanded(
                child: ListView.builder(
                  itemCount: _filteredEntries().length,
                  itemBuilder: (context, index) {
                    final entry = _filteredEntries()[index];
                    return Dismissible(
                      key: Key(entry.title + entry.month.toString() + entry.day.toString() + entry.year.toString()),
                      direction: DismissDirection.endToStart,
                      onDismissed: (direction) {
                        _deleteEntry(index);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Entry deleted')),
                       );
                      },
                      child: Card(
                        margin: EdgeInsets.symmetric(vertical: 10, horizontal: 15),
                        child: ListTile(
                          title: Text(entry.title,
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                          subtitle: Text(
                            '${entry.label}\n${entry.month}-${entry.day}-${entry.year}${entry.recurrence > 0 ? '\nRecurring in ${entry.recurrence} days' : ''}\n\$${entry.cost.toString()}',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: Icon(Icons.edit),
                                onPressed: () {
                                  _editEntry(index);
                                },
                              ),
                              IconButton(
                                icon: Icon(Icons.delete, color: Colors.red),
                                onPressed: () {
                                  _deleteEntry(index);
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),

        /// Calendar Screen
        Padding(
          padding: EdgeInsets.all(20.0),
          child: Column (
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              ValueListenableBuilder<CalendarDateTime>(
                valueListenable: _visibleDayNotifier,
                builder: (context, visibleDay, _) {
                  final total = _filteredEntries()
                      .where((entry) => entry.month == visibleDay.month && entry.year == visibleDay.year).fold(0.0, (sum, entry) => sum + entry.cost);

                  return Text(
                  "Monthly Total: \$${total.toStringAsFixed(2)}",
                    style: Theme.of(context).textTheme.bodyLarge,
                  );
                },
              ),
              SizedBox(height: 10),
              Expanded(
                child: Scrollbar(
                  controller: _scrollController,
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    child: EventCalendar(
                      calendarType: CalendarType.GREGORIAN,
                      calendarLanguage: 'en',
                      dayOptions: DayOptions(
                        selectedBackgroundColor: Colors.lightGreen,
                        eventCounterColor: Colors.red,
                      ),
                      events: convertEntriesToEvents(_filteredEntries(), context),
                      onChangeDateTime: (date) {
                        _visibleDayNotifier.value = date;
                      },
                      onMonthChanged: (date) {
                        _visibleDayNotifier.value = date;
                      },
                      onYearChanged: (date) {
                        _visibleDayNotifier.value = date;
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ][currentPageIndex],
      floatingActionButton: currentPageIndex == 0
          ? FloatingActionButton(
        onPressed: _addEntry,
        tooltip: 'Add Entry',
        child: Icon(Icons.add),
      )
          : null,
    );
  }
}

class AddEntryDialog extends StatefulWidget {
  final Entry? entryToEdit;

  const AddEntryDialog({super.key, this.entryToEdit});

  @override
  AddEntryDialogState createState() => AddEntryDialogState();
}

class AddEntryDialogState extends State<AddEntryDialog> {
  final _titleController = TextEditingController();
  final _costController = TextEditingController();
  final _monthController = TextEditingController();
  final _dayController = TextEditingController();
  final _yearController = TextEditingController();
  final _labelController = TextEditingController();
  final _recurrenceController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.entryToEdit != null) {
      _titleController.text = widget.entryToEdit!.title;
      _costController.text = widget.entryToEdit!.cost.toString();
      _monthController.text = widget.entryToEdit!.month.toString();
      _dayController.text = widget.entryToEdit!.day.toString();
      _yearController.text = widget.entryToEdit!.year.toString();
      _labelController.text = widget.entryToEdit!.label;
      _recurrenceController.text = widget.entryToEdit!.recurrence.toString();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.entryToEdit == null ? "Add New Entry" : "Edit Entry"),
      content: SingleChildScrollView(
        child: Column(
          children: [
            TextField(
              controller: _titleController,
              decoration: InputDecoration(labelText: 'Title'),
            ),
            TextField(
              controller: _labelController,
              decoration: InputDecoration(labelText: 'Label'),
            ),
            TextField(
              controller: _costController,
              decoration: InputDecoration(labelText: 'Cost (\$)'),
              keyboardType: TextInputType.numberWithOptions(decimal: true),
            ),
            TextField(
              controller: _recurrenceController,
              decoration: InputDecoration(labelText: 'Recurrence (Days)'),
              keyboardType: TextInputType.number,
            ),
            TextField(
              controller: _monthController,
              decoration: InputDecoration(labelText: 'Month'),
              keyboardType: TextInputType.number,
            ),
            TextField(
              controller: _dayController,
              decoration: InputDecoration(labelText: 'Day'),
              keyboardType: TextInputType.number,
            ),
            TextField(
              controller: _yearController,
              decoration: InputDecoration(labelText: 'Year'),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
          },
          child: Text('Cancel'),
        ),
        TextButton(
          onPressed: () {
            DateTime now = DateTime.now();
            final title =  _titleController.text.trim().isEmpty ? "New Entry" : _titleController.text.trim();
            final label = _labelController.text.trim().isEmpty || _labelController.text.trim() == "All" ? "New Label" : _labelController.text.trim();
            final cost = double.tryParse(_costController.text.trim()) ?? 0.0;
            final limitedCost = double.parse(cost.toStringAsFixed(2));
            final month = int.tryParse(_monthController.text.trim()) ?? now.month;
            final day = int.tryParse(_dayController.text.trim()) ?? now.day;
            final year = int.tryParse(_yearController.text.trim()) ?? now.year;
            final recurrence = int.tryParse(_recurrenceController.text.trim()) ?? 0;

            final newEntry = Entry(
              title: title,
              cost: limitedCost,
              month: month,
              day: day,
              year: year,
              label: label,
              recurrence: recurrence,
            );

            Navigator.of(context).pop(newEntry);
          },
          child: Text(widget.entryToEdit == null ? 'Add' : 'Save'),
        ),
      ],
    );
  }
}