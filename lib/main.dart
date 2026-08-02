import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

void main() => runApp(const SustainableApp());

class SustainableApp extends StatefulWidget {
  const SustainableApp({super.key});

  @override
  State<SustainableApp> createState() => _SustainableAppState();
}

class _SustainableAppState extends State<SustainableApp> {
  bool _isDarkMode = false;
  void _toggleTheme() => setState(() => _isDarkMode = !_isDarkMode);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: _isDarkMode ? ThemeData.dark() : ThemeData.light(),
      home: SustainableDashboard(onThemeToggle: _toggleTheme, isDarkMode: _isDarkMode),
    );
  }
}

class SustainableDashboard extends StatefulWidget {
  final VoidCallback onThemeToggle;
  final bool isDarkMode;
  const SustainableDashboard({super.key, required this.onThemeToggle, required this.isDarkMode});

  @override
  State<SustainableDashboard> createState() => _SustainableDashboardState();
}

class _SustainableDashboardState extends State<SustainableDashboard> {
  final TextEditingController _controller = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  
  final TextEditingController _userNameController = TextEditingController();
  final TextEditingController _userIdController = TextEditingController();
  
  List<Map<String, dynamic>> _history = [];
  final List<String> _categories = ['Transport', 'Food', 'Energy', 'Shopping'];
  String _selectedCategory = 'Transport';
  String _searchQuery = "";
  final double _goal = 50.0;

  Map<String, double> _thresholds = {
    'Transport': 15.0,
    'Food': 10.0,
    'Energy': 20.0,
    'Shopping': 12.0,
  };

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      final String? savedHistory = prefs.getString('carbon_history');
      if (savedHistory != null) {
        _history = List<Map<String, dynamic>>.from(json.decode(savedHistory));
      }
      final String? savedThresholds = prefs.getString('custom_thresholds');
      if (savedThresholds != null) {
        Map<String, dynamic> decoded = json.decode(savedThresholds);
        _thresholds = decoded.map((key, value) => MapEntry(key, value.toDouble()));
      }
      _userNameController.text = prefs.getString('user_name') ?? "";
      _userIdController.text = prefs.getString('user_id') ?? "";
    });
  }

  Future<void> _saveToStorage() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('carbon_history', json.encode(_history));
    await prefs.setString('custom_thresholds', json.encode(_thresholds));
    await prefs.setString('user_name', _userNameController.text);
    await prefs.setString('user_id', _userIdController.text);
  }

  double get _totalFootprint => _history.fold(0, (sum, item) => sum + item['value']);
  double get _progress => (_totalFootprint / _goal).clamp(0.0, 1.0);
  bool get _isGreenWarrior => _history.isNotEmpty && _totalFootprint <= 20.0;

  Map<String, dynamic>? _getTriggeredViolation() {
    if (_history.isEmpty) return null;
    final latest = _history.first;
    double limit = _thresholds[latest['category']] ?? 10.0;
    if (latest['value'] >= limit) return latest;
    return null;
  }

  void _saveData() {
    if (_formKey.currentState!.validate()) {
      double val = double.parse(_controller.text);
      setState(() {
        _history.insert(0, {
          'id': DateTime.now().millisecondsSinceEpoch.toString(),
          'value': val,
          'category': _selectedCategory,
          'timestamp': DateTime.now().toIso8601String()
        });
      });
      _saveToStorage();
      _controller.clear();
      FocusScope.of(context).unfocus();
    }
  }

  void _deleteWithUndo(Map<String, dynamic> item, int index) {
    setState(() => _history.removeAt(index));
    _saveToStorage();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Entry deleted'),
        action: SnackBarAction(label: 'UNDO', onPressed: () {
          setState(() => _history.insert(index, item));
          _saveToStorage();
        }),
      ),
    );
  }

  void _showSettings() {
    Map<String, TextEditingController> thresholdControllers = {
      for (var cat in _categories) cat: TextEditingController(text: _thresholds[cat].toString())
    };
    showDialog(context: context, builder: (context) => AlertDialog(
      title: const Text("Settings & Identity"),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text("User Identity", style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          TextField(controller: _userNameController, decoration: const InputDecoration(labelText: 'Name', border: OutlineInputBorder())),
          const SizedBox(height: 10),
          TextField(controller: _userIdController, decoration: const InputDecoration(labelText: 'Identity ID', border: OutlineInputBorder())),
          const Divider(height: 30),
          const Text("Category Limits (kg)", style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          ..._categories.map((c) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: TextField(
              controller: thresholdControllers[c], 
              keyboardType: TextInputType.number, 
              decoration: InputDecoration(labelText: c, border: const OutlineInputBorder()),
            ),
          )).toList(),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
        ElevatedButton(onPressed: () {
          setState(() {
            for (var c in _categories) {
              _thresholds[c] = double.tryParse(thresholdControllers[c]!.text) ?? _thresholds[c]!;
            }
          });
          _saveToStorage();
          Navigator.pop(context);
        }, child: const Text("Save All")),
      ],
    ));
  }

  Future<void> _generatePdf() async {
    final pdf = pw.Document();
    final String reportDate = DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now());
    
    pdf.addPage(pw.Page(build: (pw.Context context) => pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text("Sustainable Manager: Impact Report", style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
        pw.Divider(),
        pw.SizedBox(height: 10),
        pw.Text("Report Details:", style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        pw.Text("Name: ${_userNameController.text.isEmpty ? 'N/A' : _userNameController.text}"),
        pw.Text("Identity ID: ${_userIdController.text.isEmpty ? 'N/A' : _userIdController.text}"),
        pw.Text("Generation Date: $reportDate"),
        pw.SizedBox(height: 20),
        pw.TableHelper.fromTextArray(
          headers: ['Entry ID', 'Category', 'Amount (kg)', 'Timestamp'],
          data: _history.map((i) => [
            i['id'].toString().substring(i['id'].toString().length - 4),
            i['category'],
            "${i['value']}",
            DateFormat('MMM d, h:mm a').format(DateTime.parse(i['timestamp']))
          ]).toList(),
        ),
        pw.SizedBox(height: 20),
        pw.Text("Total Impact: ${_totalFootprint.toStringAsFixed(2)} kg"),
        if (_isGreenWarrior) ...[
          pw.SizedBox(height: 20),
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(color: PdfColors.green50, border: pw.Border.all(color: PdfColors.green)),
            child: pw.Text("ACHIEVEMENT: GREEN WARRIOR BADGE EARNED", style: pw.TextStyle(color: PdfColors.green, fontWeight: pw.FontWeight.bold))
          ),
        ]
      ]
    )));
    await Printing.layoutPdf(onLayout: (format) async => pdf.save());
  }

  @override
  Widget build(BuildContext context) {
    final violation = _getTriggeredViolation();
    final filteredHistory = _history.where((item) {
      final query = _searchQuery.toLowerCase();
      return item['category'].toString().toLowerCase().contains(query) || 
             DateFormat('MMM d').format(DateTime.parse(item['timestamp'])).toLowerCase().contains(query);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.eco, color: Colors.white),
            SizedBox(width: 8),
            Text('Sustainable Manager', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
          ],
        ),
        backgroundColor: widget.isDarkMode ? Colors.grey[900] : Colors.green[800],
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(icon: const Icon(Icons.picture_as_pdf), onPressed: _generatePdf),
          IconButton(icon: const Icon(Icons.settings), onPressed: _showSettings),
          IconButton(icon: const Icon(Icons.delete_sweep), onPressed: () {
            setState(() => _history.clear());
            _saveToStorage();
          }),
          IconButton(icon: Icon(widget.isDarkMode ? Icons.light_mode : Icons.dark_mode), onPressed: widget.onThemeToggle),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              SizedBox(height: 140, child: PieChart(PieChartData(sections: _categories.map((c) {
                double val = _history.where((i) => i['category'] == c).fold(0, (s, i) => s + i['value']);
                return PieChartSectionData(
                  color: _getCategoryColor(c), 
                  value: val == 0 ? 0.01 : val, 
                  radius: 40,
                  showTitle: val > 0,
                  title: '${val.toInt()}',
                  titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white)
                );
              }).toList(), centerSpaceRadius: 30))),

              const SizedBox(height: 20),
              
              if (_isGreenWarrior)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(color: Colors.green[100], borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.green)),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.verified, color: Colors.green, size: 16),
                    SizedBox(width: 5),
                    Text('Green Warrior Badge Active', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 12)),
                  ]),
                ),

              LinearProgressIndicator(value: _progress, minHeight: 12, backgroundColor: Colors.grey[300], valueColor: AlwaysStoppedAnimation<Color>(_progress > 0.8 ? Colors.red : Colors.green)),
              const SizedBox(height: 10),
              Text('Daily Impact: ${_totalFootprint.toStringAsFixed(1)} / $_goal kg'),

              if (violation != null) ...[
                const SizedBox(height: 20),
                Card(color: Colors.red[50], shape: RoundedRectangleBorder(side: const BorderSide(color: Colors.red), borderRadius: BorderRadius.circular(8)),
                child: Padding(padding: const EdgeInsets.all(12.0), child: Text("Mitigation Tip: High ${violation['category']} recorded. Consider sustainable alternatives.", style: const TextStyle(color: Colors.red)))),
              ],

              const Divider(height: 40),
              DropdownButtonFormField<String>(
                value: _selectedCategory,
                items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                onChanged: (v) => setState(() => _selectedCategory = v!),
                decoration: const InputDecoration(labelText: 'Category', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              
              TextFormField(
                controller: _controller,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'CO2 Amount (kg)', border: OutlineInputBorder(), prefixIcon: Icon(Icons.add_chart)),
                validator: (value) {
                  if (value == null || value.isEmpty) return 'Please enter a value';
                  if (double.tryParse(value) == null) return 'Please enter a valid number';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              ElevatedButton(onPressed: _saveData, style: ElevatedButton.styleFrom(backgroundColor: Colors.green[700], minimumSize: const Size.fromHeight(50)), child: const Text('Save Entry', style: TextStyle(color: Colors.white))),

              const SizedBox(height: 30),
              TextField(decoration: const InputDecoration(labelText: 'Search History', prefixIcon: Icon(Icons.search)), onChanged: (v) => setState(() => _searchQuery = v)),
              const SizedBox(height: 10),
              
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: filteredHistory.length,
                itemBuilder: (context, index) {
                  final item = filteredHistory[index];
                  String dId = item['id'].toString();
                  dId = dId.length > 4 ? dId.substring(dId.length - 4) : dId;
                  return Card(
                    child: ListTile(
                      leading: Icon(_getCategoryIcon(item['category']), color: _getCategoryColor(item['category'])),
                      title: Text('${item['value']} kg (#$dId)'),
                      subtitle: Text(DateFormat('MMM d, h:mm a').format(DateTime.parse(item['timestamp']))),
                      trailing: IconButton(icon: const Icon(Icons.delete_outline, color: Colors.red), onPressed: () => _deleteWithUndo(item, _history.indexOf(item))),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _getCategoryIcon(String c) {
    if (c == 'Transport') return Icons.directions_car;
    if (c == 'Food') return Icons.restaurant;
    if (c == 'Energy') return Icons.bolt;
    return Icons.shopping_bag;
  }

  Color _getCategoryColor(String c) {
    if (c == 'Transport') return Colors.blue;
    if (c == 'Food') return Colors.orange;
    if (c == 'Energy') return Colors.yellow[700]!;
    return Colors.purple;
  }
}