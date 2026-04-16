import 'package:TimeKeeperLK/constants.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:TimeKeeperLK/models/busroute.dart';
import 'AddRouteModal.dart';
import 'dart:convert';
import 'package:logger/logger.dart';

class ManageRoutesPage extends StatefulWidget {
  const ManageRoutesPage({super.key});

  @override
  _ManageRoutesPageState createState() => _ManageRoutesPageState();
}

class _ManageRoutesPageState extends State<ManageRoutesPage> {
  List<BusRoute> routes = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRoutes();
  }

  Future<void> _loadRoutes() async {
    setState(() => isLoading = true);
    try {
      final response = await http.get(Uri.parse('$importurl/get-all-routes'));
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          routes = data.map((j) => BusRoute.fromJson(j)).toList();
          isLoading = false;
        });
      }
    } catch (e) {
      Logger().e("Error loading routes: $e");
      setState(() => isLoading = false);
    }
  }

  Future<void> _deleteRoute(int id) async {
    try {
      final response = await http.post(Uri.parse('$importurl/delete-route/$id'));
      if (response.statusCode == 200) {
        _loadRoutes();
      }
    } catch (e) {
      Logger().e("Error deleting route: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isEn = Localizations.localeOf(context).languageCode == 'en';

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(isEn ? "Manage Routes" : "මාර්ග කළමනාකරණය"),
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle, color: Color(0xFF1E293B)),
            onPressed: () async {
              final result = await showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (context) => const AddRouteModal(),
              );
              if (result == true) _loadRoutes();
            },
          )
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadRoutes,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: routes.length,
                itemBuilder: (context, index) {
                  final r = routes[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: ListTile(
                      title: Text("${r.routeNum}: ${r.fromCity} - ${r.toCity}", style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(isEn ? r.route : r.routeSinhala),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => _deleteRoute(r.id),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}
