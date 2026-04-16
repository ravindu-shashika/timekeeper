import 'package:TimeKeeperLK/constants.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:TimeKeeperLK/models/stop.dart';
import 'dart:convert';
import 'package:logger/logger.dart';

class ManageStopsPage extends StatefulWidget {
  const ManageStopsPage({super.key});

  @override
  _ManageStopsPageState createState() => _ManageStopsPageState();
}

class _ManageStopsPageState extends State<ManageStopsPage> {
  List<Stop> stops = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStops();
  }

  Future<void> _loadStops() async {
    setState(() => isLoading = true);
    try {
      final response = await http.get(Uri.parse('$importurl/get-all-stops'));
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          stops = data.map((j) => Stop.fromJson(j)).toList();
          isLoading = false;
        });
      }
    } catch (e) {
      Logger().e("Error loading stops: $e");
      setState(() => isLoading = false);
    }
  }

  Future<void> _deleteStop(int id) async {
    try {
      final response = await http.post(Uri.parse('$importurl/delete-stop/$id'));
      if (response.statusCode == 200) {
        _loadStops();
      }
    } catch (e) {
      Logger().e("Error deleting stop: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isEn = Localizations.localeOf(context).languageCode == 'en';

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(isEn ? "Manage Stops" : "නැවතුම් කළමනාකරණය"),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadStops,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: stops.length,
                itemBuilder: (context, index) {
                  final s = stops[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      title: Text(isEn ? s.name : (s.nameSi ?? s.name)),
                      subtitle: Text(s.city ?? ""),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _deleteStop(s.id),
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}
