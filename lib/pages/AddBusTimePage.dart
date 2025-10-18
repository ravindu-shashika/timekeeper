import 'dart:convert';

import 'package:TimeKeeperLK/constants.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:logger/logger.dart';
import 'package:http/http.dart' as http;
import 'package:TimeKeeperLK/models/busroute.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:awesome_dialog/awesome_dialog.dart';

class BusRoute {
  final int id;
  final String routeNum;
  final String from_en;
  final String to_en;
  final String from_si;
  final String to_si;
  // ... other fields

  BusRoute({
    required this.id,
    required this.routeNum,
    required this.from_en,
    required this.to_en,
    required this.from_si,
    required this.to_si,
    // ... other fields
  });

  factory BusRoute.fromJson(Map<String, dynamic> json) {
    return BusRoute(
      id: json['id'],
      routeNum: json['routeNum'],
      from_en: json['from_en'],
      to_en: json['to_en'],
      from_si: json['from_si'],
      to_si: json['to_si'],
      // ... other fields
    );
  }
}

class AddBusTimePage extends StatefulWidget {
  const AddBusTimePage({super.key});

  @override
  _AddBusTimePageState createState() => _AddBusTimePageState();
}

class _AddBusTimePageState extends State<AddBusTimePage> with TickerProviderStateMixin {
  List<dynamic> routes = [];
  List<BusRoute> busRoutes = [];
  List<dynamic> buses = [];
  dynamic selectedBus;
  bool isBusLoading = false;
  bool isLoading = true;

  // Add these controllers
  late TabController _tabController;
  final _formKey = GlobalKey<FormState>();
  Map<String, dynamic>? selectedRoute;
  TimeOfDay? departureFromStart;
  TimeOfDay? reachFromStart;
  TimeOfDay? departureFromEnd;
  TimeOfDay? reachFromEnd;
  TextEditingController notesFromStart = TextEditingController();
  TextEditingController notesFromEnd = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Initialize TabController with 2 tabs
    _tabController = TabController(length: 2, vsync: this);
    fetchRoutes(); // Add this line to fetch routes when page initializes
  }

  void _clearForm() {
    setState(() {
      selectedRoute = null;
      selectedBus = null;
      departureFromStart = null;
      reachFromStart = null;
      departureFromEnd = null;
      reachFromEnd = null;
      notesFromStart.clear();
      notesFromEnd.clear();
      buses = [];
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    notesFromStart.dispose();
    notesFromEnd.dispose();
    super.dispose();
  }

  Future<void> fetchRoutes() async {
    try {

      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.get('userId');
      final response = await http.get(
        Uri.parse('$importurl/get-routs-timekeeper/$userId'),
      );
      if (response.statusCode == 200) {
        final List<dynamic> responseData = json.decode(response.body);
        setState(() {
          routes = responseData;
          // Convert the API response to BusRoute objects
          busRoutes = responseData.map((route) => BusRoute(
            id: route['id'],
            routeNum: route['route_num'],
            from_en: route['from_en'],
            to_en: route['to_en'],
            from_si: route['from_si'],
            to_si: route['to_si'],
          )).toList();
          isLoading = false;
        });
      }
    } catch (e) {
      print('Error fetching routes: $e');
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> addBusTimeFrom() async {
    // Replace with your actual bus_id and route_id logic
    final busId = selectedBus['id'];
    final routeId = selectedRoute?['id'];
    final transportTypeId = selectedBus['transport_type_id'];
    bool isEnglish = Localizations.localeOf(context).languageCode == 'en';
    SharedPreferences prefs = await SharedPreferences.getInstance();

    if (departureFromStart == null || reachFromStart == null) {
      AwesomeDialog(
        context: context,
        dialogType: DialogType.warning,
        animType: AnimType.rightSlide,
        title: isEnglish ? 'Warning' : 'අවවාදය',
        desc: isEnglish ? 'Please select both times' : 'කරුණාකර වේලාවන් තෝරන්න',
        btnOkOnPress: () {},
      ).show();
      return;
    }

    // Format times as needed by backend (e.g., "HH:mm")
    String formatTime(TimeOfDay t) => t.format(context);

    final url = Uri.parse('$importurl/add-bustime');
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        'bus_id': busId,
        'route_id': routeId,
        'transport_type_id': transportTypeId,
        'departure_at': formatTime(departureFromStart!),
        'reach_at': formatTime(reachFromStart!),
        'time_keeper_id': prefs.get('userId'),
        'more_times': notesFromStart.text, // <-- send notes as more_times
      }),
    );

    if (response.statusCode == 200) {
      AwesomeDialog(
        context: context,
        dialogType: DialogType.success,
        animType: AnimType.rightSlide,
        title: isEnglish ? 'Success' : 'සාර්ථකයි',
        desc: isEnglish
            ? 'Bus times added successfully'
            : 'බස් වේලාවන් සාර්ථකව එකතු කරන ලදී',
        autoHide: const Duration(seconds: 2),
        autoDismiss: true,
        btnOkColor: Colors.green,
        btnOkOnPress: () {},
      ).show();
      _clearForm(); // <-- Clear all form data
    } else {
      AwesomeDialog(
        context: context,
        dialogType: DialogType.error,
        animType: AnimType.rightSlide,
        title: isEnglish ? 'Failed' : 'අසාර්ථකයි',
        desc: isEnglish
            ? 'Failed to add times'
            : 'වේලාවන් එකතු කිරීම අසාර්ථකයි',
        btnOkOnPress: () {},
      ).show();
    }
  }

  Future<void> addBusReturnTime() async {
    final busId = selectedBus['id'];
    final routeId = selectedRoute?['id'];
    final transportTypeId = selectedBus['transport_type_id'];
    bool isEnglish = Localizations.localeOf(context).languageCode == 'en';
    SharedPreferences prefs = await SharedPreferences.getInstance();

    if (departureFromEnd == null || reachFromEnd == null) {
      AwesomeDialog(
        context: context,
        dialogType: DialogType.warning,
        animType: AnimType.rightSlide,
        title: isEnglish ? 'Warning' : 'අවවාදය',
        desc: isEnglish ? 'Please select both times' : 'කරුණාකර වේලාවන් තෝරන්න',
        btnOkOnPress: () {},
      ).show();
      return;
    }

    // Format times as needed by backend (e.g., "HH:mm")
    String formatTime(TimeOfDay t) => t.format(context);

    final url = Uri.parse('$importurl/add-busreturn-time');
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        'bus_id': busId,
        'route_id': routeId,
        'transport_type_id': transportTypeId,
        'departure_at': formatTime(departureFromEnd!),
        'reach_at': formatTime(reachFromEnd!),
        'time_keeper_id': prefs.get('userId'),
        'more_times': notesFromEnd.text,
      }),
    );
    Logger().d('Response: ${response.body}');
    Logger().d('Status Code: ${response.statusCode}');
    if (response.statusCode == 200) {
      AwesomeDialog(
        context: context,
        dialogType: DialogType.success,
        animType: AnimType.rightSlide,
        title: isEnglish ? 'Success' : 'සාර්ථකයි',
        desc: isEnglish
            ? 'Return times added successfully'
            : 'ආපසු වේලාවන් සාර්ථකව එකතු කරන ලදී',
        autoHide: const Duration(seconds: 2),
        autoDismiss: true,
        btnOkColor: Colors.green,
        btnOkOnPress: () {},
      ).show();
      _clearForm(); // <-- Clear all form data
    } else {
      AwesomeDialog(
        context: context,
        dialogType: DialogType.error,
        animType: AnimType.rightSlide,
        title: isEnglish ? 'Failed' : 'අසාර්ථකයි',
        desc: isEnglish
            ? 'Failed to add return times'
            : 'ආපසු වේලාවන් එකතු කිරීම අසාර්ථකයි',
        btnOkOnPress: () {},
      ).show();
    }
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
              isEnglish ? 'Add Bus Time' : 'බස් වේලාව එක් කරන්න',
              style: const TextStyle(
                color: Color(0xFF1A365D),
                fontSize: 20,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
              ),
            ),
            Text(
              isEnglish ? 'Set departure and arrival times' : 'පිටත්වීම සහ පැමිණීමේ වේලාවන් සකසන්න',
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
          ? Center(
              child: Container(
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF1A365D)),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      isEnglish ? 'Loading routes...' : 'මාර්ග පූරණය වෙමින්...',
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(15),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Professional header card
                    

                    // Route Selection
                    _buildSectionTitle(
                      isEnglish ? 'Route Selection' : 'මාර්ග තේරීම',
                      Icons.route,
                    ),
                    const SizedBox(height: 10),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: selectedRoute == null 
                            ? const Color(0xFFE2E8F0)
                            : const Color(0xFF1A365D).withOpacity(0.3),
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
                      child: SearchAnchor(
                        builder: (BuildContext context, SearchController controller) {
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                            child: SearchBar(
                              controller: controller,
                              backgroundColor: WidgetStateProperty.all(Colors.transparent),
                              elevation: WidgetStateProperty.all(0),
                              padding: const WidgetStatePropertyAll<EdgeInsets>(
                                EdgeInsets.symmetric(horizontal: 0),
                              ),
                              onTap: () {
                                controller.openView();
                              },
                              leading: Icon(
                                Icons.search,
                                color: selectedRoute == null 
                                  ? const Color(0xFF94A3B8)
                                  : const Color(0xFF1A365D),
                              ),
                              hintStyle: WidgetStateProperty.all(
                                const TextStyle(
                                  color: Color(0xFF94A3B8),
                                  fontSize: 16,
                                ),
                              ),
                              textStyle: WidgetStateProperty.all(
                                const TextStyle(
                                  color: Color(0xFF1A365D),
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              hintText: selectedRoute == null
                                  ? (isEnglish ? 'Search and select route' : 'මාර්ගය සොයා තෝරන්න')
                                  : '${isEnglish ? selectedRoute!['from_en'] : selectedRoute!['from_si']} → ${isEnglish ? selectedRoute!['to_en'] : selectedRoute!['to_si']}',
                            ),
                          );
                        },
                        suggestionsBuilder: (BuildContext context, SearchController controller) {
                          final filteredRoutes = busRoutes.where((route) {
                            final routeText = '${isEnglish ? route.from_en : route.from_si} ${isEnglish ? route.to_en : route.to_si} ${route.routeNum}'
                                .toLowerCase();
                            return routeText.contains(controller.text.toLowerCase());
                          }).toList();

                          return filteredRoutes.map<Widget>((route) {
                            return Container(
                              margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: const Color(0xFFE2E8F0)),
                              ),
                              child: ListTile(
                                leading: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF1A365D).withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(
                                    Icons.directions_bus,
                                    color: Color(0xFF1A365D),
                                    size: 20,
                                  ),
                                ),
                                title: Text(
                                  '${isEnglish ? route.from_en : route.from_si} → ${isEnglish ? route.to_en : route.to_si}',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF1A365D),
                                  ),
                                ),
                                subtitle: Text(
                                  '${isEnglish ? "Route" : "මාර්ගය"}: ${route.routeNum}',
                                  style: const TextStyle(
                                    color: Color(0xFF64748B),
                                    fontSize: 14,
                                  ),
                                ),
                                onTap: () async {
                                  setState(() {
                                    selectedRoute = {
                                      'from_en': route.from_en,
                                      'to_en': route.to_en,
                                      'from_si': route.from_si,
                                      'to_si': route.to_si,
                                      'id': route.id,
                                    };
                                    selectedBus = null;
                                    buses = [];
                                    isBusLoading = true;
                                  });
                                  final response = await http.get(
                                    Uri.parse('$importurl/load-buses/${route.id}'),
                                  );
                                  if (response.statusCode == 200) {
                                    setState(() {
                                      buses = json.decode(response.body);
                                      isBusLoading = false;
                                    });
                                  } else {
                                    setState(() {
                                      isBusLoading = false;
                                    });
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(isEnglish ? 'Failed to load buses' : 'බස් රථ ලබා ගැනීම අසාර්ථකයි')),
                                    );
                                  }
                                  controller.closeView(null);
                                },
                              ),
                            );
                          });
                        },
                      ),
                    ),
                    if (selectedRoute == null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8, left: 12),
                        child: Text(
                          isEnglish ? '* Route selection is required' : '* මාර්ග තේරීම අවශ්‍යය',
                          style: const TextStyle(
                            color: Color(0xFFEF4444),
                            fontSize: 12,
                          ),
                        ),
                      ),
                    const SizedBox(height: 24),

                    // Bus Selection
                    if (selectedRoute != null) ...[
                      _buildSectionTitle(
                        isEnglish ? 'Bus Selection' : 'බස් තේරීම',
                        Icons.directions_bus,
                      ),
                      const SizedBox(height: 12),
                      isBusLoading
                          ? Container(
                              padding: const EdgeInsets.all(32),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Center(child: CircularProgressIndicator()),
                            )
                          : _buildEnhancedDropdown(
                              value: selectedBus,
                              label: isEnglish ? 'Select Bus' : 'බස් රථය තෝරන්න',
                              hint: isEnglish ? 'Choose a bus from the list' : 'ලැයිස්තුවෙන් බස් රථයක් තෝරන්න',
                              icon: Icons.directions_bus_filled,
                              items: buses.map<DropdownMenuItem>((bus) {
                                return DropdownMenuItem(
                                  value: bus,
                                  child: Text(
                                    [
                                      bus['vehicle_number'] ?? '',
                                      isEnglish ? bus['transport_type'] : bus['transport_type_si'],
                                      isEnglish ? bus['transport_name'] : bus['transport_name_si'],
                                    ].where((e) => e != null && e.toString().trim().isNotEmpty).join(' - '),
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                );
                              }).toList(),
                              onChanged: (value) {
                                setState(() {
                                  selectedBus = value;
                                });
                              },
                              validator: (value) {
                                if (value == null) {
                                  return isEnglish ? 'Please select a bus' : 'කරුණාකර බස් රථයක් තෝරන්න';
                                }
                                return null;
                              },
                            ),
                      const SizedBox(height: 12),
                    ],

                    // Time Selection Tabs
                    if (selectedRoute != null && selectedBus != null) ...[
                      _buildSectionTitle(
                        isEnglish ? 'Time Schedule' : 'වේලා කාලසටහන',
                        Icons.schedule,
                      ),
                      const SizedBox(height: 12),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: const Color(0xFF1A365D).withOpacity(0.1),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1A365D).withOpacity(0.05),
                                borderRadius: const BorderRadius.only(
                                  topLeft: Radius.circular(16),
                                  topRight: Radius.circular(16),
                                ),
                              ),
                              child: TabBar(
                                controller: _tabController,
                                labelColor: const Color(0xFF1A365D),
                                unselectedLabelColor: const Color(0xFF64748B),
                                indicatorColor: const Color(0xFF1A365D),
                                indicatorWeight: 3,
                                labelStyle: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                                tabs: [
                                  Tab(
                                    text: isEnglish
                                        ? 'From ${selectedRoute!['from_en']}'
                                        : '${selectedRoute!['from_si']} සිට',
                                  ),
                                  Tab(
                                    text: isEnglish
                                        ? 'From ${selectedRoute!['to_en']}'
                                        : '${selectedRoute!['to_si']} සිට',
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(
                              height: 450,
                              child: TabBarView(
                                controller: _tabController,
                                children: [
                                  // From Starting Point Tab
                                  _buildTimeScheduleTab(
                                    isEnglish: isEnglish,
                                    departureTime: departureFromStart,
                                    reachTime: reachFromStart,
                                    notesController: notesFromStart,
                                    onDepartureTimeTap: () async {
                                      final t = await showTimePicker(
                                        context: context,
                                        initialTime: departureFromStart ?? TimeOfDay.now(),
                                      );
                                      if (t != null) setState(() => departureFromStart = t);
                                    },
                                    onReachTimeTap: () async {
                                      final t = await showTimePicker(
                                        context: context,
                                        initialTime: reachFromStart ?? TimeOfDay.now(),
                                      );
                                      if (t != null) setState(() => reachFromStart = t);
                                    },
                                    onSave: addBusTimeFrom,
                                    buttonLabel: isEnglish ? 'Add Time' : 'වේලාව එකතු කරන්න',
                                  ),

                                  // To End Point Tab
                                  _buildTimeScheduleTab(
                                    isEnglish: isEnglish,
                                    departureTime: departureFromEnd,
                                    reachTime: reachFromEnd,
                                    notesController: notesFromEnd,
                                    onDepartureTimeTap: () async {
                                      final t = await showTimePicker(
                                        context: context,
                                        initialTime: departureFromEnd ?? TimeOfDay.now(),
                                      );
                                      if (t != null) setState(() => departureFromEnd = t);
                                    },
                                    onReachTimeTap: () async {
                                      final t = await showTimePicker(
                                        context: context,
                                        initialTime: reachFromEnd ?? TimeOfDay.now(),
                                      );
                                      if (t != null) setState(() => reachFromEnd = t);
                                    },
                                    onSave: addBusReturnTime,
                                    buttonLabel: isEnglish ? 'Add Return Time' : 'ආපසු වේලාව එකතු කරන්න',
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
    );
  }

  // Helper method for section titles (same as AddBusPage)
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

  // Enhanced Dropdown (same as AddBusPage)
  Widget _buildEnhancedDropdown({
    required dynamic value,
    required String label,
    required String hint,
    required IconData icon,
    required List<DropdownMenuItem> items,
    required ValueChanged onChanged,
    String? Function(dynamic)? validator,
  }) {
    return DropdownButtonFormField(
      value: value,
      items: items,
      onChanged: onChanged,
      validator: validator,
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
        labelStyle: const TextStyle(
          color: Color(0xFF64748B),
          fontSize: 14,
        ),
        hintStyle: const TextStyle(
          color: Color(0xFF94A3B8),
          fontSize: 16,
        ),
      ),
    );
  }

  // Time Schedule Tab Builder
  Widget _buildTimeScheduleTab({
    required bool isEnglish,
    required TimeOfDay? departureTime,
    required TimeOfDay? reachTime,
    required TextEditingController notesController,
    required VoidCallback onDepartureTimeTap,
    required VoidCallback onReachTimeTap,
    required VoidCallback onSave,
    required String buttonLabel,
  }) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [


          // Departure Time
          _buildTimePickerField(
            context: context,
            label: isEnglish ? 'Departure Time' : 'පිටත් වීමේ වේලාව',
            time: departureTime,
            onTap: onDepartureTimeTap,
            isRequired: true,
          ),
          const SizedBox(height: 10),

          // Reach Time
          _buildTimePickerField(
            context: context,
            label: isEnglish ? 'Arrival Time' : 'ළඟා වීමේ වේලාව',
            time: reachTime,
            onTap: onReachTimeTap,
            isRequired: true,
          ),
          const SizedBox(height: 10),

          // Notes
          TextFormField(
            controller: notesController,
            maxLines: 2,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Color(0xFF1A365D),
            ),
            decoration: InputDecoration(
              labelText: isEnglish ? 'Additional Notes' : 'අමතර සටහන්',
              hintText: isEnglish ? 'Enter any additional information' : 'අමතර තොරතුරු ඇතුළත් කරන්න',
              prefixIcon: Container(
                margin: const EdgeInsets.all(12),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A365D).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.note_add,
                  color: Color(0xFF1A365D),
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
              labelStyle: const TextStyle(
                color: Color(0xFF64748B),
                fontSize: 14,
              ),
              hintStyle: const TextStyle(
                color: Color(0xFF94A3B8),
                fontSize: 16,
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Save Button
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: () {
                if (departureTime == null || reachTime == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(isEnglish
                          ? 'Please select both departure and arrival times'
                          : 'කරුණාකර පිටත්වීම සහ පැමිණීමේ වේලාවන් තෝරන්න'),
                      backgroundColor: const Color(0xFFEF4444),
                    ),
                  );
                  return;
                }
                onSave();
              },
              icon: const Icon(Icons.save, size: 20),
              label: Text(
                buttonLabel,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1A365D),
                foregroundColor: Colors.white,
                elevation: 3,
                shadowColor: const Color(0xFF1A365D).withOpacity(0.3),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Enhanced Time Picker Field
  Widget _buildTimePickerField({
    required BuildContext context,
    required String label,
    required TimeOfDay? time,
    required VoidCallback onTap,
    bool isRequired = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFF1A365D).withOpacity(0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Icon(
                Icons.access_time,
                size: 12,
                color: Color(0xFF1A365D),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1A365D),
              ),
            ),
            if (isRequired)
              const Text(
                ' *',
                style: TextStyle(
                  color: Color(0xFFEF4444),
                  fontSize: 14,
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: onTap,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(
                color: time == null && isRequired 
                  ? const Color(0xFFEF4444) 
                  : const Color(0xFFE2E8F0),
                width: 1.5,
              ),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  time?.format(context) ?? 'Select Time',
                  style: TextStyle(
                    color: time == null && isRequired 
                      ? const Color(0xFFEF4444) 
                      : const Color(0xFF1A365D),
                    fontWeight: FontWeight.w500,
                    fontSize: 16,
                  ),
                ),
                Icon(
                  Icons.schedule,
                  color: time == null && isRequired 
                    ? const Color(0xFFEF4444) 
                    : const Color(0xFF1A365D),
                ),
              ],
            ),
          ),
        ),
        if (time == null && isRequired)
          Padding(
            padding: const EdgeInsets.only(top: 8, left: 12),
            child: Text(
              'Time selection is required',
              style: const TextStyle(
                color: Color(0xFFEF4444),
                fontSize: 12,
              ),
            ),
          ),
      ],
    );
  }
}
