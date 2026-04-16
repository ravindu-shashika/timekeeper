import 'package:TimeKeeperLK/constants.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:TimeKeeperLK/models/banner.dart';
import 'dart:convert';
import 'package:logger/logger.dart';

class ManageBannersPage extends StatefulWidget {
  const ManageBannersPage({super.key});

  @override
  _ManageBannersPageState createState() => _ManageBannersPageState();
}

class _ManageBannersPageState extends State<ManageBannersPage> {
  List<BannerModel> banners = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadBanners();
  }

  Future<void> _loadBanners() async {
    setState(() => isLoading = true);
    try {
      final response = await http.get(Uri.parse('$importurl/get-all-banners'));
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        setState(() {
          banners = data.map((j) => BannerModel.fromJson(j)).toList();
          isLoading = false;
        });
      }
    } catch (e) {
      Logger().e("Error loading banners: $e");
      setState(() => isLoading = false);
    }
  }

  Future<void> _deleteBanner(int id) async {
    try {
      final response = await http.post(Uri.parse('$importurl/delete-banner/$id'));
      if (response.statusCode == 200) {
        _loadBanners();
      }
    } catch (e) {
      Logger().e("Error deleting banner: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isEn = Localizations.localeOf(context).languageCode == 'en';

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(isEn ? "Manage Banners" : "බැනර් කළමනාකරණය"),
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle, color: Color(0xFF1E293B)),
            onPressed: () {
              // Show Add Modal (Future implementation)
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Add features in next turn")),
              );
            },
          )
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadBanners,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: banners.length,
                itemBuilder: (context, index) {
                  final b = banners[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(12),
                      leading: Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          color: Colors.grey[200],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: b.imagePath != null
                            ? Image.network(
                                b.imagePath!.startsWith('http') 
                                  ? b.imagePath! 
                                  : "$importurl/storage/${b.imagePath}",
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const Icon(Icons.image_not_supported),
                              )
                            : const Icon(Icons.image),
                      ),
                      title: Text(b.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(b.message ?? '', maxLines: 1, overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: _getTypeColor(b.type).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              b.type.toUpperCase(),
                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: _getTypeColor(b.type)),
                            ),
                          ),
                        ],
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit, color: Colors.blue),
                            onPressed: () {},
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => _deleteBanner(b.id),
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

  Color _getTypeColor(String type) {
    switch (type.toLowerCase()) {
      case 'promotion': return Colors.green;
      case 'update': return Colors.blue;
      case 'alert': return Colors.red;
      default: return Colors.orange;
    }
  }
}
