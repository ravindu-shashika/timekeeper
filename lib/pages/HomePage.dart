import 'package:country_flags/country_flags.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:TimeKeeperLK/pages/services_page.dart';
import 'package:flutter/material.dart';
import 'package:TimeKeeperLK/localization/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../LoginPage.dart';
import '../notifiers/language_notifier.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final pages = [
    const ServicesPage()
  ];
  int currentPageIndex = 0;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  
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

    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const LoginPage()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isEnglish = Localizations.localeOf(context).languageCode == 'en';
    final appLocalizations = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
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
        titleSpacing: 0,
        title: Row(
          children: [
            // Logo
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.18),
                borderRadius: BorderRadius.circular(10),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.asset(
                  'assets/nlogo.png',
                  height: 36,
                  width: 36,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(width: 14),
            // Title & Subtitle
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    appLocalizations.translate('app_title') ?? 'TimeKeeper LK',
                    style: GoogleFonts.akshar(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: -0.5,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    isEnglish ? 'Bus Time Management' : 'බස් වේලා කළමනාකරණය',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: Colors.white.withOpacity(0.85),
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          // Language Toggle Button
          Consumer<LanguageNotifier>(
            builder: (context, languageNotifier, _) {
              String buttonText = (languageNotifier.locale.languageCode == 'en') ? 'ENG' : 'සිං';
              String flagCode = (languageNotifier.locale.languageCode == 'en') ? 'GB' : 'LK';
              return Tooltip(
                message: isEnglish ? 'Switch Language' : 'භාෂාව වෙනස් කරන්න',
                child: Container(
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.13),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () async {
                        Locale currentLocale = Provider.of<LanguageNotifier>(context, listen: false).locale;
                        Locale newLocale = (currentLocale.languageCode == 'en')
                            ? const Locale('si', '')
                            : const Locale('en', '');
                        final prefs = await SharedPreferences.getInstance();
                        await prefs.setString('selectedLanguage', newLocale.languageCode);
                        Provider.of<LanguageNotifier>(context, listen: false).changeLanguage(newLocale);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [

                            Text(
                              buttonText,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          // Logout Button
          Tooltip(
            message: isEnglish ? 'Logout' : 'ඉවත්වන්න',
            child: Container(
              margin: const EdgeInsets.only(right: 12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.13),
                borderRadius: BorderRadius.circular(10),
              ),
              child: IconButton(
                onPressed: () {
                  _showLogoutDialog(context, isEnglish);
                },
                icon: const Icon(
                  Icons.logout,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Card(
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: const ServicesPage(),
          ),
        ),
      ),
    );
  }
}