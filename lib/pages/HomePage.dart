import 'package:google_fonts/google_fonts.dart';
import 'dart:convert';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/material.dart';
import 'package:TimeKeeperLK/localization/app_localizations.dart';
import 'package:TimeKeeperLK/widgets/app_sidebar.dart';
import 'package:TimeKeeperLK/widgets/dashboard_content.dart';
import 'package:TimeKeeperLK/constants.dart';
import 'package:TimeKeeperLK/pages/AddBusPage.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _checkedVersion = false;
  
  // Logout and dialog functionality moved to sidebar

  @override
  void initState() {
    super.initState();
    // Defer version check until first frame to ensure context is mounted
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAppVersion(context);
    });
  }

  Future<String?> _fetchLatestVersionFromServer() async {
    try {
      final response = await http.get(
        Uri.parse('$importurl/get-app-version'),
      );
      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
    } catch (e) {
      // Silent fail
    }
    return null;
  }

  Future<void> _checkAppVersion(BuildContext context) async {
    if (_checkedVersion) return; // avoid multiple dialogs on rebuilds
    _checkedVersion = true;
    final info = await PackageInfo.fromPlatform();
    final currentVersion = info.version.split('+').first;
    final latestVersion = await _fetchLatestVersionFromServer();
    if (latestVersion != null && _isOutdated(currentVersion, latestVersion)) {
      _showUpdateDialog(context);
    }
  }

  bool _isOutdated(String current, String latest) {
    List<int> cur = _normalizeVersion(current);
    List<int> lat = _normalizeVersion(latest);
    for (int i = 0; i < 3; i++) {
      if (cur[i] < lat[i]) return true;
      if (cur[i] > lat[i]) return false;
    }
    return false;
  }

  List<int> _normalizeVersion(String version) {
    final nums = version.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    while (nums.length < 3) nums.add(0);
    return nums.sublist(0, 3);
  }

  void _showUpdateDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Update Available'),
        content: const Text('Please update the app to the latest version.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Later'),
          ),
          TextButton(
            onPressed: () => launchUrl(Uri.parse(
                "https://play.google.com/store/apps/details?id=com.newgenideas.timekeeper")),
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isEnglish = Localizations.localeOf(context).languageCode == 'en';
    final appLocalizations = AppLocalizations.of(context)!;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: const Color(0xFFF8FAFC),
      drawer: const AppSidebar(),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF1A365D),
                Color(0xFF2D5A87),
                Color(0xFF3182CE),
              ],
            ),
          ),
        ),
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu, color: Colors.white),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        title: Column(
          children: [
            Text(
              appLocalizations.translate('app_title') ?? 'TimeKeeper LK',
              style: GoogleFonts.akshar(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                letterSpacing: -0.5,
              ),
            ),
            Text(
              isEnglish ? 'Bus Time Management' : 'බස් වේලා කළමනාකරණය',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Colors.white.withOpacity(0.85),
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      ),
      body: const DashboardContent(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AddBusPage()),
          );
        },
        backgroundColor: const Color(0xFF1A365D),
        icon: const Icon(Icons.add_road_rounded, color: Colors.white),
        label: Text(
          isEnglish ? 'New Bus' : 'නව බස් රථය',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}