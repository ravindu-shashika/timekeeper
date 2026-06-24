import 'package:TimeKeeperLK/pages/HomePage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:logger/logger.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:TimeKeeperLK/constants.dart';
import 'package:TimeKeeperLK/localization/app_localizations.dart';
import 'package:awesome_dialog/awesome_dialog.dart';
import 'register_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
  }

  Future<void> _loginUser() async {
    if (!_formKey.currentState!.validate()) return;

    // Add haptic feedback
    HapticFeedback.lightImpact();

    setState(() {
      _isLoading = true;
    });

    final String username = _usernameController.text;
    final String password = _passwordController.text;

    final url = Uri.parse("$importurl/user-login");

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'username': username,
          'password': password,
        }),
      );

      Logger().d("Login response: ${response.body}");

      if (response.statusCode == 200) {
        // Login successful
        SharedPreferences prefs = await SharedPreferences.getInstance();
        final data = jsonDecode(response.body);
        final user = data['user'];

        // Store user data
        await prefs.setString('userName', user['user_name'].toString());
        // Normalize user id to String for consistent reads
        await prefs.setString('userId', user['id'].toString());

        // Parse routes from the login response
        List<String> routeStr = [];
        try {
          final dynamic routeRaw = user['route_id'];
          if (routeRaw is String) {
            final parsed = jsonDecode(routeRaw);
            if (parsed is List) {
              routeStr = parsed.map((e) => e.toString()).toList();
            }
          } else if (routeRaw is List) {
            routeStr = routeRaw.map((e) => e.toString()).toList();
          }
        } catch (_) {
          // ignore malformed route list
        }

        // Save routes in SharedPreferences
        await prefs.setStringList('selectedRoutes', routeStr);
        await prefs.setBool('loggedIn', true);

        if (mounted) {
          AwesomeDialog(
            context: context,
            dialogType: DialogType.success,
            animType: AnimType.rightSlide,
            title:
                AppLocalizations.of(context)!.translate('success') ?? 'Success',
            desc: AppLocalizations.of(context)!.translate('login_successful') ??
                'Login successful',
            autoHide: const Duration(seconds: 2),
            autoDismiss: true,
            btnOkColor: Colors.green,
            btnOkOnPress: () {},
          ).show().then((_) {
            if (mounted) {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const HomePage()),
              );
            }
          });
        }
      } else {
        if (mounted) {
          final errorMessage =
              jsonDecode(response.body)['message'] ?? 'An error occurred';
          AwesomeDialog(
            context: context,
            dialogType: DialogType.error,
            animType: AnimType.rightSlide,
            title: AppLocalizations.of(context)!.translate('error') ?? 'Error',
            desc: errorMessage,
            btnOkOnPress: () {},
          ).show();
        }
      }
    } catch (e) {
      if (mounted) {
        AwesomeDialog(
          context: context,
          dialogType: DialogType.error,
          animType: AnimType.rightSlide,
          title: AppLocalizations.of(context)!.translate('error') ?? 'Error',
          desc: AppLocalizations.of(context)!.translate('connection_error') ??
              'Connection error occurred',
          btnOkOnPress: () {},
        ).show();
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appLocalizations = AppLocalizations.of(context)!;
    bool isEnglish = Localizations.localeOf(context).languageCode == 'en';
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: SizedBox(
          height: screenHeight -
              MediaQuery.of(context).padding.top -
              MediaQuery.of(context).padding.bottom,
          width: screenWidth,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              children: [
                // Professional Header Section
                Expanded(
                  flex: 1,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Logo with gradient background
                      // Container(
                      // padding: const EdgeInsets.all(12),
                      // decoration: BoxDecoration(
                      //   color: const Color(0xFF3A5881),
                      //   borderRadius: BorderRadius.circular(20),
                      //   boxShadow: [
                      //   BoxShadow(
                      //     color: const Color(0xFF3A5881).withOpacity(0.3),
                      //     blurRadius: 12,
                      //     spreadRadius: 1,
                      //     offset: const Offset(0, 6),
                      //   ),
                      //   ],
                      // ),
                      // child: ClipRRect(
                      //   borderRadius: BorderRadius.circular(12),
                      //   child: Image.asset(
                      //   'assets/icn.png',
                      //   height: 55,
                      //   width: 55,
                      //   fit: BoxFit.cover,
                      //   ),
                      // ),
                      // ),
                      const SizedBox(height: 16),

                      // Welcome Title
                      Text(
                        appLocalizations.translate('welcome_back') ??
                            'Welcome Back!',
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1A365D),
                          letterSpacing: -0.8,
                        ),
                      ),
                      const SizedBox(height: 6),

                      Text(
                        isEnglish
                            ? 'Sign in to continue your journey'
                            : 'ඔබේ ගමන දිගටම කරගෙන යාමට පුරන්න',
                        style: const TextStyle(
                          fontSize: 16,
                          color: Color(0xFF64748B),
                          fontWeight: FontWeight.w500,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),

                // Login Form Section
                Flexible(
                  flex: 2,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.08),
                          blurRadius: 30,
                          offset: const Offset(0, 15),
                        ),
                      ],
                      border: Border.all(
                        color: const Color(0xFF1A365D).withOpacity(0.1),
                      ),
                    ),
                    child: SingleChildScrollView(
                      physics: const ClampingScrollPhysics(),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Form Title
                            Text(
                              isEnglish ? 'Sign In' : 'පුරන්න',
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1A365D),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              isEnglish
                                  ? 'Enter your credentials to access your account'
                                  : 'ඔබගේ ගිණුමට ප්‍රවේශ වීමට අංකනය ඇතුළත් කරන්න',
                              style: const TextStyle(
                                fontSize: 14,
                                color: Color(0xFF64748B),
                              ),
                            ),
                            const SizedBox(height: 24),

                            // Username Field
                            _buildEnhancedTextField(
                              controller: _usernameController,
                              label: appLocalizations.translate('username') ??
                                  'Username',
                              hint: isEnglish
                                  ? 'Enter your username'
                                  : 'ඔබගේ පරිශීලක නම ඇතුළත් කරන්න',
                              icon: Icons.person,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return appLocalizations
                                          .translate('enter_username') ??
                                      'Enter username';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),

                            // Password Field
                            _buildEnhancedTextField(
                              controller: _passwordController,
                              label: appLocalizations.translate('password') ??
                                  'Password',
                              hint: isEnglish
                                  ? 'Enter your password'
                                  : 'ඔබගේ මුරපදය ඇතුළත් කරන්න',
                              icon: Icons.lock,
                              obscureText: _obscurePassword,
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility
                                      : Icons.visibility_off,
                                  color: const Color(0xFF64748B),
                                ),
                                onPressed: () {
                                  setState(() {
                                    _obscurePassword = !_obscurePassword;
                                  });
                                },
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return appLocalizations
                                          .translate('enter_password') ??
                                      'Enter password';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 24),

                            // Login Button
                            SizedBox(
                              width: double.infinity,
                              height: 56,
                              child: ElevatedButton(
                                onPressed: _isLoading ? null : _loginUser,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF1A365D),
                                  foregroundColor: Colors.white,
                                  elevation: 3,
                                  shadowColor:
                                      const Color(0xFF1A365D).withOpacity(0.3),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    if (_isLoading)
                                      const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                                  Colors.white),
                                        ),
                                      )
                                    else
                                      const Icon(Icons.login, size: 20),
                                    const SizedBox(width: 8),
                                    Text(
                                      _isLoading
                                          ? (isEnglish
                                              ? 'Signing In...'
                                              : 'පුරන්න...')
                                          : (appLocalizations
                                                  .translate('login') ??
                                              'Sign In'),
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),

                            // Register Link
                            Center(
                              child: TextButton(
                                onPressed: _isLoading
                                    ? null
                                    : () {
                                        Navigator.pushReplacement(
                                          context,
                                          MaterialPageRoute(
                                              builder: (context) =>
                                                  const RegisterPage()),
                                        );
                                      },
                                child: RichText(
                                  text: TextSpan(
                                    text: appLocalizations
                                            .translate('no_account') ??
                                        "Don't have an account? ",
                                    style: const TextStyle(
                                      color: Color(0xFF64748B),
                                      fontSize: 14,
                                    ),
                                    children: [
                                      TextSpan(
                                        text: appLocalizations
                                                .translate('register') ??
                                            "Create Account",
                                        style: const TextStyle(
                                          color: Color(0xFF1A365D),
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                // Footer
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    isEnglish
                        ? '© 2026 TimeKeeper LK. All rights reserved.'
                        : '© 2026test TimeKeeper LK. සියලු හිමිකම් ඇවිරිණි.',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF94A3B8),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEnhancedTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    String? Function(String?)? validator,
    bool obscureText = false,
    Widget? suffixIcon,
  }) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 80),
      child: TextFormField(
        controller: controller,
        validator: validator,
        obscureText: obscureText,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: Color(0xFF1A365D),
        ),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          prefixIcon: Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF1A365D).withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              color: const Color(0xFF1A365D),
              size: 20,
            ),
          ),
          suffixIcon: suffixIcon,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE2E8F0), width: 1.5),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE2E8F0), width: 1.5),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF1A365D), width: 2),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFEF4444), width: 1.5),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFEF4444), width: 2),
          ),
          labelStyle: const TextStyle(
            color: Color(0xFF64748B),
            fontSize: 14,
          ),
          hintStyle: const TextStyle(
            color: Color(0xFF94A3B8),
            fontSize: 16,
          ),
          contentPadding:
              const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
        ),
      ),
    );
  }
}
