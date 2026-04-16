import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:TimeKeeperLK/localization/app_localizations.dart';
import 'package:TimeKeeperLK/notifiers/language_notifier.dart';
import 'package:TimeKeeperLK/LoginPage.dart';
import 'package:TimeKeeperLK/pages/AddBusPage.dart';
import 'package:TimeKeeperLK/pages/AddBusTimePage.dart';
import 'package:TimeKeeperLK/pages/ViewBusesPage.dart';
import 'package:TimeKeeperLK/pages/ViewBusTimesPage.dart';
import 'package:TimeKeeperLK/pages/ProfilePage.dart';
import 'package:TimeKeeperLK/pages/SeatReservationPage.dart';
import 'package:TimeKeeperLK/pages/AddCancelTripPage.dart';
import 'package:TimeKeeperLK/pages/Dashboard.dart';
import 'package:TimeKeeperLK/pages/ManageRoutesPage.dart';
import 'package:TimeKeeperLK/pages/ManageStopsPage.dart';
import 'package:TimeKeeperLK/pages/ManageBannersPage.dart';

class AppSidebar extends StatelessWidget {
  const AppSidebar({super.key});

  Future<void> _showLogoutDialog(BuildContext context, bool isEnglish) async {
    return showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            isEnglish ? 'Confirm Logout' : 'ඉවත්වීම තහවුරු කරන්න',
            style: const TextStyle(
              color: Color(0xFF1A365D),
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            isEnglish
                ? 'Are you sure you want to logout?'
                : 'ඔබට ඉවත් වීමට අවශ්‍ය බව විශ්වාසද?',
            style: const TextStyle(
              color: Color(0xFF475569),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                isEnglish ? 'Cancel' : 'අවලංගු කරන්න',
                style: const TextStyle(
                  color: Color(0xFF64748B),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            TextButton(
              onPressed: () => _logout(context),
              child: Text(
                isEnglish ? 'Logout' : 'ඉවත්වන්න',
                style: const TextStyle(
                  color: Color(0xFFEF4444),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _logout(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('loggedIn', false);
    await prefs.remove('userId');
    await prefs.remove('userName');

    if (context.mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const LoginPage()),
        (route) => false,
      );
    }
  }

  void _navigateToPage(BuildContext context, Widget page) {
    Navigator.pop(context); // Close drawer
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => page),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isEnglish = Localizations.localeOf(context).languageCode == 'en';
    final appLocalizations = AppLocalizations.of(context)!;

    return Drawer(
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF1A365D),
              Color(0xFF2D5A87),
            ],
          ),
        ),
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF1A365D),
                    Color(0xFF3182CE),
                  ],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Image.asset(
                      'assets/nlogo.png',
                      height: 40,
                      width: 40,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    appLocalizations.translate('app_title') ?? 'TimeKeeper LK',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    isEnglish ? 'Bus Time Management' : 'බස් වේලා කළමනාකරණය',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),

            // Menu Items
            // _buildMenuItem(
            //   context,
            //   Icons.admin_panel_settings,
            //   isEnglish ? "Admin Panel" : "පරිපාලන පැනලය",
            //   () => _navigateToPage(context, const ServicesPage()),
            // ),
            _buildMenuItem(
              context,
              Icons.directions_bus,
              isEnglish ? "Add Bus" : "බස් එකක් එක් කරන්න",
              () => _navigateToPage(context, const AddBusPage()),
            ),
            _buildMenuItem(
              context,
              Icons.schedule,
              isEnglish ? "Add Bus Time" : "බස් වේලාවක් එක් කරන්න",
              () => _navigateToPage(context, const AddBusTimePage()),
            ),
            _buildMenuItem(
              context,
              Icons.list_alt,
              isEnglish ? "View Buses" : "බස් ලැයිස්තුව බලන්න",
              () => _navigateToPage(context, const ViewBusesPage()),
            ),
            _buildMenuItem(
              context,
              Icons.access_time,
              isEnglish ? "View Bus Times" : "බස් වේලාවන් බලන්න",
              () => _navigateToPage(context, const ViewBusTimesPage()),
            ),
            _buildMenuItem(
              context,
              Icons.event_seat,
              isEnglish ? "Seat Reservation" : "ආසන වෙන්කිරීම",
              () => _navigateToPage(context, const SeatReservationPage()),
            ),
            _buildMenuItem(
              context,
              Icons.cancel,
              isEnglish ? "Cancel Turn" : "ටර්න් අවලංගු කරන්න",
              () => _navigateToPage(context, const AddCancelTripPage()),
            ),
            _buildMenuItem(
              context,
              Icons.person,
              isEnglish ? "Profile" : "ගිණුම් තොරතුරු",
              () => _navigateToPage(context, const ProfilePage()),
            ),
            _buildMenuItem(
              context,
              Icons.route,
              isEnglish ? "Manage Routes" : "මාර්ග කළමනාකරණය",
              () => _navigateToPage(context, const ManageRoutesPage()),
            ),
            _buildMenuItem(
              context,
              Icons.place,
              isEnglish ? "Manage Stops" : "නැවතුම් කළමනාකරණය",
              () => _navigateToPage(context, const ManageStopsPage()),
            ),
            _buildMenuItem(
              context,
              Icons.ad_units,
              isEnglish ? "Manage Banners" : "බැනර් කළමනාකරණය",
              () => _navigateToPage(context, const ManageBannersPage()),
            ),
            _buildMenuItem(
              context,
              Icons.assignment,
              isEnglish ? "Manage Assignments" : "බස් වෙන්කිරීම්",
              () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Assignments coming soon!")));
              },
            ),
            _buildMenuItem(
              context,
              Icons.update,
              isEnglish ? "Bulk Update Times" : "කාලසටහන් යාවත්කාලීන",
              () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Bulk update coming soon!")));
              },
            ),

            const Divider(color: Colors.white30, thickness: 1, height: 30),

            // Language Toggle
            Consumer<LanguageNotifier>(
              builder: (context, languageNotifier, _) {
                return _buildMenuItem(
                  context,
                  Icons.language,
                  isEnglish ? "Language / භාෂාව" : "භාෂාව / Language",
                  () async {
                    Navigator.pop(context);
                    Locale currentLocale =
                        Provider.of<LanguageNotifier>(context, listen: false)
                            .locale;
                    Locale newLocale = (currentLocale.languageCode == 'en')
                        ? const Locale('si', '')
                        : const Locale('en', '');
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setString(
                        'selectedLanguage', newLocale.languageCode);
                    Provider.of<LanguageNotifier>(context, listen: false)
                        .changeLanguage(newLocale);
                  },
                );
              },
            ),

            // Logout
            _buildMenuItem(
              context,
              Icons.logout,
              isEnglish ? "Logout" : "ඉවත්වන්න",
              () => _showLogoutDialog(context, isEnglish),
              isDestructive: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem(
    BuildContext context,
    IconData icon,
    String title,
    VoidCallback onTap, {
    bool isDestructive = false,
  }) {
    return ListTile(
      leading: Icon(
        icon,
        color: isDestructive ? Colors.red[300] : Colors.white,
      ),
      title: Text(
        title,
        style: TextStyle(
          color: isDestructive ? Colors.red[300] : Colors.white,
          fontWeight: FontWeight.w500,
        ),
      ),
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
      hoverColor: Colors.white.withOpacity(0.1),
    );
  }
}
