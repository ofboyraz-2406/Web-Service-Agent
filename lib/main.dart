import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
const String baseApiUrl = 'https://webservice-6o64.onrender.com/api';
void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true, 
        colorSchemeSeed: Colors.blueGrey,
        scaffoldBackgroundColor: const Color(0xFFF5F5F7),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Yönetim Paneli'), centerTitle: true),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildMainCard(
                context,
                'DEFINITIONS',
                'Servis yönetim ayarları', 
                Icons.settings_suggest,
                Colors.indigo,
                const ServiceListPage(),
              ),
              const SizedBox(height: 25),
              _buildMainCard(
                context,
                'SCHEDULES',
                'Zamanlama ayarları', 
                Icons.history_toggle_off,
                Colors.deepOrange,
                const ScheduleListPage(),
              ),
              const SizedBox(height: 25),
              _buildMainCard(
                context,
                'DATA',
                'Çekilen verileri görüntüle', 
                Icons.table_chart,
                Colors.teal,
                const TableListPage(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMainCard(BuildContext context, String title, String subtitle, IconData icon, Color color, Widget? page) {
    return InkWell(
      onTap: () {
        if (page != null) {
          Navigator.push(context, MaterialPageRoute(builder: (context) => page));
        }
      },
      child: Container(
        width: double.infinity,
        height: 180,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: color.withOpacity(0.15), blurRadius: 20, offset: const Offset(0, 10))]
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 60, color: color),
            const SizedBox(height: 12),
            Text(title, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color)),
            Text(subtitle, style: TextStyle(fontSize: 14, color: Colors.grey[600])),
          ],
        ),
      ),
    );
  }
}

class ServiceListPage extends StatefulWidget {
  const ServiceListPage({super.key});
  @override
  State<ServiceListPage> createState() => _ServiceListPageState();
}

class _ServiceListPageState extends State<ServiceListPage> {
  List services = [];
  bool loading = true;
  final String baseUrl = '$baseApiUrl/definitions';

  @override
  void initState() { super.initState(); fetch(); }

  Future<void> fetch() async {
    print("FETCH BAŞLADI: $baseUrl");
    try {
      final res = await http.get(Uri.parse(baseUrl));
      if (res.statusCode == 200) {
        setState(() { services = jsonDecode(res.body); loading = false; });
      }
    } catch (e) { 
      setState(() => loading = false); 
      print("HATA: $e"); }
  }

  Future<void> toggleService(int index, Map item) async {
    bool currentStatus = (item['isActive'] == 1);
    int newStatus = currentStatus ? 0 : 1;
    setState(() { services[index]['isActive'] = newStatus; });
    try {
      final res = await http.put(Uri.parse('$baseUrl/${item['id']}'), headers: {"Content-Type": "application/json"}, body: jsonEncode(item));
      if (res.statusCode != 200 && res.statusCode != 204) {
        setState(() { services[index]['isActive'] = currentStatus ? 1 : 0; });
        print("Hata kodu: ${res.statusCode}");
      }
    } catch (e) {
      setState(() { services[index]['isActive'] = currentStatus ? 1 : 0; });
      print("Bağlantı hatası: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Servis Yönetimi")),
      body: loading ? const Center(child: CircularProgressIndicator()) : ListView.builder(
        itemCount: services.length,
        padding: const EdgeInsets.all(12),
        itemBuilder: (context, i) {
          final s = services[i];
          bool isVisible = (s['isActive'] == 1 || s['IsActive'] == 1);
          return Card(
            color: isVisible ? Colors.white : Colors.grey[200], 
            child: ListTile(
              leading: Icon(Icons.settings_input_component, color: isVisible ? Colors.blue : Colors.grey),
              title: Text(s['name'] ?? ""),
              subtitle: Text(s['endpoint'] ?? ""),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit, color: Colors.orange),
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => DefinitionFormPage(data: s))).then((_) => fetch()),
                  ),
                  Switch(value: isVisible, activeColor: Colors.green, onChanged: (val) => toggleService(i, s)),
                ],
              ),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.indigo,
        child: const Icon(Icons.add, color: Colors.white),
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const DefinitionFormPage())).then((_) => fetch()),
      ),
    );
  }
}

class DefinitionFormPage extends StatefulWidget {
  final Map? data;
  const DefinitionFormPage({super.key, this.data});
  @override
  State<DefinitionFormPage> createState() => _DefinitionFormPageState();
}

class _DefinitionFormPageState extends State<DefinitionFormPage> {
  final controllers = List.generate(14, (_) => TextEditingController());
  final labels = ["Name", "Endpoint", "Service Type", "Method", "Table", "Main ID", "Res Area", "Pass To", "Pass Key", "Req Body", "Truncate", "ColumnMap", "ParseType", "AcceptType"];
  bool isUpdate = false;

  @override
  void initState() {
    super.initState();
    if (widget.data != null) {
      isUpdate = true;
      controllers[0].text = widget.data!['name'] ?? "";
      controllers[1].text = widget.data!['endpoint'] ?? "";
      controllers[2].text = widget.data!['serviceType'] ?? "";
      controllers[3].text = widget.data!['methodName'] ?? "";
      controllers[4].text = widget.data!['tableName'] ?? "";
      controllers[5].text = widget.data!['mainDefinitionId']?.toString() ?? "";
      controllers[6].text = widget.data!['responseArea'] ?? "";
      controllers[7].text = widget.data!['passTo'] ?? "";
      controllers[8].text = widget.data!['passKey'] ?? "";
      controllers[9].text = widget.data!['requestBody'] ?? "";
      controllers[10].text = widget.data!['truncateInsert']?.toString() ?? "0";
      controllers[11].text = widget.data!['columnMap'] ?? "";
      controllers[12].text = widget.data!['parseType'] ?? "";
      controllers[13].text = widget.data!['acceptType'] ?? "";
    }
  }

  Future<void> save() async {
    final body = jsonEncode({
      "name": controllers[0].text,
      "endpoint": controllers[1].text,
      "serviceType": controllers[2].text,
      "methodName": controllers[3].text,
      "tableName": controllers[4].text,
      "mainDefinitionId": int.tryParse(controllers[5].text),
      "responseArea": controllers[6].text,
      "passTo": controllers[7].text,
      "passKey": controllers[8].text,
      "requestBody": controllers[9].text,
      "truncateInsert": int.tryParse(controllers[10].text) ?? 0,
      "columnMap": controllers[11].text,
      "parseType": controllers[12].text,
      "acceptType": controllers[13].text,
    });
    final url = '$baseApiUrl/definitions${isUpdate ? "/${widget.data!['id']}" : ""}';
    final res = isUpdate ? await http.put(Uri.parse(url), headers: {"Content-Type": "application/json"}, body: body) : await http.post(Uri.parse(url), headers: {"Content-Type": "application/json"}, body: body);
    if (res.statusCode == 200) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(isUpdate ? 'Servis Düzenle' : 'Yeni Kayıt')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(children: [
          for (int i = 0; i < 14; i++) Padding(padding: const EdgeInsets.only(bottom: 12), child: TextField(controller: controllers[i], decoration: InputDecoration(labelText: labels[i], border: const OutlineInputBorder()))),
          const SizedBox(height: 20),
          ElevatedButton(onPressed: save, style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 55), backgroundColor: isUpdate ? Colors.orange : Colors.green), child: Text(isUpdate ? "GÜNCELLE" : "KAYDET", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white))),
        ]),
      ),
    );
  }
}

class ScheduleListPage extends StatefulWidget {
  const ScheduleListPage({super.key});
  @override
  State<ScheduleListPage> createState() => _ScheduleListPageState();
}

class _ScheduleListPageState extends State<ScheduleListPage> {
  List schedules = [];
  bool loading = true;
  final String schUrl = '$baseApiUrl/ScheduleManager';

  @override
  void initState() { super.initState(); fetch(); }

  Future<void> fetch() async {
    try {
      final res = await http.get(Uri.parse(schUrl));
      if (res.statusCode == 200) {
        setState(() { schedules = jsonDecode(res.body); loading = false; });
      }
    } catch (e) { setState(() => loading = false); }
  }

  Future<void> deleteSch(int id) async {
    final res = await http.delete(Uri.parse('$schUrl/$id'));
    if (res.statusCode == 200) {
      fetch();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Zamanlama Silindi")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Zamanlama Yönetimi")),
      body: loading ? const Center(child: CircularProgressIndicator()) : ListView.builder(
        itemCount: schedules.length,
        padding: const EdgeInsets.all(12),
        itemBuilder: (context, i) {
          final s = schedules[i];
          return Card(
            child: ListTile(
              leading: const Icon(Icons.timer, color: Colors.deepOrange),
              title: Text("Servis ID: ${s['definitionId']} - Periyot: ${s['scheduledPeriod']} ${s['periodType']}"),
              subtitle: Text("Saat Aralığı: ${s['startTime']} - ${s['endTime']}"),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit, color: Colors.orange),
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => ScheduleFormPage(data: s))).then((_) => fetch()),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () => deleteSch(s['id']),
                  ),
                ],
              ),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.deepOrange,
        child: const Icon(Icons.add, color: Colors.white),
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const ScheduleFormPage())).then((_) => fetch()),
      ),
    );
  }
}

class ScheduleFormPage extends StatefulWidget {
  final Map? data;
  const ScheduleFormPage({super.key, this.data});
  @override
  State<ScheduleFormPage> createState() => _ScheduleFormPageState();
}

class _ScheduleFormPageState extends State<ScheduleFormPage> {
  final controllers = List.generate(6, (_) => TextEditingController()); 
  final labels = [
    "Definition ID", 
    "Periyot Değeri (Sayı)", 
    "Periyot Tipi (DK/SA)", 
    "Başlangıç Saati (09:00)", 
    "Bitiş Saati (18:00)",
    "İlk Çalışma Zamanı (GG.AA.YYYY SA:DD:SN)" 
  ];
  bool isUpdate = false;

  @override
  void initState() {
    super.initState();
    if (widget.data != null) {
      isUpdate = true;
      controllers[0].text = widget.data!['definitionId'].toString();
      controllers[1].text = widget.data!['scheduledPeriod'].toString();
      controllers[2].text = widget.data!['periodType'] ?? "";
      controllers[3].text = widget.data!['startTime'] ?? "";
      controllers[4].text = widget.data!['endTime'] ?? "";
      controllers[5].text = widget.data!['scheduledTime'] ?? "";
    }
  }

  Future<void> save() async {
    final body = jsonEncode({
      "definitionId": int.tryParse(controllers[0].text),
      "scheduledPeriod": int.tryParse(controllers[1].text),
      "periodType": controllers[2].text,
      "startTime": controllers[3].text,
      "endTime": controllers[4].text,
      "scheduledTime": controllers[5].text,
      "isProcessing": 0
    });
    final url = '$baseApiUrl/ScheduleManager${isUpdate ? "/${widget.data!['id']}" : ""}';
    final res = isUpdate 
      ? await http.put(Uri.parse(url), headers: {"Content-Type": "application/json"}, body: body)
      : await http.post(Uri.parse(url), headers: {"Content-Type": "application/json"}, body: body);
    if (res.statusCode == 200) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(isUpdate ? 'Zamanlama Düzenle' : 'Yeni Zamanlama')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(children: [
          for (int i = 0; i < 6; i++) 
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextField(controller: controllers[i], decoration: InputDecoration(labelText: labels[i], border: const OutlineInputBorder())),
            ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: save, 
            style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 55), backgroundColor: Colors.deepOrange),
            child: Text(isUpdate ? "GÜNCELLE" : "KAYDET", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ]),
      ),
    );
  }
}

// ---- YENİ EKLENEN KISIMLAR ----

class TableListPage extends StatefulWidget {
  const TableListPage({super.key});
  @override
  State<TableListPage> createState() => _TableListPageState();
}

class _TableListPageState extends State<TableListPage> {
  List<String> tables = [];
  bool loading = true;

  @override
  void initState() { super.initState(); fetch(); }

  Future<void> fetch() async {
    try {
      final res = await http.get(Uri.parse('$baseApiUrl/Tables'));
      if (res.statusCode == 200) {
        setState(() { tables = List<String>.from(jsonDecode(res.body)); loading = false; });
      }
    } catch (e) { setState(() => loading = false); }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Veri Tabloları")),
      body: loading
        ? const Center(child: CircularProgressIndicator())
        : tables.isEmpty
          ? const Center(child: Text("Tablo bulunamadı"))
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: tables.length,
              itemBuilder: (context, i) {
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.table_rows, color: Colors.teal),
                    title: Text(tables[i]),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(context, MaterialPageRoute(
                      builder: (context) => TableDataPage(tableName: tables[i])
                    )),
                  ),
                );
              },
            ),
    );
  }
}

class TableDataPage extends StatefulWidget {
  final String tableName;
  const TableDataPage({super.key, required this.tableName});
  @override
  State<TableDataPage> createState() => _TableDataPageState();
}

class _TableDataPageState extends State<TableDataPage> {
  List<Map<String, dynamic>> rows = [];
  List<String> columns = [];
  bool loading = true;

  @override
  void initState() { super.initState(); fetch(); }

  Future<void> fetch() async {
    try {
      final res = await http.get(Uri.parse('$baseApiUrl/Tables/${widget.tableName}'));
      if (res.statusCode == 200) {
        final data = List<Map<String, dynamic>>.from(jsonDecode(res.body));
        setState(() {
          rows = data;
          columns = data.isNotEmpty ? data.first.keys.toList() : [];
          loading = false;
        });
      }
    } catch (e) { setState(() => loading = false); }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.tableName)),
      body: loading
        ? const Center(child: CircularProgressIndicator())
        : rows.isEmpty
          ? const Center(child: Text("Veri bulunamadı"))
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SingleChildScrollView(
                child: DataTable(
                  columns: columns.map((c) => DataColumn(label: Text(c, style: const TextStyle(fontWeight: FontWeight.bold)))).toList(),
                  rows: rows.map((row) => DataRow(
                    cells: columns.map((c) => DataCell(Text(row[c]?.toString() ?? ""))).toList()
                  )).toList(),
                ),
              ),
            ),
    );
  }
}