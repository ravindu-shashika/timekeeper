import 'package:TimeKeeperLK/constants.dart';
import 'package:TimeKeeperLK/models/busroute.dart';
import 'package:awesome_dialog/awesome_dialog.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dropdown_search/dropdown_search.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:logger/logger.dart';
import 'package:multi_select_flutter/dialog/multi_select_dialog_field.dart';
import 'package:multi_select_flutter/multi_select_flutter.dart';
import 'package:multi_select_flutter/util/multi_select_item.dart';
import 'package:multi_select_flutter/util/multi_select_list_type.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool isLoading = true;
  bool isUpdating = false;
  Map<String, dynamic>? timeKeeper;
  final _formKey = GlobalKey<FormState>();
  final GlobalKey<_RouteSelectionWidgetState> _routeKey = GlobalKey<_RouteSelectionWidgetState>();

  // Controllers
  late TextEditingController _nameController;
  late TextEditingController _mobileController;
  late TextEditingController _whatsappController;
  File? _imageFile;

  List<dynamic> route = [];
  List<int> selectedRouteIds = [];
  bool isRoutesLoading = true;
  bool loading = true;

  // Add busRoutes variable
  List<BusRoute> busRoutes = [];

  @override
  void initState() {
    super.initState();
    _loadTimeKeeper();
    _loadRoutes();
    _nameController = TextEditingController();
    _mobileController = TextEditingController();
    _whatsappController = TextEditingController();
  }

  Future<void> _loadTimeKeeper() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.get('userId');
      final response = await http.get(
        Uri.parse('$importurl/get-timekeeper/$userId'),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          timeKeeper = data['time_keeper'];
          _nameController.text = timeKeeper?['full_name'] ?? '';
          _mobileController.text = timeKeeper?['mobile'] ?? '';
          _whatsappController.text = timeKeeper?['whatsapp'] ?? '';
          
          // Parse route_id properly
          if (timeKeeper != null && timeKeeper!['route_id'] != null) {
            try {
              final routeIdValue = timeKeeper!['route_id'];
              if (routeIdValue is String && routeIdValue.isNotEmpty) {
                selectedRouteIds = List<int>.from(json.decode(routeIdValue));
              } else if (routeIdValue is List) {
                selectedRouteIds = List<int>.from(routeIdValue);
              } else {
                selectedRouteIds = [];
              }
            } catch (e) {
              print('Error parsing route_id: $e');
              selectedRouteIds = [];
            }
          }

          isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading timekeeper: $e');
      setState(() => isLoading = false);
    }
  }

  final logger = Logger();

  Future<void> _loadRoutes() async {
    try {
      final response = await http.get(Uri.parse('$importurl/api/get-busrouts'));
      logger.d("Routes response: ${response.statusCode}");
      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        final List<dynamic> categories = decoded is List ? decoded : decoded['categories'] ?? [];
        setState(() {
          busRoutes = categories.map((e) => BusRoute.fromJson(e)).toList();
          isRoutesLoading = false;
        });
        logger.d("Parsed routes: $busRoutes");
      } else {
        setState(() {
          isRoutesLoading = false;
        });
      }
    } catch (e) {
      logger.e("Error loading routes", error: e);
      setState(() => isRoutesLoading = false);
    }
  }

  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    
    if (image != null) {
      setState(() => _imageFile = File(image.path));
    }
  }

  Future<void> _updateProfile() async {
    bool isEnglish = Localizations.localeOf(context).languageCode == 'en';
    if (!_formKey.currentState!.validate()) return;

    // Route selection validation
    if (selectedRouteIds.isEmpty) {
      AwesomeDialog(
        context: context,
        dialogType: DialogType.warning,
        animType: AnimType.rightSlide,
        title: isEnglish ? 'Warning' : 'අවවාදය',
        desc: isEnglish
            ? 'Please select at least one route'
            : 'කරුණාකර අවම වශයෙන් එක් මාර්ගයක් තෝරන්න',
        btnOkOnPress: () {},
      ).show();
      return;
    }

    setState(() => isUpdating = true);
    try {
      var uri = Uri.parse('$importurl/update-timekeeper/${timeKeeper!['id']}');
      var request = http.MultipartRequest('POST', uri);

      request.fields['full_name'] = _nameController.text;
      request.fields['mobile'] = _mobileController.text;
      request.fields['whatsapp'] = _whatsappController.text;
      request.fields['routes'] = json.encode(selectedRouteIds);

      if (_imageFile != null) {
        request.files.add(await http.MultipartFile.fromPath(
          'profile_picture',
          _imageFile!.path,
        ));
      }

      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      Logger().d("Update response: ${response.body}");

      if (response.statusCode == 200) {
        _loadTimeKeeper();
        AwesomeDialog(
          context: context,
          dialogType: DialogType.success,
          animType: AnimType.rightSlide,
          title: isEnglish ? 'Success' : 'සාර්ථකයි',
          autoHide: const Duration(seconds: 2),
          autoDismiss: true,
          btnOkColor: Colors.green,
          desc: isEnglish
              ? 'Profile updated successfully'
              : 'පැතිකඩ සාර්ථකව යාවත්කාලීන කරන ලදී',
          btnOkOnPress: () {},
        ).show();
      } else {
        // Handle errors...
        _showErrorDialog(isEnglish, response);
      }
    } catch (e) {
      _showErrorDialog(isEnglish, null);
    } finally {
      setState(() => isUpdating = false);
    }
  }

  void _showErrorDialog(bool isEnglish, http.Response? response) {
    String errorMsg = isEnglish ? 'Failed to update profile' : 'පැතිකඩ යාවත්කාලීන කිරීම අසාර්ථකයි';
    
    if (response != null && response.statusCode == 422) {
      final Map<String, dynamic> errorData = json.decode(response.body);
      errorMsg = isEnglish ? 'Validation error:\n' : 'වලංගු කිරීමේ දෝෂය:\n';
      if (errorData['errors'] != null) {
        errorData['errors'].forEach((key, value) {
          if (value is List) {
            for (var msg in value) {
              errorMsg += '- $msg\n';
            }
          } else {
            errorMsg += '- $value\n';
          }
        });
      }
    }

    AwesomeDialog(
      context: context,
      dialogType: DialogType.error,
      animType: AnimType.rightSlide,
      title: isEnglish ? 'Failed' : 'අසාර්ථකයි',
      desc: errorMsg.trim(),
      btnOkOnPress: () {},
    ).show();
  }

  @override
  Widget build(BuildContext context) {
    bool isEnglish = Localizations.localeOf(context).languageCode == 'en';
    
    return Scaffold(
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
              isEnglish ? 'My Profile' : 'මගේ පැතිකඩ',
              style: const TextStyle(
                color: Color(0xFF1A365D),
                fontSize: 20,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
              ),
            ),
            Text(
              isEnglish ? 'Manage your account settings' : 'ඔබගේ ගිණුම් සැකසුම් කළමනාකරණය කරන්න',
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
      body: isLoading
          ? _buildLoadingState(isEnglish)
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Professional Profile Header
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            const Color(0xFF1A365D).withOpacity(0.05),
                            const Color(0xFF2D5A87).withOpacity(0.05),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: const Color(0xFF1A365D).withOpacity(0.1),
                        ),
                      ),
                      child: Column(
                        children: [
                          // Profile Image
                          Stack(
                            children: [
                                Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: const LinearGradient(
                                  colors: [Color(0xFF1A365D), Color(0xFF2D5A87)],
                                  ),
                                ),
                                child: CircleAvatar(
                                  radius: 50,
                                  backgroundColor: Colors.white,
                                  backgroundImage: _imageFile != null
                                    ? FileImage(_imageFile!)
                                    : (timeKeeper?['profile_picture'] != null &&
                                        timeKeeper!['profile_picture'].toString().isNotEmpty)
                                      ? CachedNetworkImageProvider(
                                        getImageUrlPath(timeKeeper!['profile_picture']),
                                      )
                                      : const AssetImage('assets/profileim.png') as ImageProvider,
                                ),
                              ),
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: GestureDetector(
                                  onTap: _pickImage,
                                  child: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [Color(0xFF1A365D), Color(0xFF2D5A87)],
                                      ),
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.2),
                                          blurRadius: 8,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: const Icon(
                                      Icons.camera_alt,
                                      color: Colors.white,
                                      size: 16,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          // Username
                          Text(
                            timeKeeper?['user_name'] ?? '',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1A365D),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF10B981).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              isEnglish ? 'Time Keeper' : 'කාල සටහන්කරු',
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
                    const SizedBox(height: 20),


                    // Full Name
                    _buildEnhancedTextField(
                      controller: _nameController,
                      label: isEnglish ? 'Full Name' : 'සම්පූර්ණ නම',
                      hint: isEnglish ? 'Enter your full name' : 'ඔබේ සම්පූර්ණ නම ඇතුළත් කරන්න',
                      icon: Icons.person,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return isEnglish ? 'Please enter your name' : 'කරුණාකර ඔබේ නම ඇතුළත් කරන්න';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Mobile Number
                    _buildEnhancedTextField(
                      controller: _mobileController,
                      label: isEnglish ? 'Mobile Number' : 'ජංගම දූරකථන අංකය',
                      hint: isEnglish ? 'Enter 10 digit mobile number' : '10 ඉලක්කම් ජංගම අංකය ඇතුළත් කරන්න',
                      icon: Icons.phone,
                      keyboardType: TextInputType.phone,
                      maxLength: 10,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return isEnglish ? 'Please enter mobile number' : 'ජංගම දූරකථන අංකය ඇතුළත් කරන්න';
                        }
                        if (value.length != 10) {
                          return isEnglish ? 'Mobile number must be 10 digits' : 'අංකය අක්ෂර 10 ක් විය යුතුය';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // WhatsApp Number
                    _buildEnhancedTextField(
                      controller: _whatsappController,
                      label: isEnglish ? 'WhatsApp Number' : 'WhatsApp අංකය',
                      hint: isEnglish ? 'Enter 10 digit WhatsApp number' : '10 ඉලක්කම් WhatsApp අංකය ඇතුළත් කරන්න',
                      icon: Icons.chat,
                      keyboardType: TextInputType.phone,
                      maxLength: 10,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return isEnglish ? 'Please enter WhatsApp number' : 'WhatsApp අංකය ඇතුළත් කරන්න';
                        }
                        if (value.length != 10) {
                          return isEnglish ? 'WhatsApp number must be 10 digits' : 'අංකය අක්ෂර 10 ක් විය යුතුය';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    RouteSelectionWidget(
                      selectedRouteIds: selectedRouteIds,
                      onSelectionChanged: (ids) {
                        setState(() {
                          selectedRouteIds = ids;
                          Logger().d('Selected route ids: $ids');
                        });
                      },
                    ),
                    const SizedBox(height: 32),

                    // Update Button
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: isUpdating ? null : _updateProfile,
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
                            if (isUpdating)
                              const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                ),
                              )
                            else
                              const Icon(Icons.save, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              isUpdating
                                  ? (isEnglish ? 'Updating...' : 'යාවත්කාලීන වෙමින්...')
                                  : (isEnglish ? 'Update Profile' : 'පැතිකඩ යාවත්කාලීන කරන්න'),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildLoadingState(bool isEnglish) {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1A365D), Color(0xFF2D5A87)],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const SizedBox(
                width: 32,
                height: 32,
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  strokeWidth: 3,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              isEnglish ? 'Loading profile...' : 'පැතිකඩ පූරණය වෙමින්...',
              style: const TextStyle(
                fontSize: 16,
                color: Color(0xFF4A5568),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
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
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      maxLength: maxLength,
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

  @override
  void dispose() {
    _nameController.dispose();
    _mobileController.dispose();
    _whatsappController.dispose();
    super.dispose();
  }
}

class RouteSelectionWidget extends StatefulWidget {
  final List<int> selectedRouteIds;
  final ValueChanged<List<int>> onSelectionChanged;

  const RouteSelectionWidget({
    super.key,
    required this.selectedRouteIds,
    required this.onSelectionChanged,
  });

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
    _selectedRouteIds = List<int>.from(widget.selectedRouteIds);
    _routesFuture = _fetchRoutes();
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
    Logger().d("Selected route ids: $_selectedRouteIds");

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
                    widget.onSelectionChanged(_selectedRouteIds);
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
                  // Use decoratorProps instead of dropdownDecoratorProps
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
 String getImageUrlPath(String imagePath) {
    Logger().i(imagePath);
    return 'https://traveller.newgenideas.com/frontend/timekeepers/medium/$imagePath';
  }
