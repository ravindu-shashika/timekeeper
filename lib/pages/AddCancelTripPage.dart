import 'package:TimeKeeperLK/constants.dart';
import 'package:flutter/material.dart';
import 'package:awesome_dialog/awesome_dialog.dart';
import 'package:http/http.dart' as http;
import 'package:logger/logger.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class AddCancelTripPage extends StatefulWidget {
  const AddCancelTripPage({super.key});

  @override
  State<AddCancelTripPage> createState() => _AddCancelTripPageState();
}

class _AddCancelTripPageState extends State<AddCancelTripPage> {
  final _formKey = GlobalKey<FormState>();
  // Route + bus
  Map<String, dynamic>? selectedRoute;
  Map<String, dynamic>? selectedBus;
  List<dynamic> routes = [];
  List<dynamic> buses = [];
  bool isLoading = true; // for initial routes
  bool isBusLoading = false;

  int _cancelType = 0; // 0: All Day, 1: Specific Turn, 2: Date Range
  DateTime? selectedDate;
  DateTimeRange? selectedRange;
  // Specific turn selection (multi-select)
  List<Map<String, dynamic>> turnOptions = [];
  List<int> selectedTimeIds = [];

  String? selectedReason;
  final List<Map<String, String>> reasons = [
    {"value": "breakdown", "label": "Break Down"},
    {"value": "special_hire", "label": "Special Hire"},
    {"value": "other", "label": "Other"},
  ];

  @override
  void initState() {
    super.initState();
    _fetchRoutes();
  }

  @override
  void dispose() {
    // Clear collections to release references
    routes.clear();
    buses.clear();
    turnOptions.clear();
    selectedTimeIds.clear();
    super.dispose();
  }

  Future<void> _fetchRoutes() async {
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
          isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching routes: $e');
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _fetchBusesForRoute(int routeId) async {
    setState(() {
      isBusLoading = true;
      buses = [];
      selectedBus = null;
      // reset turn selections
      turnOptions = [];
      selectedTimeIds = [];
    });
    try {
      final response = await http.get(Uri.parse('$importurl/load-buses/$routeId'));
      if (response.statusCode == 200) {
        setState(() {
          buses = json.decode(response.body);
          isBusLoading = false;
        });
      } else {
        setState(() { isBusLoading = false; });
      }
    } catch (e) {
      setState(() { isBusLoading = false; });
    }
  }

  Future<void> _fetchTurnsForBus(int busId) async {
    // Use bus details endpoint to get times/returntimes
    try {
      final resp = await http.get(Uri.parse('$importurl/get-busdet/$busId'));
      Logger().d(resp.body);
      if (resp.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(resp.body);
        final List<dynamic> times = data['times'] ?? [];
        final List<dynamic> returnTimes = data['returntimes'] ?? [];
        final List<Map<String, dynamic>> opts = [];
        for (final t in times) {
          opts.add({
            'id': t['id'],
            'label': 'Departure: ${t['departure_at'] ?? ''} → ${t['reach_at'] ?? ''}',
          });
        }
        for (final t in returnTimes) {
          opts.add({
            'id': t['id'],
            'label': 'Return: ${t['departure_at'] ?? ''} → ${t['reach_at'] ?? ''}',
          });
        }
        setState(() {
          turnOptions = opts;
          selectedTimeIds = [];
        });
      }
    } catch (_) {}
  }

  Future<void> _saveCancelTrip() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.get('userId');
        String? toYMD(DateTime? d) => d == null
          ? null
          : d.toLocal().toString().split(' ')[0];
        final String? cancelStart = _cancelType == 2
          ? toYMD(selectedRange?.start)
          : toYMD(selectedDate);
        final String? cancelEnd = _cancelType == 2
          ? toYMD(selectedRange?.end)
          : toYMD(selectedDate);

      final Map<String, dynamic> bodyData = {
        'route_id': selectedRoute?['id'],
        'transport_id': selectedBus?['id'],
        'cancel_type': _cancelType,
        'timekeeper_id': userId,
        'cancel_start_date': cancelStart,
        'cancel_end_date': cancelEnd,
        'time_id': _cancelType == 1 ? selectedTimeIds : null,
        'reason': selectedReason,
      };

      final response = await http.post(
        Uri.parse('$importurl/add-cancel-turn'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(bodyData),
      );
      Logger().d(response.body);
      if (response.statusCode == 200) {
        if (mounted) {
          AwesomeDialog(
            context: context,
          dialogType: DialogType.noHeader,
          animType: AnimType.rightSlide,
          title: 'Success',
          desc: 'Trip cancellation added successfully',
          autoHide: const Duration(seconds: 2),
          btnOkOnPress: () {},
        ).show();
        setState(() {
          selectedRoute = null;
          selectedBus = null;
          buses = [];
          _cancelType = 0;
          selectedDate = null;
          selectedRange = null;
          selectedTimeIds = [];
          turnOptions = [];
          selectedReason = null;
        });
        }
      } else {
        throw Exception('Failed to save cancellation');
      }
    } catch (e) {
      if (mounted) {
        AwesomeDialog(
          context: context,
        dialogType: DialogType.error,
        animType: AnimType.rightSlide,
        title: 'Failed',
        desc: 'Failed to add cancellation',
        btnOkOnPress: () {},
      ).show();
      }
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
              isEnglish ? 'Cancel Trip' : 'ගමන අවලංගු කරන්න',
              style: const TextStyle(
                color: Color(0xFF1A365D),
                fontSize: 20,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
              ),
            ),
            Text(
              isEnglish ? 'Cancel bus services and trips' : 'බස් සේවා සහ ගමන් අවලංගු කරන්න',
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
                    const SizedBox(height: 12),
                    _buildEnhancedDropdown<Map<String, dynamic>>(
                      value: selectedRoute,
                      label: isEnglish ? 'Select Route' : 'මාර්ගය තෝරන්න',
                      hint: isEnglish ? 'Choose a route from the list' : 'ලැයිස්තුවෙන් මාර්ගයක් තෝරන්න',
                      icon: Icons.route,
                      items: routes.map<DropdownMenuItem<Map<String, dynamic>>>((route) {
                        final title = '${route['from_en']} → ${route['to_en']}';
                        final sub = route['route_num']?.toString() ?? '';
                        return DropdownMenuItem(
                          value: route,
                          child: Text(
                            '$title ($sub)',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF1A365D),
                            ),
                          ),
                        );
                      }).toList(),
                      onChanged: (route) {
                        setState(() {
                          selectedRoute = route;
                        });
                        if (route != null) {
                          _fetchBusesForRoute(route['id']);
                        }
                      },
                      validator: (v) => v == null ? (isEnglish ? 'Route is required' : 'මාර්ගය අවශ්‍යය') : null,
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
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.03),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: const Center(child: CircularProgressIndicator()),
                            )
                          : _buildEnhancedDropdown<Map<String, dynamic>>(
                              value: selectedBus,
                              label: isEnglish ? 'Select Bus' : 'බස් රථය තෝරන්න',
                              hint: isEnglish ? 'Choose a bus from the list' : 'ලැයිස්තුවෙන් බස් රථයක් තෝරන්න',
                              icon: Icons.directions_bus_filled,
                              items: buses.map<DropdownMenuItem<Map<String, dynamic>>>(
                                (bus) => DropdownMenuItem(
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
                                ),
                              ).toList(),
                              onChanged: (bus) {
                                setState(() {
                                  selectedBus = bus;
                                });
                                if (bus != null && _cancelType == 1) {
                                  _fetchTurnsForBus(bus['id']);
                                }
                              },
                              validator: (v) => v == null ? (isEnglish ? 'Bus is required' : 'බස් රථය අවශ්‍යය') : null,
                            ),
                      const SizedBox(height: 12),
                    ],
                    const SizedBox(height: 24),
                    // Cancel Type Selection
                    if (selectedRoute != null && selectedBus != null) ...[
                      _buildSectionTitle(
                        isEnglish ? 'Cancellation Type' : 'අවලංගු කිරීමේ වර්ගය',
                        Icons.cancel_schedule_send,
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
                            RadioListTile<int>(
                              value: 0,
                              groupValue: _cancelType,
                              activeColor: const Color(0xFF1A365D),
                              title: Text(
                                isEnglish ? 'Mark All Day' : 'මුළු දිනයම ලකුණු කරන්න',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFF1A365D),
                                ),
                              ),
                              subtitle: Text(
                                isEnglish
                                    ? 'Cancel all trips for the selected date'
                                    : 'තෝරාගත් දිනයේ සියලුම ගමන් අවලංගු කරන්න',
                                style: const TextStyle(
                                  color: Color(0xFF64748B),
                                  fontSize: 12,
                                ),
                              ),
                              onChanged: (val) => setState(() {
                                _cancelType = val!;
                                selectedTimeIds = [];
                              }),
                            ),
                            if (_cancelType == 0)
                              Container(
                                margin: const EdgeInsets.all(16),
                                child: _buildDatePickerField(
                                  context: context,
                                  label: isEnglish ? 'Select Date' : 'දිනය තෝරන්න',
                                  date: selectedDate,
                                  onTap: () async {
                                    final picked = await showDatePicker(
                                      context: context,
                                      initialDate: DateTime.now(),
                                      firstDate: DateTime(2020),
                                      lastDate: DateTime(2030),
                                    );
                                    if (picked != null) setState(() => selectedDate = picked);
                                  },
                                  isRequired: true,
                                ),
                              ),
                    RadioListTile<int>(
                      value: 1,
                      groupValue: _cancelType,
                      title: const Text('Mark Specific Turn'),
                      onChanged: (val) {
                        setState(() {
                          _cancelType = val!;
                        });
                        if (selectedBus != null) {
                          _fetchTurnsForBus(selectedBus!['id']);
                        }
                      },
                    ),
                    if (_cancelType == 1)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Select Turns (multiple):', style: TextStyle(fontWeight: FontWeight.bold)),
                          ...turnOptions.map((t) {
                            final id = t['id'] as int?;
                            return CheckboxListTile(
                              value: id != null && selectedTimeIds.contains(id),
                              title: Text(t['label'] as String? ?? ''),
                              onChanged: (checked) {
                                if (id == null) return;
                                setState(() {
                                  if (checked == true) {
                                    selectedTimeIds.add(id);
                                  } else {
                                    selectedTimeIds.remove(id);
                                  }
                                });
                              },
                            );
                          }),
                          ListTile(
                            title: Text(selectedDate == null ? 'Pick Date' : 'Date: ${selectedDate!.toLocal().toString().split(' ')[0]}'),
                            trailing: const Icon(Icons.calendar_today),
                            onTap: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: DateTime.now(),
                                firstDate: DateTime(2020),
                                lastDate: DateTime(2030),
                              );
                              if (picked != null) setState(() => selectedDate = picked);
                            },
                          ),
                        ],
                      ),
                    RadioListTile<int>(
                      value: 2,
                      groupValue: _cancelType,
                      title: const Text('Mark Date Range'),
                      onChanged: (val) => setState(() { _cancelType = val!; selectedTimeIds = []; }),
                    ),
                    if (_cancelType == 2)
                      ListTile(
                        title: Text(selectedRange == null
                            ? 'Pick Date Range'
                            : 'Range: ${selectedRange!.start.toLocal().toString().split(' ')[0]} - ${selectedRange!.end.toLocal().toString().split(' ')[0]}'),
                        trailing: const Icon(Icons.date_range),
                        onTap: () async {
                          final picked = await showDateRangePicker(
                            context: context,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2030),
                          );
                          if (picked != null) setState(() => selectedRange = picked);
                        },
                      ),
                      const SizedBox(height: 24),
                      // Reason Selection
                      _buildSectionTitle(
                        isEnglish ? 'Cancellation Reason' : 'අවලංගු කිරීමේ හේතුව',
                        Icons.info_outline,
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
                          children: reasons.map((reason) => RadioListTile<String>(
                                value: reason['value']!,
                                groupValue: selectedReason,
                                activeColor: const Color(0xFF1A365D),
                                title: Text(
                                  reason['label']!,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w500,
                                    color: Color(0xFF1A365D),
                                  ),
                                ),
                                onChanged: (val) => setState(() => selectedReason = val),
                              )).toList(),
                        ),
                      ),
                                      
                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.save, size: 20),
                        label: Text(
                          isEnglish ? 'Save Cancellation' : 'අවලංගු කිරීම සුරකින්න',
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
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () {
                          if (selectedRoute == null || selectedBus == null || selectedReason == null) {
                            AwesomeDialog(
                              context: context,
                              dialogType: DialogType.warning,
                              animType: AnimType.rightSlide,
                              title: 'Incomplete',
                              desc: 'Please select route, bus and reason',
                              btnOkOnPress: () {},
                            ).show();
                            return;
                          }
                          if (_cancelType == 0 && selectedDate == null) {
                            AwesomeDialog(
                              context: context,
                              dialogType: DialogType.warning,
                              animType: AnimType.rightSlide,
                              title: 'Incomplete',
                              desc: 'Please pick a date for All Day',
                              btnOkOnPress: () {},
                            ).show();
                            return;
                          }
                          if (_cancelType == 1 && (selectedTimeIds.isEmpty || selectedDate == null)) {
                            AwesomeDialog(
                              context: context,
                              dialogType: DialogType.warning,
                              animType: AnimType.rightSlide,
                              title: 'Incomplete',
                              desc: 'Please pick a date and at least one turn',
                              btnOkOnPress: () {},
                            ).show();
                            return;
                          }
                          if (_cancelType == 2 && selectedRange == null) {
                            AwesomeDialog(
                              context: context,
                              dialogType: DialogType.warning,
                              animType: AnimType.rightSlide,
                              title: 'Incomplete',
                              desc: 'Please pick a date range',
                              btnOkOnPress: () {},
                            ).show();
                            return;
                          }
                          _saveCancelTrip();
                        },
                      ),
                    ),
                  ],
                ),
              ),
                    ],
           ], ),
          ),
    )
    );
  }

  // Helper method for section titles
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

  // Enhanced Dropdown
  Widget _buildEnhancedDropdown<T>({
    required T? value,
    required String label,
    required String hint,
    required IconData icon,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
    String? Function(T?)? validator,
  }) {
    return DropdownButtonFormField<T>(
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

  // Enhanced Date Picker Field
  Widget _buildDatePickerField({
    required BuildContext context,
    required String label,
    required DateTime? date,
    required VoidCallback onTap,
    bool isRequired = false,
  }) {
    bool isEnglish = Localizations.localeOf(context).languageCode == 'en';
    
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
                Icons.calendar_today,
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
                color: date == null && isRequired 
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
                  date != null 
                    ? date.toLocal().toString().split(' ')[0]
                    : (isEnglish ? 'Select Date' : 'දිනය තෝරන්න'),
                  style: TextStyle(
                    color: date == null && isRequired 
                      ? const Color(0xFFEF4444) 
                      : const Color(0xFF1A365D),
                    fontWeight: FontWeight.w500,
                    fontSize: 16,
                  ),
                ),
                Icon(
                  Icons.calendar_today,
                  color: date == null && isRequired 
                    ? const Color(0xFFEF4444) 
                    : const Color(0xFF1A365D),
                ),
              ],
            ),
          ),
        ),
        if (date == null && isRequired)
          Padding(
            padding: const EdgeInsets.only(top: 8, left: 12),
            child: Text(
              isEnglish ? 'Date selection is required' : 'දිනය තේරීම අවශ්‍යය',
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
