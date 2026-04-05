import 'package:TimeKeeperLK/constants.dart';
import 'package:awesome_dialog/awesome_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:logger/logger.dart';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class AddBusPage extends StatefulWidget {
  const AddBusPage({super.key});

  @override
  State<AddBusPage> createState() => _AddBusPageState();
}

class _AddBusPageState extends State<AddBusPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _busNameController = TextEditingController();
  final TextEditingController _busNumberController = TextEditingController();
  final TextEditingController _contactController = TextEditingController();
  final TextEditingController _whatsappController = TextEditingController();


  List<dynamic> routes = [];
  Map<String, dynamic>? selectedRoute;
  bool isLoading = true;

  String? selectedTransportType;
  final List<Map<String, String>> transportTypes = [
    {"value": "Normal",  "label_en": "Normal", "label_si": "සාමාන්‍ය"},
    {"value": "Semi Luxury",  "label_en": "Semi Luxury", "label_si": "අර්ධ සුඛෝපභෝගී"},
    {"value": "Luxury",  "label_en": "Luxury", "label_si": "සුඛෝපභෝගී"},
    {"value": "SLTB Normal",  "label_en": "SLTB", "label_si": "ලං.ග.ම."},
    {"value": "SLTB SEMI LUXURY",  "label_en": "SLTB SEMI LUXURY", "label_si": "ලං.ග.ම. අර්ධ සුඛෝපභෝගී"},
    {"value": "SLTB Luxury",  "label_en": "SLTB Luxury", "label_si": "ලං.ග.ම. සුඛෝපභෝගී"},

  ];

  // Add this for seat structures
  final List<Map<String, dynamic>> seatStructures = [
    {"id": 1, "label": "3×2 - 54 seats", "seatCount": 54},
    {"id": 2, "label": "2×2 - 51 seats", "seatCount": 51},
    {"id": 3, "label": "2* - 49 seats", "seatCount": 49},
  ];
  int? selectedSeatStructureId;
  bool _seatBookingEnabled = false;

  // Get seatCount based on selected structure
  int get seatCountFromStructure {
    if (selectedSeatStructureId == null) return 0;
    final structure = seatStructures.firstWhere(
      (s) => s['id'] == selectedSeatStructureId,
      orElse: () => {'seatCount': 0},
    );
    return (structure['seatCount'] ?? 0) as int;
  }

  @override
  void initState() {
    super.initState();
    fetchRoutes();
  }

  Future<void> fetchRoutes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.get('userId');
      final response = await http.get(
        Uri.parse('$importurl/get-routs-timekeeper/$userId'),
      );
      if (response.statusCode == 200) {
        setState(() {
          routes = json.decode(response.body);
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

  Future<void> _saveBus() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();

      final int seatCount = seatCountFromStructure;

      final bodyData = {
        'route_num': selectedRoute!['route_num'],
        'route_id': selectedRoute!['id'],
        'transport_type_id': transportTypes.firstWhere(
              (type) => type['value'] == selectedTransportType,
          orElse: () => {'id': ''},
        )['id'],
        'transport_type': selectedTransportType,
        'transport_name': _busNameController.text,
        'vehicle_number': _busNumberController.text,
        'mobile': _contactController.text,
        'time_keeper_id': prefs.get('userId'),
        'seat_type_id': selectedSeatStructureId,
        'seat_count': seatCount,
        'has_booking_facility': _seatBookingEnabled ? 1 : 0,
      };

      Logger().i('Sending bus data: $bodyData');

      final url = Uri.parse("$importurl/add-bus");
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: json.encode(bodyData),
      );

      Logger().i('Response status: ${response.statusCode}');
      Logger().i('Response body: ${response.body}');
      if (response.statusCode == 200) {
        // Parse response if needed later
        bool isEnglish = Localizations.localeOf(context).languageCode == 'en';

        AwesomeDialog(
          context: context,
          dialogType: DialogType.noHeader,
          animType: AnimType.rightSlide,
          title: isEnglish ? 'Success' : 'සාර්ථකයි',
          desc: isEnglish
              ? 'Bus added successfully'
              : 'බස් රථය සාර්ථකව එකතු කරන ලදී',
          autoHide: const Duration(seconds: 2),
          autoDismiss: true,
          btnOkColor: Colors.green,
          btnOkOnPress: () {},
        ).show();
        // Clear form after successful save
        _clearForm();
      } else {
        print('Error fetching routes: $response');
        throw Exception('Failed to save bus');
      }
    } catch (e) {
      bool isEnglish = Localizations.localeOf(context).languageCode == 'en';
      AwesomeDialog(
        context: context,
        dialogType: DialogType.error,
        animType: AnimType.rightSlide,
        title: isEnglish ? 'Failed' : 'අසාර්ථකයි',
        desc: isEnglish
            ? 'Failed to add bus'
            : 'බස් රථය එකතු කිරීම අසාර්ථක විය',
        btnOkOnPress: () {},
      ).show();
      print('Error saving bus: $e');
    }
  }

  void _clearForm() {
    setState(() {
      selectedRoute = null;
      selectedTransportType = null;
      selectedSeatStructureId = null; // <-- clear seat structure selection
      _seatBookingEnabled = false; // reset seat booking toggle
      _busNameController.clear();
      _busNumberController.clear();
      _contactController.clear();
      _whatsappController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    bool isEnglish = Localizations.localeOf(context).languageCode == 'en';

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A365D),
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC).withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.arrow_back_ios,
              color: Color(0xFFF8FAFC),
              size: 18,
            ),
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Column(
          children: [
            Text(
              isEnglish ? 'Add New Bus' : 'නව බස් රථයක් එක් කරන්න',
              style: const TextStyle(
                color: Color(0xFFF8FAFC),
                fontSize: 20,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
              ),
            ),
            Text(
              isEnglish ? 'Fill bus details below' : 'පහත බස් විස්තර පුරවන්න',
              style: const TextStyle(
                color: Color(0xFFF8FAFC),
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
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Professional header card


              // Route Selection with enhanced validation
              _buildSectionTitle(
                isEnglish ? 'Route Selection' : 'මාර්ග තේරීම',
                Icons.route,
              ),
              const SizedBox(height: 12),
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
                        )
                    );
                  },
                  suggestionsBuilder: (BuildContext context, SearchController controller) {
                    final filteredRoutes = routes.where((route) {
                      final routeText = '${isEnglish ? route['from_en'] : route['from_si']} ${isEnglish ? route['to_en'] : route['to_si']} ${route['route_num']}'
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
                            '${isEnglish ? route['from_en'] : route['from_si']} → ${isEnglish ? route['to_en'] : route['to_si']}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF1A365D),
                            ),
                          ),
                          subtitle: Text(
                            '${isEnglish ? "Route" : "මාර්ගය"}: ${route['route_num']}',
                            style: const TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 14,
                            ),
                          ),
                          onTap: () {
                            setState(() {
                              selectedRoute = route;
                            });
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

              // Transport Type
              _buildSectionTitle(
                isEnglish ? 'Transport Details' : 'ප්‍රවාහන විස්තර',
                Icons.settings,
              ),
              const SizedBox(height: 12),
              _buildEnhancedDropdown(
                value: selectedTransportType,
                label: isEnglish ? 'Transport Type' : 'ප්‍රවාහන වර්ගය',
                hint: isEnglish ? 'Select transport type' : 'ප්‍රවාහන වර්ගය තෝරන්න',
                icon: Icons.directions_bus_filled,
                items: transportTypes.map((type) {
                  return DropdownMenuItem(
                    value: type['value'],
                    child: Text(
                      isEnglish ? type['label_en']! : type['label_si']!,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  );
                }).toList(),
                onChanged: (String? newValue) {
                  setState(() {
                    selectedTransportType = newValue;
                  });
                },
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return isEnglish ? 'Please select transport type' : 'ප්‍රවාහන වර්ගය තෝරන්න';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 18),

              // Bus Name with enhanced validation
              _buildEnhancedTextField(
                controller: _busNameController,
                label: isEnglish ? 'Bus Name' : 'බස් රථයේ නම',
                hint: isEnglish ? 'Enter bus service name' : 'බස් සේවයේ නම ඇතුළත් කරන්න',
                icon: Icons.directions_bus,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return isEnglish ? 'Bus name is required' : 'බස් නම අවශ්‍යය';
                  }
                  if (value.length < 2) {
                    return isEnglish ? 'Bus name must be at least 2 characters' : 'බස් නම අක්ෂර 2ක් වත් විය යුතුය';
                  }
                  if (value.length > 50) {
                    return isEnglish ? 'Bus name cannot exceed 50 characters' : 'බස් නම අක්ෂර 50ට වඩා විය නොහැක';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 18),

              // Bus Number with enhanced validation
              _buildEnhancedTextField(
                controller: _busNumberController,
                label: isEnglish ? 'Vehicle Number' : 'වාහන අංකය',
                hint: 'XX-1234',
                icon: Icons.confirmation_number,
                maxLength: 7,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9-]')),
                  TextInputFormatter.withFunction((oldValue, newValue) {
                    String text = newValue.text.toUpperCase();
                    if (text.length == 2 && !text.contains('-')) {
                      text = '$text-';
                    }
                    return TextEditingValue(
                      text: text,
                      selection: TextSelection.collapsed(offset: text.length),
                    );
                  }),
                ],
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return isEnglish ? 'Vehicle number is required' : 'වාහන අංකය අවශ්‍යය';
                  }
                  if (!RegExp(r'^[A-Z]{2}-[0-9]{4}$').hasMatch(value)) {
                    return isEnglish
                        ? 'Format should be XX-1234 (2 letters, dash, 4 numbers)'
                        : 'ආකෘතිය XX-1234 විය යුතුය (අකුරු 2, ඉරක්, අංක 4)';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 18),

              // Contact Number with enhanced validation
              _buildEnhancedTextField(
                controller: _contactController,
                label: isEnglish ? 'Contact Number' : 'දුරකථන අංකය',
                hint: '0771234567',
                icon: Icons.phone,
                keyboardType: TextInputType.phone,
                maxLength: 10,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                ],
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return isEnglish ? 'Contact number is required' : 'දුරකථන අංකය අවශ්‍යය';
                  }
                  if (!RegExp(r'^0[0-9]{9}$').hasMatch(value)) {
                    return isEnglish
                        ? 'Enter valid 10 digit number starting with 0'
                        : '0 ගෙන් ආරම්භ වන ඉලක්කම් 10ක වලංගු අංකයක් ඇතුළත් කරන්න';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 18),

              // Seat Information
              _buildSectionTitle(
                isEnglish ? 'Seat Information' : 'ආසන තොරතුරු',
                Icons.event_seat,
              ),
              const SizedBox(height: 12),

              // Seat Structure Selection
              Container(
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
                    Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Text(
                        isEnglish ? 'Seat Structure (Optional)' : 'ආසන සැලැස්ම (විකල්ප)',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF1A365D).withOpacity(0.8),
                        ),
                      ),
                    ),
                    DropdownButtonFormField<int>(
                      value: selectedSeatStructureId,
                      items: seatStructures.map((structure) {
                        return DropdownMenuItem<int>(
                          value: structure['id'],
                          child: Text(structure['label']),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          selectedSeatStructureId = value;
                        });
                      },
                      decoration: InputDecoration(
                        hintText: isEnglish ? 'Select seat structure' : 'ආසන සැලැස්ම තෝරන්න',
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

                          // Enable Seat Booking switch
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: const Color(0xFFE2E8F0), width: 1.5),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.03),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: SwitchListTile(
                              value: _seatBookingEnabled,
                              onChanged: (val) => setState(() => _seatBookingEnabled = val),
                              activeColor: const Color(0xFF1A365D),
                              title: Text(
                                isEnglish ? 'Enable seat booking' : 'ආසන වෙන් කිරීම මෙහෙයුම සක්‍රීය කරන්න',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF1A365D),
                                ),
                              ),
                              subtitle: Text(
                                isEnglish
                                    ? 'Allow reservations per seat for this bus'
                                    : 'මෙම බස් රිය සඳහා ආසන වෙන් කිරීම් ඉඩ දෙන්න',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                              secondary: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF1A365D).withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(Icons.event_seat, color: Color(0xFF1A365D)),
                              ),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            ),
                          ),

              const SizedBox(height: 32),

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: _buildActionButton(
                      onPressed: _clearForm,
                      label: 'Clear ',
                      icon: Icons.refresh,
                      isPrimary: false,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 1,
                    child: _buildActionButton(
                      onPressed: () {
                        if (_formKey.currentState!.validate() && selectedRoute != null) {
                          _saveBus();
                        } else if (selectedRoute == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                isEnglish
                                    ? 'Please select a route'
                                    : 'කරුණාකර මාර්ගයක් තෝරන්න',
                              ),
                              backgroundColor: const Color(0xFFEF4444),
                            ),
                          );
                        }
                      },
                      label: isEnglish ? 'Add Bus' : 'බස්රථයක් එක් කරන්න',
                      icon: Icons.save,
                      isPrimary: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _busNameController.dispose();
    _busNumberController.dispose();
    _contactController.dispose();
    _whatsappController.dispose();
    selectedRoute = null;
    selectedTransportType = null;
    super.dispose();
  }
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

// Enhanced TextField
Widget _buildEnhancedTextField({
  required TextEditingController controller,
  required String label,
  required String hint,
  required IconData icon,
  String? Function(String?)? validator,
  TextInputType? keyboardType,
  List<TextInputFormatter>? inputFormatters,
  int? maxLength,
}) {
  return TextFormField(
    controller: controller,
    keyboardType: keyboardType,
    inputFormatters: inputFormatters,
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
    validator: validator,
  );
}

// Enhanced Dropdown
Widget _buildEnhancedDropdown({
  required String? value,
  required String label,
  required String hint,
  required IconData icon,
  required List<DropdownMenuItem<String>> items,
  required ValueChanged<String?> onChanged,
  String? Function(String?)? validator,
}) {
  return DropdownButtonFormField<String>(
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

// Action Button
Widget _buildActionButton({
  required VoidCallback onPressed,
  required String label,
  required IconData icon,
  required bool isPrimary,
}) {
  return SizedBox(
    height: 56,
    child: isPrimary
        ? ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
      label: Text(
        label,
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
    )
        : OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
      label: Text(
        label,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFF1A365D),
        side: const BorderSide(
          color: Color(0xFF1A365D),
          width: 1.5,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    ),
  );
}
