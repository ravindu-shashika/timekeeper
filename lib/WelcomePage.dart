import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:TimeKeeperLK/register_page.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  Future<void> _selectLanguage(BuildContext context, String language) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('selectedLanguage', language);
    // Navigate to the categories page after saving the language
    Navigator.pushReplacement(
      context,
      // MaterialPageRoute(builder: (context) => const CategoriesPage()),
      MaterialPageRoute(builder: (context) => const RegisterPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Select Language')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton(
              onPressed: () => _selectLanguage(context, 'si'),
              child: const Text('Sinhala'),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => _selectLanguage(context, 'en'),
              child: const Text('English'),
            ),
          ],
        ),
      ),
    );
  }
}