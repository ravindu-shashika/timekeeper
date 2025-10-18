import 'package:TimeKeeperLK/LoginPage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:logger/logger.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:TimeKeeperLK/constants.dart';
import 'package:TimeKeeperLK/LanguageSelectionPage.dart';
import 'package:TimeKeeperLK/localization/app_localizations.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'dart:convert';
import 'package:multi_select_flutter/multi_select_flutter.dart';
import 'package:awesome_dialog/awesome_dialog.dart';
import 'package:dropdown_search/dropdown_search.dart';
import 'package:TimeKeeperLK/models/busroute.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});
  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final GlobalKey<_RouteSelectionWidgetState> _routeKey = GlobalKey<_RouteSelectionWidgetState>();

  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _mobileController = TextEditingController();
  final TextEditingController _whatsappController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;
  String mobileModel = "";

  @override
  void initState() {
    super.initState();
    _getDeviceModel();
  }

  Future<void> _getDeviceModel() async {
    DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();
    try {
      final androidInfo = await deviceInfo.androidInfo;
      setState(() {
        mobileModel = androidInfo.model;
      });
    } catch (e) {
      setState(() {
        mobileModel = "Unknown Model";
      });
    }
  }

  Future<void> _registerUser() async {
    if (!_formKey.currentState!.validate()) return;
    if (_routeKey.currentState == null || !_routeKey.currentState!.isAtLeastOneSelected) {
      AwesomeDialog(
        context: context,
        dialogType: DialogType.warning,
        animType: AnimType.rightSlide,
        title: "Warning",
        desc: "Please select at least one route",
        btnOkOnPress: () {},
      ).show();
      return;
    }
    setState(() {
      _isLoading = true;
    });

    final String fullName = _fullNameController.text;
    final String username = _usernameController.text;
    final String mobile = _mobileController.text;
    final String whatsapp = _whatsappController.text;
    const String mac = "";
    final String password = _passwordController.text;
    final List<int> routes = _routeKey.currentState!.selectedRouteIds;

    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('selectedRoutes', routes.map((e) => e.toString()).toList());

    final url = Uri.parse('$importurl/register-timekeeper');
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'full_name': fullName,
        'user_name': username,
        'routes': routes,
        'mobile': mobile,
        'whatsapp': whatsapp,
        'mobile_model': mobileModel,
        'password': password,
      }),
    );
    Logger().d("Response: ${response.body}");
    if (response.statusCode == 200) {
      AwesomeDialog(
        context: context,
        dialogType: DialogType.success,
        animType: AnimType.rightSlide,
        title: "Registration Success",
        desc: 'Your Registration Process is Successful',
        btnOkOnPress: () {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const LoginPage()),
          );
        },
      ).show();

    } else {
      final responseBody = jsonDecode(response.body);
      final errorMessage = responseBody['error'] ??
          AppLocalizations.of(context)!.translate('registration_failed') ??
          "Registration failed";

      AwesomeDialog(
        context: context,
        dialogType: DialogType.error,
        animType: AnimType.rightSlide,
        autoDismiss: true,
        title: "Registration Failed",
        desc: errorMessage,
        btnOkOnPress: () {},
      ).show();
    }
    setState(() {
      _isLoading = false;
    });
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _usernameController.dispose();
    _mobileController.dispose();
    _whatsappController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appLocalizations = AppLocalizations.of(context)!;
    bool isEnglish = Localizations.localeOf(context).languageCode == 'en';
    
    return WillPopScope(
      onWillPop: () async {
        if (Navigator.of(context).canPop()) {
          return true;
        } else {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => LanguageSelectionPage()),
          );
          return false;
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          leading: IconButton(
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF1A365D).withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.arrow_back_ios,
                color: Color(0xFF1A365D),
                size: 18,
              ),
            ),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: Column(
            children: [
              Text(
                appLocalizations.translate('register_title') ?? 'Create Account',
                style: const TextStyle(
                  color: Color(0xFF1A365D),
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                ),
              ),
              Text(
                isEnglish ? 'Join as a Time Keeper' : 'කාල සටහන්කරුවෙකු ලෙස සම්බන්ධ වන්න',
                style: const TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
          centerTitle: true,
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1.0),
            child: Container(
              color: Colors.grey.withOpacity(0.1),
              height: 1.0,
            ),
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(10),
          child: Column(
            children: [
              // Professional Header
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      const Color(0xFF1A365D).withOpacity(0.05),
                      const Color(0xFF2D5A87).withOpacity(0.05),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: const Color(0xFF1A365D).withOpacity(0.1),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF1A365D), Color(0xFF2D5A87)],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.person_add,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isEnglish ? 'Welcome to TimeKeeper LK' : 'TimeKeeper LK වෙත සාදරයෙන්',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1A365D),
                            ),
                          ),
                          Text(
                            isEnglish 
                                ? 'Fill in your details to get started' 
                                : 'ආරම්භ කිරීමට ඔබගේ විස්තර පුරවන්න',
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // Registration Form
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                  border: Border.all(
                    color: const Color(0xFF1A365D).withOpacity(0.1),
                  ),
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [


                      // Full Name
                      _buildEnhancedTextField(
                        controller: _fullNameController,
                        label: appLocalizations.translate('full_name') ?? 'Full Name',
                        hint: isEnglish ? 'Enter your full name' : 'ඔබේ සම්පූර්ණ නම ඇතුළත් කරන්න',
                        icon: Icons.person,
                        validator: (value) => value == null || value.isEmpty
                            ? (appLocalizations.translate('enter_full_name') ?? 'Enter full name')
                            : null,
                      ),
                      const SizedBox(height: 8),

                      // Username
                      _buildEnhancedTextField(
                        controller: _usernameController,
                        label: appLocalizations.translate('username') ?? 'Username',
                        hint: isEnglish ? 'Choose a unique username' : 'අනන්‍ය පරිශීලක නාමයක් තෝරන්න',
                        icon: Icons.person_outline,
                        validator: (value) => value == null || value.isEmpty
                            ? (appLocalizations.translate('enter_username') ?? 'Enter username')
                            : null,
                      ),
                      const SizedBox(height: 8),


                      // Mobile Number
                      _buildEnhancedTextField(
                        controller: _mobileController,
                        label: appLocalizations.translate('mobile') ?? 'Mobile Number',
                        hint: isEnglish ? 'Enter 10 digit mobile number' : '10 ඉලක්කම් ජංගම අංකය ඇතුළත් කරන්න',
                        icon: Icons.phone,
                        keyboardType: TextInputType.phone,
                        maxLength: 10,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(10),
                        ],
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return appLocalizations.translate('enter_mobile') ?? 'Enter mobile number';
                          }
                          if (value.length != 10) {
                            return appLocalizations.translate('mobile_must_be_10_digits') ?? 'Mobile number must be 10 digits';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 8),

                      // WhatsApp Number
                      _buildEnhancedTextField(
                        controller: _whatsappController,
                        label: appLocalizations.translate('whatsapp') ?? 'WhatsApp Number',
                        hint: isEnglish ? 'Enter 10 digit WhatsApp number' : '10 ඉලක්කම් WhatsApp අංකය ඇතුළත් කරන්න',
                        icon: Icons.chat,
                        keyboardType: TextInputType.phone,
                        maxLength: 10,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(10),
                        ],
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return appLocalizations.translate('enter_whatsapp') ?? 'Enter WhatsApp number';
                          }
                          if (value.length != 10) {
                            return appLocalizations.translate('whatsapp_must_be_10_digits') ?? 'WhatsApp number must be 10 digits';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 8),        

                      // Password
                      _buildEnhancedTextField(
                        controller: _passwordController,
                        label: appLocalizations.translate('password') ?? 'Password',
                        hint: isEnglish ? 'Create a strong password' : 'ශක්තිමත් මුරපදයක් සාදන්න',
                        icon: Icons.lock,
                        obscureText: _obscurePassword,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword ? Icons.visibility : Icons.visibility_off,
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
                            return appLocalizations.translate('enter_password') ?? 'Enter password';
                          }
                          if (value.length < 6) {
                            return appLocalizations.translate('password_min_length') ?? 'Password must be at least 6 characters';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 8),

                      // Route Selection Widget
                      RouteSelectionWidget(key: _routeKey),
                      const SizedBox(height: 8),

                      // Register Button
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _registerUser,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1A365D),
                            foregroundColor: Colors.white,
                            elevation: 3,
                            shadowColor: const Color(0xFF1A365D).withOpacity(0.3),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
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
                                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                  ),
                                )
                              else
                                const Icon(Icons.person_add, size: 20),
                              const SizedBox(width: 8),
                              Text(
                                _isLoading
                                    ? (isEnglish ? 'Creating Account...' : 'ගිණුම සාදමින්...')
                                    : (appLocalizations.translate('register') ?? 'Create Account'),
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Login Link
                      Center(
                        child: TextButton(
                          onPressed: () {
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(builder: (context) => const LoginPage()),
                            );
                          },
                          child: RichText(
                            text: TextSpan(
                              text: isEnglish ? 'Already have an account? ' : 'දැනටමත් ගිණුමක් තිබේද? ',
                              style: const TextStyle(
                                color: Color(0xFF64748B),
                                fontSize: 14,
                              ),
                              children: [
                                TextSpan(
                                  text: isEnglish ? 'Sign In' : 'පුරන්න',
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
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: const Color(0xFF1A365D).withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            size: 16,
            color: const Color(0xFF1A365D),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Color(0xFF1A365D),
          ),
        ),
      ],
    );
  }

  Widget _buildEnhancedTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
    int? maxLength,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
    bool obscureText = false,
    Widget? suffixIcon,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLength: maxLength,
      inputFormatters: inputFormatters,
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
        counterStyle: const TextStyle(
          color: Color(0xFF64748B),
          fontSize: 12,
        ),
      ),
    );
  }
}

// Professional Route Selection Widget
class RouteSelectionWidget extends StatefulWidget {
  const RouteSelectionWidget({super.key});

  @override
  State<RouteSelectionWidget> createState() => _RouteSelectionWidgetState();
}

class _RouteSelectionWidgetState extends State<RouteSelectionWidget> {
  late Future<List<BusRoute>> _routesFuture;
  List<BusRoute> _allRoutes = [];
  List<int> _selectedRouteIds = [];

  @override
  void initState() {
    super.initState();
    _routesFuture = _fetchRoutes();
  }

  @override
  void dispose() {
    _allRoutes.clear();
    _selectedRouteIds.clear();
    super.dispose();
  }

  Future<List<BusRoute>> _fetchRoutes() async {
    final response = await http.get(Uri.parse('$importurl/get-busrouts'));
    if (response.statusCode == 200) {
      final decoded = json.decode(response.body);
      final List<BusRoute> routes = (decoded is List
              ? decoded
              : decoded['categories'] ?? [])
          .map<BusRoute>((e) => BusRoute.fromJson(e))
          .toList();
      _allRoutes = routes;
      return routes;
    } else {
      AwesomeDialog(
        context: context,
        dialogType: DialogType.error,
        animType: AnimType.rightSlide,
        title: "Error",
        desc: "Failed to load routes",
        btnOkOnPress: () {},
      ).show();
      return [];
    }
  }

  bool get isAtLeastOneSelected => _selectedRouteIds.isNotEmpty;
  List<int> get selectedRouteIds => _selectedRouteIds;

  @override
  Widget build(BuildContext context) {
    final isSinhala = Localizations.localeOf(context).languageCode == 'si';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  const Color(0xFF1A365D).withOpacity(0.05),
                  const Color(0xFF2D5A87).withOpacity(0.05),
                ],
              ),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A365D).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.route,
                    color: Color(0xFF1A365D),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isSinhala ? "මාර්ග තේරීම" : "Route Selection",
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1A365D),
                        ),
                      ),
                      Text(
                        isSinhala 
                            ? "ඔබේ කාර්ය මාර්ග තෝරන්න"
                            : "Select your working routes",
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_selectedRouteIds.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${_selectedRouteIds.length}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF10B981),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Content
          Padding(
            padding: const EdgeInsets.all(16),
            child: FutureBuilder<List<BusRoute>>(
              future: _routesFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Container(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF1A365D)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          isSinhala ? "මාර්ග පූරණය වෙමින්..." : "Loading routes...",
                          style: const TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  );
                }
                
                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.info_outline,
                          color: Color(0xFF64748B),
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          isSinhala ? "මාර්ග නොමැත" : "No routes found",
                          style: const TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  );
                }
                
                final allRoutes = snapshot.data!;
                _allRoutes = allRoutes;
                final selectedItems = allRoutes
                    .where((route) => _selectedRouteIds.contains(route.id))
                    .toList();

                return DropdownSearch<BusRoute>.multiSelection(
                  items: (String? filter, LoadProps? props) => _routesFuture,
                  selectedItems: selectedItems,
                  itemAsString: (route) => isSinhala
                      ? "${route.routeNum} - ${route.fromCitySinhala} ➔ ${route.toCitySinhala}"
                      : "${route.routeNum} - ${route.fromCity} ➔ ${route.toCity}",
                  compareFn: (item1, item2) => item1.id == item2.id,
                  onChanged: (selectedItems) {
                    setState(() {
                      _selectedRouteIds = selectedItems.map((e) => e.id as int).toList();
                    });
                  },
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return isSinhala
                          ? "කරුණාකර අවම වශයෙන් එක් මාර්ගයක් තෝරන්න"
                          : "Please select at least one route";
                    }
                    return null;
                  },
                  popupProps: PopupPropsMultiSelection.dialog(
                    showSearchBox: true,
                    searchFieldProps: TextFieldProps(
                      decoration: InputDecoration(
                        hintText: isSinhala ? "මාර්ග සොයන්න" : "Search routes",
                        prefixIcon: const Icon(
                          Icons.search,
                          color: Color(0xFF1A365D),
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: Color(0xFF1A365D), width: 2),
                        ),
                      ),
                    ),
                    title: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            const Color(0xFF1A365D).withOpacity(0.05),
                            const Color(0xFF2D5A87).withOpacity(0.05),
                          ],
                        ),
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(12),
                          topRight: Radius.circular(12),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF1A365D), Color(0xFF2D5A87)],
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.route,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            isSinhala ? "මාර්ග තෝරන්න" : "Select Routes",
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1A365D),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  decoratorProps: DropDownDecoratorProps(
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.transparent,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      errorBorder: InputBorder.none,
                      focusedErrorBorder: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                      errorStyle: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                        fontSize: 12,
                        height: 0.8,
                      ),
                    ),
                  ),
                  dropdownBuilder: (context, selectedItems) {
                    final count = selectedItems.length;
                    return Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1A365D).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              count > 0 ? Icons.check_circle : Icons.add_circle_outline,
                              color: count > 0 ? const Color(0xFF10B981) : const Color(0xFF1A365D),
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  count == 0
                                      ? (isSinhala ? "මාර්ග තෝරන්න" : "Select Routes")
                                      : (isSinhala
                                          ? "තෝරාගත් මාර්ග: $count"
                                          : "Selected Routes: $count"),
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: count > 0 ? const Color(0xFF1A365D) : const Color(0xFF64748B),
                                  ),
                                ),
                                if (count > 0)
                                  Text(
                                    isSinhala ? "වෙනස් කිරීමට ටැප් කරන්න" : "Tap to change selection",
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.keyboard_arrow_down,
                            color: const Color(0xFF1A365D),
                            size: 20,
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}