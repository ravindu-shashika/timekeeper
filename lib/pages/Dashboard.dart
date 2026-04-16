// import 'dart:convert';
// import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:TimeKeeperLK/LoginPage.dart';
import 'package:TimeKeeperLK/pages/AddBusPage.dart';
import 'package:TimeKeeperLK/pages/AddCancelTripPage.dart';
import 'package:TimeKeeperLK/pages/ProfilePage.dart';
import 'package:TimeKeeperLK/pages/ViewBusesPage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:TimeKeeperLK/pages/AddBusTimePage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:awesome_dialog/awesome_dialog.dart';
import 'SeatReservationPage.dart';
import 'ViewBusTimesPage.dart';
import 'ManageRoutesPage.dart';
import 'ManageStopsPage.dart';
import 'ManageBannersPage.dart';

class ServicesPage extends StatefulWidget {
  const ServicesPage({super.key});

  @override
  _ServicesPageState createState() => _ServicesPageState();
}

class _ServicesPageState extends State<ServicesPage> with TickerProviderStateMixin {
  bool isLoading = false;
  String loadingMessage = "Loading...";
  late AnimationController _animationController;
  late List<AnimationController> _cardAnimationControllers;
  late List<Animation<double>> _cardAnimations;

  @override
  void initState() {
    super.initState();
    _initAnimations();
    loadData();
  }

  void _initAnimations() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    // Initialize card animations for staggered effect
    _cardAnimationControllers = List.generate(
      12,
          (index) => AnimationController(
        duration: Duration(milliseconds: 800 + (index * 100)),
        vsync: this,
      ),
    );

    _cardAnimations = _cardAnimationControllers.map((controller) =>
        Tween<double>(begin: 0.0, end: 1.0).animate(
          CurvedAnimation(parent: controller, curve: Curves.easeOutBack),
        ),
    ).toList();

    _animationController.forward();

    // Start staggered animations
    for (int i = 0; i < _cardAnimationControllers.length; i++) {
      Future.delayed(Duration(milliseconds: i * 150), () {
        if (mounted) _cardAnimationControllers[i].forward();
      });
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    for (var controller in _cardAnimationControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  // Service configuration methods
  String getServiceName(int index) {
    switch (index) {
      case 0: return "Add Bus";
      case 1: return "Add Bus Time";
      case 2: return "View Buses";
      case 3: return "View Bus Times";
      case 4: return "Profile";
      case 5: return "Seat Reservation";
      case 6: return "Cancel Turn";
      case 7: return "Routes";
      case 8: return "Stops";
      case 9: return "Banners";
      case 10: return "Assignments";
      case 11: return "Update Timetable";
      default: return "Service";
    }
  }

  String getServiceNameSinhala(int index) {
    switch (index) {
      case 0: return "බස් එකක් එක් කරන්න";
      case 1: return "බස් වේලාවක් එක් කරන්න";
      case 2: return "බස් ලැයිස්තුව බලන්න";
      case 3: return "බස් වේලාවන් බලන්න";
      case 4: return "ගිණුම් තොරතුරු";
      case 5: return "ආසන වෙන්කිරීම";
      case 6: return "ටර්න් අවලංගු කරන්න";
      case 7: return "මාර්ග කළමනාකරණය";
      case 8: return "නැවතුම්පොළවල්";
      case 9: return "ප්‍රචාරක බැනර්";
      case 10: return "බස් වෙන්කිරීම්";
      case 11: return "කාලසටහන් යාවත්කාලීන";
      default: return "සේවාව";
    }
  }

  String getServiceDescription(int index, bool isEnglish) {
    if (isEnglish) {
      switch (index) {
        case 0: return "Register new buses";
        case 1: return "Schedule bus timings";
        case 2: return "Manage bus fleet";
        case 3: return "View schedules";
        case 4: return "Account settings";
        case 5: return "Reserve seats in advance";
        case 6: return "Mark/cancel bus turns";
        case 7: return "Manage bus routes";
        case 8: return "Manage bus stops";
        case 9: return "Manage advertisement banners";
        case 10: return "Assign buses to routes";
        case 11: return "Bulk update bus timings";
        default: return "Service description";
      }
    } else {
      switch (index) {
        case 0: return "නව බස් ලියාපදිංචි කරන්න";
        case 1: return "බස් වේලාවන් සැලසුම් කරන්න";
        case 2: return "බස් සමූහය කළමනාකරණය";
        case 3: return "කාලසටහන් බලන්න";
        case 4: return "ගිණුම් සැකසීම්";
        case 5: return "කල්තියා ආසන වෙන්කරන්න";
        case 6: return "ටර්න් අවලංගු කිරීම/ලකුණු කිරීම";
        case 7: return "ගමන් මාර්ග කළමනාකරණය";
        case 8: return "බස් නැවතුම් කළමනාකරණය";
        case 9: return "බැනර් දැන්වීම් කළමනාකරණය";
        case 10: return "බස් රථ මාර්ගවලට අනුයුක්ත කරන්න";
        case 11: return "වේලාවන් සමූහ වශයෙන් යාවත්කාලීන කරන්න";
        default: return "සේවා විස්තරය";
      }
    }
  }

  IconData getServiceIconData(int index) {
    switch (index) {
      case 0: return Icons.directions_bus;
      case 1: return Icons.schedule;
      case 2: return Icons.list_alt;
      case 3: return Icons.access_time;
      case 4: return Icons.person;
      case 5: return Icons.event_seat;
      case 6: return Icons.cancel;
      case 7: return Icons.route;
      case 8: return Icons.place;
      case 9: return Icons.ad_units;
      case 10: return Icons.assignment;
      case 11: return Icons.update;
      default: return Icons.miscellaneous_services;
    }
  }

  Future<void> loadData() async {
    setState(() {
      isLoading = true;
    });

    // Simulate loading time
    await Future.delayed(const Duration(milliseconds: 1500));

    setState(() {
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    bool isEnglish = Localizations.localeOf(context).languageCode == 'en';

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFFF8FAFC),
            const Color(0xFFF1F5F9),
            const Color(0xFFE2E8F0).withOpacity(0.3),
          ],
          stops: const [0.0, 0.6, 1.0],
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: MediaQuery.of(context).size.width > 360 ? 20.0 : 16.0, 
            vertical: 16.0
          ),
          child: isLoading
              ? _buildLoadingState(isEnglish)
              : _buildServicesContent(isEnglish),
        ),
      ),
    );
  }

  Widget _buildLoadingState(bool isEnglish) {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(40),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF1A365D).withOpacity(0.1),
              blurRadius: 30,
              offset: const Offset(0, 15),
              spreadRadius: 0,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1A365D), Color(0xFF2D5A87)],
                ),
                borderRadius: BorderRadius.circular(25),
              ),
              child: const SizedBox(
                width: 40,
                height: 40,
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  strokeWidth: 3,
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              isEnglish ? "Loading Services..." : "සේවා භාගත වෙමින්...",
              style: const TextStyle(
                fontSize: 18,
                color: Color(0xFF1A365D),
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isEnglish ? "Please wait" : "කරුණාකර රැඳී සිටින්න",
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF64748B),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildServicesContent(bool isEnglish) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Professional Header
          AnimatedBuilder(
            animation: _animationController,
            builder: (context, child) {
              return Opacity(
                opacity: _animationController.value.clamp(0.0, 1.0), // Fix opacity clamping
                child: Container(
                  padding: EdgeInsets.all(MediaQuery.of(context).size.width > 360 ? 24 : 20),
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white,
                        const Color(0xFF1A365D).withOpacity(0.02),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: const Color(0xFF1A365D).withOpacity(0.1),
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF1A365D), Color(0xFF2D5A87)],
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF1A365D).withOpacity(0.3),
                              blurRadius: 15,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.dashboard_customize,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                      
                    ],
                  ),
                ),
              );
            },
          ),

          // Professional Services Grid
          GridView.builder(
            physics: const NeverScrollableScrollPhysics(),
            shrinkWrap: true,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: MediaQuery.of(context).size.width > 360 ? 0.95 : 0.85,
            ),
            itemCount: 12,
            itemBuilder: (context, index) {
              return AnimatedBuilder(
                animation: _cardAnimations[index % 6],
                builder: (context, child) {
                  final animationValue = _cardAnimations[index % 6].value.clamp(0.0, 1.0); // Fix opacity clamping
                  return Transform.scale(
                    scale: animationValue,
                    child: Transform.translate(
                      offset: Offset(
                        0,
                        (1 - animationValue) * 50,
                      ),
                      child: Opacity(
                        opacity: animationValue, // Use clamped value
                        child: _buildProfessionalServiceCard(
                          index: index,
                          isEnglish: isEnglish,
                          onTap: () {
                            HapticFeedback.lightImpact();
                            _navigateToServicePage(context, index);
                          },
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildProfessionalServiceCard({
    required int index,
    required bool isEnglish,
    required VoidCallback onTap,
  }) {
    final serviceConfig = _getServiceConfig(index);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: serviceConfig['shadowColor'].withOpacity(0.15),
            blurRadius: 25,
            offset: const Offset(0, 12),
            spreadRadius: 0,
          ),
          BoxShadow(
            color: Colors.white.withOpacity(0.9),
            blurRadius: 15,
            offset: const Offset(-5, -5),
            spreadRadius: 0,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: serviceConfig['borderColor'].withOpacity(0.1),
                width: 1.5,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Professional Icon Container
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: serviceConfig['gradientColors'],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: serviceConfig['accentColor'].withOpacity(0.3),
                        blurRadius: 15,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Icon(
                    getServiceIconData(index),
                    size: 32,
                    color: Colors.white,
                  ),
                ),

                const SizedBox(height: 12),

                // Service Title
                Text(
                  isEnglish ? getServiceName(index) : getServiceNameSinhala(index),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: MediaQuery.of(context).size.width > 320 ? 15.0 : 14.0,
                    color: const Color(0xFF1A365D),
                    height: 1.1,
                    letterSpacing: -0.3,
                  ),
                ),

                const SizedBox(height: 4),

                // Service Description
                Text(
                  getServiceDescription(index, isEnglish),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: MediaQuery.of(context).size.width > 320 ? 12 : 11,
                    color: const Color(0xFF64748B),
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _navigateToServicePage(BuildContext context, int service) {
    switch (service) {
      case 0:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const AddBusPage()),
        );
        break;
      case 1:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const AddBusTimePage()),
        );
        break;
      case 2:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const ViewBusesPage()),
        );
        break;
      case 3:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const ViewBusTimesPage()),
        );
        break;
      case 4:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const ProfilePage()),
        );
        break;
      case 5:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const SeatReservationPage()),
        );
        break;
      case 6:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const AddCancelTripPage()),
        );
        break;
      case 7: 
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const ManageRoutesPage()),
        );
        break;
      case 8:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const ManageStopsPage()),
        );
        break;
      case 9:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const ManageBannersPage()),
        );
        break;
      case 10: // Assignments
      case 11: // Timetable
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Module coming soon!")),
        );
        break;
    }
  }



  // Enhanced service configuration
  Map<String, dynamic> _getServiceConfig(int serviceKey) {
    switch (serviceKey) {
      case 0: // Add Bus
        return {
          'gradientColors': [const Color(0xFF667EEA), const Color(0xFF764BA2)],
          'accentColor': const Color(0xFF667EEA),
          'shadowColor': const Color(0xFF667EEA),
          'borderColor': const Color(0xFF667EEA),
        };
      case 1: // Add Bus Time
        return {
          'gradientColors': [const Color(0xFF48BB78), const Color(0xFF38A169)],
          'accentColor': const Color(0xFF48BB78),
          'shadowColor': const Color(0xFF48BB78),
          'borderColor': const Color(0xFF48BB78),
        };
      case 2: // View Buses
        return {
          'gradientColors': [const Color(0xFFED8936), const Color(0xFFDD6B20)],
          'accentColor': const Color(0xFFED8936),
          'shadowColor': const Color(0xFFED8936),
          'borderColor': const Color(0xFFED8936),
        };
      case 3: // View Bus Times
        return {
          'gradientColors': [const Color(0xFF9F7AEA), const Color(0xFF805AD5)],
          'accentColor': const Color(0xFF9F7AEA),
          'shadowColor': const Color(0xFF9F7AEA),
          'borderColor': const Color(0xFF9F7AEA),
        };
      case 4: // Profile
        return {
          'gradientColors': [const Color(0xFF4FD1C7), const Color(0xFF38B2AC)],
          'accentColor': const Color(0xFF4FD1C7),
          'shadowColor': const Color(0xFF4FD1C7),
          'borderColor': const Color(0xFF4FD1C7),
        };
      case 5: // Seat Reservation
        return {
          'gradientColors': [const Color(0xFF3B82F6), const Color(0xFF1D4ED8)],
          'accentColor': const Color(0xFF3B82F6),
          'shadowColor': const Color(0xFF3B82F6),
          'borderColor': const Color(0xFF3B82F6),
        };
      case 7: // Routes
        return {
          'gradientColors': [const Color(0xFFF093FB), const Color(0xFFF5576C)],
          'accentColor': const Color(0xFFF093FB),
          'shadowColor': const Color(0xFFF093FB),
          'borderColor': const Color(0xFFF093FB),
        };
      case 8: // Stops
        return {
          'gradientColors': [const Color(0xFFFA709A), const Color(0xFFFEE140)],
          'accentColor': const Color(0xFFFA709A),
          'shadowColor': const Color(0xFFFA709A),
          'borderColor': const Color(0xFFFA709A),
        };
      case 9: // Banners
        return {
          'gradientColors': [const Color(0xFF4FACFE), const Color(0xFF00F2FE)],
          'accentColor': const Color(0xFF4FACFE),
          'shadowColor': const Color(0xFF4FACFE),
          'borderColor': const Color(0xFF4FACFE),
        };
      case 10: // Assignments
        return {
          'gradientColors': [const Color(0xFF43E97B), const Color(0xFF38F9D7)],
          'accentColor': const Color(0xFF43E97B),
          'shadowColor': const Color(0xFF43E97B),
          'borderColor': const Color(0xFF43E97B),
        };
      case 11: // Timetable
        return {
          'gradientColors': [const Color(0xFFCD9CF2), const Color(0xFFF6F3FF)],
          'accentColor': const Color(0xFFCD9CF2),
          'shadowColor': const Color(0xFFCD9CF2),
          'borderColor': const Color(0xFFCD9CF2),
        };
      default:
        return {
          'gradientColors': [const Color(0xFFA0AEC0), const Color(0xFF718096)],
          'accentColor': const Color(0xFFA0AEC0),
          'shadowColor': const Color(0xFFA0AEC0),
          'borderColor': const Color(0xFFA0AEC0),
        };
    }
  }
}
