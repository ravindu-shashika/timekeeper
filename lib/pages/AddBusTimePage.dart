import 'dart:convert';

import 'package:TimeKeeperLK/constants.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:logger/logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BusRoute {
  final int id;
  final String routeNum;
  final String from_en;
  final String to_en;
  final String from_si;
  final String to_si;

  BusRoute({
    required this.id,
    required this.routeNum,
    required this.from_en,
    required this.to_en,
    required this.from_si,
    required this.to_si,
  });

  factory BusRoute.fromJson(Map<String, dynamic> json) {
    return BusRoute(
      id: json['id'],
      routeNum: json['routeNum'],
      from_en: json['from_en'],
      to_en: json['to_en'],
      from_si: json['from_si'],
      to_si: json['to_si'],
    );
  }
}

class AddBusTimePage extends StatefulWidget {
  const AddBusTimePage({super.key});

  @override
  _AddBusTimePageState createState() => _AddBusTimePageState();
}

class _AddBusTimePageState extends State<AddBusTimePage>
    with TickerProviderStateMixin {
  List<dynamic> routes = [];
  List<BusRoute> busRoutes = [];
  List<dynamic> buses = [];
  dynamic selectedBus;
  bool isBusLoading = false;
  bool isLoading = true;

  late TabController _tabController;
  Map<String, dynamic>? selectedRoute;

  TimeOfDay? departureFromStart;
  TimeOfDay? reachFromStart;
  TimeOfDay? departureFromStart2;
  TimeOfDay? reachFromStart2;

  TimeOfDay? departureFromEnd;
  TimeOfDay? reachFromEnd;
  TimeOfDay? departureFromEnd2;
  TimeOfDay? reachFromEnd2;

  TextEditingController notesFromStart = TextEditingController();
  TextEditingController notesFromEnd = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    fetchRoutes();
  }

  void _clearForm() {
    setState(() {
      selectedRoute = null;
      selectedBus = null;
      departureFromStart = null;
      reachFromStart = null;
      departureFromStart2 = null;
      reachFromStart2 = null;
      departureFromEnd = null;
      reachFromEnd = null;
      departureFromEnd2 = null;
      reachFromEnd2 = null;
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
          busRoutes = responseData
              .map((route) => BusRoute(
                    id: route['id'],
                    routeNum: route['route_num'],
                    from_en: route['from_en'],
                    to_en: route['to_en'],
                    from_si: route['from_si'],
                    to_si: route['to_si'],
                  ))
              .toList();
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
    final busId = selectedBus['id'];
    final routeId = selectedRoute?['id'];
    final transportTypeId = selectedBus['transport_type_id'];
    bool isEnglish = Localizations.localeOf(context).languageCode == 'en';
    SharedPreferences prefs = await SharedPreferences.getInstance();

    if (departureFromStart == null || reachFromStart == null) {
      _showError(isEnglish
          ? 'Please select times for row 1'
          : 'කරුණාකර පළමු පේළියේ වේලාවන් තෝරන්න');
      return;
    }

    String formatTime(TimeOfDay t) => t.format(context);

    // Build times array
    List<Map<String, String>> times = [
      {
        'departure_at': formatTime(departureFromStart!),
        'reach_at': formatTime(reachFromStart!),
      }
    ];

    // Add second time if available
    if (departureFromStart2 != null && reachFromStart2 != null) {
      times.add({
        'departure_at': formatTime(departureFromStart2!),
        'reach_at': formatTime(reachFromStart2!),
      });
    }

    final url = Uri.parse('$importurl/add-bustime');
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        'bus_id': busId,
        'route_id': routeId,
        'transport_type_id': transportTypeId,
        'time_keeper_id': prefs.get('userId'),
        'times': times,
        'notes': notesFromStart.text.isNotEmpty ? notesFromStart.text : null,
      }),
    );

    if (response.statusCode == 200) {
      _showSuccess(isEnglish);
      _clearForm();
    } else {
      _showError(
          isEnglish ? 'Failed to add times' : 'වේලාවන් එකතු කිරීම අසාර්ථකයි');
    }
  }

  Future<void> addBusReturnTime() async {
    final busId = selectedBus['id'];
    final routeId = selectedRoute?['id'];
    final transportTypeId = selectedBus['transport_type_id'];
    bool isEnglish = Localizations.localeOf(context).languageCode == 'en';
    SharedPreferences prefs = await SharedPreferences.getInstance();

    if (departureFromEnd == null || reachFromEnd == null) {
      _showError(isEnglish
          ? 'Please select times for row 1'
          : 'කරුණාකර පළමු පේළියේ වේලාවන් තෝරන්න');
      return;
    }

    String formatTime(TimeOfDay t) => t.format(context);

    // Build times array
    List<Map<String, String>> times = [
      {
        'departure_at': formatTime(departureFromEnd!),
        'reach_at': formatTime(reachFromEnd!),
      }
    ];

    // Add second time if available
    if (departureFromEnd2 != null && reachFromEnd2 != null) {
      times.add({
        'departure_at': formatTime(departureFromEnd2!),
        'reach_at': formatTime(reachFromEnd2!),
      });
    }

    final url = Uri.parse('$importurl/add-busreturn-time');
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        'bus_id': busId,
        'route_id': routeId,
        'transport_type_id': transportTypeId,
        'time_keeper_id': prefs.get('userId'),
        'times': times,
        'notes': notesFromEnd.text.isNotEmpty ? notesFromEnd.text : null,
      }),
    );

    if (response.statusCode == 200) {
      _showSuccess(isEnglish);
      _clearForm();
    } else {
      _showError(isEnglish
          ? 'Failed to add return times'
          : 'ආපසු වේලාවන් එකතු කිරීම අසාර්ථකයි');
    }
  }

  void _showSuccess(bool isEnglish) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white),
            const SizedBox(width: 12),
            Text(isEnglish
                ? 'Times added successfully!'
                : 'වේලාවන් සාර්ථකව එකතු කරන ලදී!'),
          ],
        ),
        backgroundColor: const Color(0xFF10B981),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.info_outline_rounded, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: const Color(0xFFEF4444),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isEnglish = Localizations.localeOf(context).languageCode == 'en';
    final size = MediaQuery.of(context).size;
    final padding = MediaQuery.of(context).padding;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: _buildAppBar(isEnglish),
      body: isLoading
          ? _buildLoadingState(isEnglish)
          : _buildMainContent(isEnglish, size, padding),
    );
  }

  PreferredSizeWidget _buildAppBar(bool isEnglish) {
    return AppBar(
      toolbarHeight: 70,
      backgroundColor: Colors.white,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      leading: Padding(
        padding: const EdgeInsets.only(left: 8),
        child: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF1A365D).withOpacity(0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: Color(0xFF1A365D),
              size: 20,
            ),
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      title: Text(
        isEnglish ? 'Add Bus Schedule' : 'බස් වේලාව එක් කරන්න',
        style: const TextStyle(
          color: Color(0xFF1E293B),
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
        ),
      ),
      centerTitle: true,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(
          height: 1,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.transparent,
                const Color(0xFFE2E8F0),
                Colors.transparent,
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingState(bool isEnglish) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF1A365D).withOpacity(0.08),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF1A365D)),
              strokeWidth: 3,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            isEnglish ? 'Loading...' : 'පූරණය වෙමින්...',
            style: const TextStyle(
              color: Color(0xFF64748B),
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainContent(bool isEnglish, Size size, EdgeInsets padding) {
    final availableHeight = size.height - 70 - padding.top - padding.bottom;

    return SizedBox(
      height: availableHeight,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Route Selection
            _buildRouteSelection(isEnglish, size),
            SizedBox(height: size.height * 0.012),

            // Bus Selection
            if (selectedRoute != null) ...[
              _buildBusSelection(isEnglish, size),
              SizedBox(height: size.height * 0.012),
            ],

            // Time Schedule Tabs
            if (selectedRoute != null && selectedBus != null)
              Expanded(
                child: _buildTimeScheduleTabs(isEnglish),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildRouteSelection(bool isEnglish, Size size) {
    return Container(
      height: size.height * 0.085,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: selectedRoute == null
              ? const Color(0xFFE2E8F0)
              : const Color(0xFF1A365D).withOpacity(0.3),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1A365D).withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: SearchAnchor(
        builder: (context, controller) {
          return InkWell(
            onTap: () => controller.openView(),
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A365D).withOpacity(0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.route_rounded,
                      color: Color(0xFF1A365D),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          isEnglish ? 'Route' : 'මාර්ගය',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF64748B),
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          selectedRoute == null
                              ? (isEnglish ? 'Select route' : 'මාර්ගය තෝරන්න')
                              : '${isEnglish ? selectedRoute!['from_en'] : selectedRoute!['from_si']} → ${isEnglish ? selectedRoute!['to_en'] : selectedRoute!['to_si']}',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: selectedRoute == null
                                ? const Color(0xFF94A3B8)
                                : const Color(0xFF1E293B),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.search_rounded,
                    color: const Color(0xFF64748B),
                    size: 20,
                  ),
                ],
              ),
            ),
          );
        },
        suggestionsBuilder: (context, controller) {
          final filtered = busRoutes.where((route) {
            final text =
                '${isEnglish ? route.from_en : route.from_si} ${isEnglish ? route.to_en : route.to_si} ${route.routeNum}'
                    .toLowerCase();
            return text.contains(controller.text.toLowerCase());
          }).toList();

          return filtered.map((route) {
            return ListTile(
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A365D).withOpacity(0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.directions_bus_rounded,
                  color: Color(0xFF1A365D),
                  size: 20,
                ),
              ),
              title: Text(
                '${isEnglish ? route.from_en : route.from_si} → ${isEnglish ? route.to_en : route.to_si}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text('Route: ${route.routeNum}'),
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
                Logger().d('$importurl/load-buses/${route.id}');
                Logger().d('Buses response: ${response.body}');
                if (response.statusCode == 200) {
                  setState(() {
                    buses = json.decode(response.body);
                    isBusLoading = false;
                  });
                }
                controller.closeView(null);
              },
            );
          });
        },
      ),
    );
  }

  Widget _buildBusSelection(bool isEnglish, Size size) {
    return Container(
      height: size.height * 0.085,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: selectedBus == null
              ? const Color(0xFFE2E8F0)
              : const Color(0xFF1A365D).withOpacity(0.3),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1A365D).withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: isBusLoading
          ? const Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          : SearchAnchor(
              builder: (context, controller) {
                return InkWell(
                  onTap: () => controller.openView(),
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1A365D).withOpacity(0.08),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.directions_bus_rounded,
                            color: Color(0xFF1A365D),
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                isEnglish ? 'Bus' : 'බස්රථ',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF64748B),
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                selectedBus == null
                                    ? (isEnglish
                                        ? 'Select bus'
                                        : 'බස්රථය තෝරන්න')
                                    : '${selectedBus['vehicle_number']} - ${isEnglish ? selectedBus['transport_type'] : selectedBus['transport_type_si']}',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: selectedBus == null
                                      ? const Color(0xFF94A3B8)
                                      : const Color(0xFF1E293B),
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.search_rounded,
                          color: Color(0xFF64748B),
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                );
              },
              suggestionsBuilder: (context, controller) {
                final filtered = buses.where((bus) {
                  final text =
                      '${bus['vehicle_number']} ${bus['transport_type']}'
                          .toLowerCase();
                  return text.contains(controller.text.toLowerCase());
                }).toList();

                return filtered.map((bus) {
                  return ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1A365D).withOpacity(0.08),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.directions_bus_rounded,
                        color: Color(0xFF1A365D),
                        size: 20,
                      ),
                    ),
                    title: Text(
                      bus['vehicle_number'] ?? '',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      '${isEnglish ? bus['transport_type'] : bus['transport_type_si']}',
                    ),
                    onTap: () {
                      setState(() {
                        selectedBus = bus;
                      });
                      controller.closeView(null);
                    },
                  );
                });
              },
            ),
    );
  }

  Widget _buildTimeScheduleTabs(bool isEnglish) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1A365D).withOpacity(0.06),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
            ),
            child: TabBar(
              controller: _tabController,
              labelColor: Colors.white,
              unselectedLabelColor: const Color(0xFF64748B),
              indicator: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1A365D), Color(0xFF0F172A)],
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF1A365D).withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              indicatorSize: TabBarIndicatorSize.tab,
              labelStyle: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 12,
                letterSpacing: 0.3,
              ),
              tabs: [
                Tab(
                  height: 40,
                  text: isEnglish
                      ? 'From ${selectedRoute!['from_en']}'
                      : '${selectedRoute!['from_si']} සිට',
                ),
                Tab(
                  height: 40,
                  text: isEnglish
                      ? 'From ${selectedRoute!['to_en']}'
                      : '${selectedRoute!['to_si']} සිට',
                ),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildTimeScheduleForm(
                  isEnglish: isEnglish,
                  departureTime: departureFromStart,
                  reachTime: reachFromStart,
                  departureTime2: departureFromStart2,
                  reachTime2: reachFromStart2,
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
                  onDepartureTime2Tap: () async {
                    final t = await showTimePicker(
                      context: context,
                      initialTime: departureFromStart2 ?? TimeOfDay.now(),
                    );
                    if (t != null) setState(() => departureFromStart2 = t);
                  },
                  onReachTime2Tap: () async {
                    final t = await showTimePicker(
                      context: context,
                      initialTime: reachFromStart2 ?? TimeOfDay.now(),
                    );
                    if (t != null) setState(() => reachFromStart2 = t);
                  },
                  onSave: addBusTimeFrom,
                  buttonLabel: isEnglish ? 'Add Schedule' : 'එකතු කරන්න',
                ),
                _buildTimeScheduleForm(
                  isEnglish: isEnglish,
                  departureTime: departureFromEnd,
                  reachTime: reachFromEnd,
                  departureTime2: departureFromEnd2,
                  reachTime2: reachFromEnd2,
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
                  onDepartureTime2Tap: () async {
                    final t = await showTimePicker(
                      context: context,
                      initialTime: departureFromEnd2 ?? TimeOfDay.now(),
                    );
                    if (t != null) setState(() => departureFromEnd2 = t);
                  },
                  onReachTime2Tap: () async {
                    final t = await showTimePicker(
                      context: context,
                      initialTime: reachFromEnd2 ?? TimeOfDay.now(),
                    );
                    if (t != null) setState(() => reachFromEnd2 = t);
                  },
                  onSave: addBusReturnTime,
                  buttonLabel: isEnglish ? 'Add Return' : 'ආපසු එකතු',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeScheduleForm({
    required bool isEnglish,
    required TimeOfDay? departureTime,
    required TimeOfDay? reachTime,
    required TimeOfDay? departureTime2,
    required TimeOfDay? reachTime2,
    required TextEditingController notesController,
    required VoidCallback onDepartureTimeTap,
    required VoidCallback onReachTimeTap,
    required VoidCallback onDepartureTime2Tap,
    required VoidCallback onReachTime2Tap,
    required VoidCallback onSave,
    required String buttonLabel,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Time Row 1
              Row(
                children: [
                  Expanded(
                    child: _buildTimePicker(
                      context,
                      isEnglish ? 'Departure' : 'පිටත්වීම',
                      departureTime,
                      onDepartureTimeTap,
                      true,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildTimePicker(
                      context,
                      isEnglish ? 'Arrival' : 'පැමිණීම',
                      reachTime,
                      onReachTimeTap,
                      true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Time Row 2
              Row(
                children: [
                  Expanded(
                    child: _buildTimePicker(
                      context,
                      isEnglish ? 'Departure 2' : 'පිටත්වීම 2',
                      departureTime2,
                      onDepartureTime2Tap,
                      false,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildTimePicker(
                      context,
                      isEnglish ? 'Arrival 2' : 'පැමිණීම 2',
                      reachTime2,
                      onReachTime2Tap,
                      false,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Notes
              Expanded(
                child: TextField(
                  controller: notesController,
                  maxLines: null,
                  expands: true,
                  textAlignVertical: TextAlignVertical.top,
                  style: const TextStyle(fontSize: 13),
                  decoration: InputDecoration(
                    hintText: isEnglish ? 'Notes (optional)' : 'සටහන් (විකල්ප)',
                    hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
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
                      borderSide:
                          const BorderSide(color: Color(0xFF1A365D), width: 2),
                    ),
                    contentPadding: const EdgeInsets.all(12),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Submit Button
              Container(
                width: double.infinity,
                height: 48,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1A365D), Color(0xFF0F172A)],
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF1A365D).withOpacity(0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      if (departureTime == null || reachTime == null) {
                        _showError(isEnglish
                            ? 'Please select required times'
                            : 'කරුණාකර අවශ්‍ය වේලාවන් තෝරන්න');
                        return;
                      }
                      onSave();
                    },
                    borderRadius: BorderRadius.circular(14),
                    child: Center(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.check_circle_rounded,
                              color: Colors.white, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            buttonLabel,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTimePicker(
    BuildContext context,
    String label,
    TimeOfDay? time,
    VoidCallback onTap,
    bool isRequired,
  ) {
    final hasValue = time != null;
    final showError = isRequired && !hasValue;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 6),
          child: Row(
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: showError
                      ? const Color(0xFFEF4444)
                      : const Color(0xFF64748B),
                  letterSpacing: 0.3,
                ),
              ),
              if (isRequired) ...[
                const SizedBox(width: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEF4444).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text(
                    '*',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFEF4444),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              height: 50,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: hasValue
                    ? const Color(0xFF1A365D).withOpacity(0.03)
                    : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: showError
                      ? const Color(0xFFEF4444).withOpacity(0.4)
                      : hasValue
                          ? const Color(0xFF1A365D).withOpacity(0.3)
                          : const Color(0xFFE2E8F0),
                  width: 1.5,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    time?.format(context) ?? '--:--',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: hasValue ? FontWeight.w700 : FontWeight.w500,
                      color: hasValue
                          ? const Color(0xFF1E293B)
                          : const Color(0xFF94A3B8),
                      letterSpacing: 0.5,
                    ),
                  ),
                  Icon(
                    hasValue
                        ? Icons.schedule_rounded
                        : Icons.access_time_outlined,
                    size: 18,
                    color: showError
                        ? const Color(0xFFEF4444)
                        : hasValue
                            ? const Color(0xFF1A365D)
                            : const Color(0xFF94A3B8),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
