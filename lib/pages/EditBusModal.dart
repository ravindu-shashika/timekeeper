import 'package:TimeKeeperLK/constants.dart';
import 'package:TimeKeeperLK/models/bus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:logger/logger.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:awesome_dialog/awesome_dialog.dart';

class EditBusModal extends StatefulWidget {
  final Bus bus;
  const EditBusModal({super.key, required this.bus});

  @override
  State<EditBusModal> createState() => _EditBusModalState();
}

class _EditBusModalState extends State<EditBusModal> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _busNameController;
  late TextEditingController _busNumberController;
  late TextEditingController _contactController;

  String? selectedTransportType;
  Map<String, dynamic>? selectedRoute;
  List<dynamic> routes = [];
  bool isLoading = true;
  bool isUpdating = false;

  // Seat structure select + seat booking toggle
  final List<Map<String, dynamic>> seatStructures = const [
    {"id": 1, "label": "3×2 - 54 seats" },
    {"id": 2, "label": "2×2 - 51 seats"},
    {"id": 3, "label": "2x2 - 49 seats"},
  ];
  int? selectedSeatStructureId;
  bool _seatBookingEnabled = false;

  List<dynamic> transportTypes = [];

  @override
  void initState() {
    super.initState();
    _busNameController = TextEditingController(text: widget.bus.transportName);
    _busNumberController = TextEditingController(text: widget.bus.vehicleNumber);
    _contactController = TextEditingController(text: widget.bus.mobile);
    selectedTransportType = widget.bus.transportType;
    selectedSeatStructureId = widget.bus.seatTypeId;
    if (widget.bus.hasBookingFacility == 1) {
      _seatBookingEnabled = true;
    }
    fetchData();
  }

  Future<void> fetchData() async {
    setState(() => isLoading = true);
    try {
      await Future.wait([
        fetchRoutes(),
        fetchBusTypes(),
      ]);
    } catch (e) {
      Logger().e('Error fetching data: $e');
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  Future<void> fetchBusTypes() async {
    try {
      final response = await http.get(Uri.parse('$importurl/get-bus-types'));
      if (response.statusCode == 200) {
        setState(() {
          transportTypes = json.decode(response.body);
        });
      }
    } catch (e) {
      Logger().e('Error fetching bus types: $e');
    }
  }

  Future<void> fetchRoutes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.get('userId') ?? prefs.get('id');
      final response = await http.get(
        Uri.parse('$importurl/get-routs-timekeeper/$userId'),
      );
      if (response.statusCode == 200) {
        final List<dynamic> fetchedRoutes = json.decode(response.body);
        setState(() {
          routes = fetchedRoutes;
          selectedRoute = routes.firstWhere(
            (route) => route['id'] == widget.bus.routeId,
            orElse: () => null,
          );
        });
      }
    } catch (e) {
      Logger().e('Error fetching routes: $e');
    }
  }

  @override
  void dispose() {
    _busNameController.dispose();
    _busNumberController.dispose();
    _contactController.dispose();
    super.dispose();
  }

  Future<void> _updateBus() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      isUpdating = true;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final url = Uri.parse('$importurl/update-bus/${widget.bus.id}');
      Logger().i('Updating bus with ID: ${widget.bus.id}');
      // Determine seat_count to send based on selected structure (fallback to existing seatTypeId)
     
      
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'route_num': selectedRoute?['route_num'] ?? widget.bus.routeNum,
          'route_id': selectedRoute?['id'] ?? widget.bus.routeId,
          'transport_type': selectedTransportType,
          'transport_name': _busNameController.text,
          'bus_number': _busNumberController.text,
          'mobile': _contactController.text,
          'seat_type_id': selectedSeatStructureId,
          'has_booking_facility': _seatBookingEnabled ? 1 : 0,
          'time_keeper_id': prefs.get('userId') ?? prefs.get('id'),
        }),
      );

      bool isEnglish = Localizations.localeOf(context).languageCode == 'en';

      if (response.statusCode == 200) {
        if (mounted) {
          AwesomeDialog(
            context: context,
            dialogType: DialogType.success,
            animType: AnimType.rightSlide,
            title: isEnglish ? 'Success' : 'සාර්ථකයි',
            desc: isEnglish
                ? 'Bus details and seat information updated successfully'
                : 'බස් විස්තර සහ ආසන තොරතුරු සාර්ථකව යාවත්කාලීන කරන ලදී',
            autoHide: const Duration(seconds: 2),
            autoDismiss: true,
            btnOkColor: Colors.green,
            btnOkOnPress: () {},
          ).show().then((_) {
            if (mounted) Navigator.pop(context);
          });
        }
      } else {
        AwesomeDialog(
          context: context,
          dialogType: DialogType.error,
          animType: AnimType.rightSlide,
          title: isEnglish ? 'Failed' : 'අසාර්ථකයි',
          desc: isEnglish
              ? 'Failed to update bus'
              : 'බස් යාවත්කාලීන කිරීම අසාර්ථකයි',
          btnOkOnPress: () {},
        ).show();
      }
    } catch (e) {
      bool isEnglish = Localizations.localeOf(context).languageCode == 'en';
      AwesomeDialog(
        context: context,
        dialogType: DialogType.error,
        animType: AnimType.rightSlide,
        title: isEnglish ? 'Error' : 'දෝෂයක්',
        desc: isEnglish
            ? 'Error updating bus'
            : 'බස් යාවත්කාලීන කිරීමේදී දෝෂයක්',
        btnOkOnPress: () {},
      ).show();
    } finally {
      if (mounted) {
        setState(() {
          isUpdating = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isEnglish = Localizations.localeOf(context).languageCode == 'en';
    
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFF8FAFC),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      child: DraggableScrollableSheet(
        initialChildSize: 0.9,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) {
          return Stack(
            children: [
              // Main Content
              SingleChildScrollView(
                controller: scrollController,
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).viewInsets.bottom + 24,
                  left: 24,
                  right: 24,
                  top: 24,
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Professional Header
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(24),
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
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xFF1A365D), Color(0xFF2D5A87)],
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.edit,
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
                                    isEnglish ? 'Edit Bus Details' : 'බස් විස්තර සංස්කරණය',
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF1A365D),
                                    ),
                                  ),
                                  Text(
                                    isEnglish 
                                      ? 'Update bus information and settings'
                                      : 'බස් තොරතුරු සහ සැකසුම් යාවත්කාලීන කරන්න',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // Close Button
                            Container(
                              decoration: BoxDecoration(
                                color: const Color(0xFF64748B).withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: IconButton(
                                onPressed: () => Navigator.pop(context),
                                icon: const Icon(
                                  Icons.close,
                                  color: Color(0xFF64748B),
                                  size: 20,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Route Selection
                      _buildSectionTitle(
                        isEnglish ? 'Route Information' : 'මාර්ග තොරතුරු',
                        Icons.route,
                      ),
                      const SizedBox(height: 12),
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
                        child: SearchAnchor(
                          builder: (BuildContext context, SearchController controller) {
                            return Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              child: SearchBar(
                                controller: controller,
                                backgroundColor: WidgetStateProperty.all(Colors.transparent),
                                elevation: WidgetStateProperty.all(0),
                                padding: const WidgetStatePropertyAll<EdgeInsets>(
                                  EdgeInsets.symmetric(horizontal: 0),
                                ),
                                onTap: () => controller.openView(),
                                leading: Container(
                                  margin: const EdgeInsets.only(right: 12),
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF1A365D).withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(
                                    Icons.search,
                                    color: Color(0xFF1A365D),
                                    size: 20,
                                  ),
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
                      const SizedBox(height: 24),

                      // Bus Information
                      _buildSectionTitle(
                        isEnglish ? 'Bus Information' : 'බස් තොරතුරු',
                        Icons.directions_bus,
                      ),
                      const SizedBox(height: 12),

                      // Transport Type
                      _buildEnhancedDropdown(
                        value: selectedTransportType,
                        label: isEnglish ? 'Transport Type' : 'ප්‍රවාහන වර්ගය',
                        hint: isEnglish ? 'Select transport type' : 'ප්‍රවාහන වර්ගය තෝරන්න',
                        icon: Icons.category,
                        items: transportTypes.map((type) {
                          return DropdownMenuItem(
                            value: type['value'] as String,
                            child: Text(
                              isEnglish ? type['label_en']! : type['label_si']!,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          );
                        }).toList(),
                        onChanged: (dynamic newValue) {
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

                      // Bus Name
                      _buildEnhancedTextField(
                        controller: _busNameController,
                        label: isEnglish ? 'Bus Name' : 'බස් රථයේ නම',
                        hint: isEnglish ? 'Enter bus name' : 'බස් රථයේ නම ඇතුළත් කරන්න',
                        icon: Icons.directions_bus_filled,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return isEnglish ? 'Please enter bus name' : 'බස් රථයේ නම ඇතුළත් කරන්න';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 18),

                      // Bus Number
                      _buildEnhancedTextField(
                        controller: _busNumberController,
                        label: isEnglish ? 'Vehicle Number' : 'වාහන අංකය',
                        hint: 'ND-4444',
                        icon: Icons.confirmation_number,
                        maxLength: 7,
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9-]')),
                        ],
                        onChanged: (value) {
                          if (value.length == 2 && !value.contains('-')) {
                            _busNumberController.text = value.toUpperCase() + '-';
                            _busNumberController.selection = TextSelection.fromPosition(
                              TextPosition(offset: _busNumberController.text.length),
                            );
                          }
                        },
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return isEnglish ? 'Please enter vehicle number' : 'වාහන අංකය ඇතුළත් කරන්න';
                          }
                          if (!RegExp(r'^[A-Za-z]{2}-[0-9]{4}$').hasMatch(value)) {
                            return isEnglish
                                ? 'Format should be XX-4444'
                                : 'ආකෘතිය XX-4444 විය යුතුය';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 18),

                      // Contact Number
                      _buildEnhancedTextField(
                        controller: _contactController,
                        label: isEnglish ? 'Contact Number' : 'දුරකථන අංකය',
                        hint: isEnglish ? 'Enter 10 digit mobile number' : '10 ඉලක්කම් ජංගම අංකය ඇතුළත් කරන්න',
                        icon: Icons.phone,
                        keyboardType: TextInputType.phone,
                        maxLength: 10,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return isEnglish ? 'Please enter contact number' : 'දුරකථන අංකය ඇතුළත් කරන්න';
                          }
                          if (!RegExp(r'^[0-9]{10}$').hasMatch(value)) {
                            return isEnglish
                                ? 'Enter valid 10 digit number'
                                : 'වලංගු ඉලක්කම් 10ක අංකයක් ඇතුළත් කරන්න';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 18),

                      // Seats Information
                      _buildSectionTitle(
                        isEnglish ? 'Seat Information' : 'ආසන තොරතුරු',
                        Icons.event_seat,
                      ),
                      const SizedBox(height: 8),
                      // Seat structure selection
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
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        child: DropdownButtonFormField<int>(
                          value: selectedSeatStructureId,
                          decoration: InputDecoration(
                            hintText: isEnglish
                                ? 'Select seat structure'
                                : 'ආසන සැලැස්ම තෝරන්න',
                            border: InputBorder.none,
                          ),
                          items: seatStructures.map((s) {
                            return DropdownMenuItem<int>(
                              value: s['id'] as int,
                              child: Text(
                                s['label'] as String,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            );
                          }).toList(),
                          onChanged: (val) {
                            setState(() {
                              selectedSeatStructureId = val;
                            });
                          },
                        ),
                      ),
                      const SizedBox(height: 12),
                      const SizedBox(height: 12),
                      // Seat booking enable switch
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
                          onChanged: (v) => setState(() => _seatBookingEnabled = v),
                          activeColor: const Color(0xFF1A365D),
                          title: Text(
                            isEnglish ? 'Enable seat booking' : 'ආසන වෙන් කිරීම සක්‍රීය කරන්න',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF1A365D),
                            ),
                          ),
                          subtitle: Text(
                            isEnglish
                                ? 'Allow reservations per seat for this bus'
                                : 'මෙම බස් සඳහා ආසන වෙන් කිරීම් සක්‍රීය කරන්න',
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
                            flex: 1,
                            child: _buildActionButton(
                              onPressed: () => Navigator.pop(context),
                              label: isEnglish ? 'Cancel' : 'අවලංගු කරන්න',
                              icon: Icons.close,
                              isPrimary: false,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            flex: 1,
                            child: _buildActionButton(
                              onPressed: isUpdating ? null : _updateBus,
                              label: isUpdating
                                  ? (isEnglish ? 'Updating...' : 'යාවත්කාලීන වෙමින්...')
                                  : (isEnglish ? 'Update Bus' : 'බස් යාවත්කාලීන කරන්න'),
                              icon: isUpdating ? null : Icons.save,
                              isPrimary: true,
                              isLoading: isUpdating,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),

              // Loading Overlay
              if (isLoading)
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.8),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(24),
                      topRight: Radius.circular(24),
                    ),
                  ),
                  child: const Center(
                    child: CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF1A365D)),
                    ),
                  ),
                ),
            ],
          );
        },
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

  // Enhanced TextField (same as AddBusPage)
  Widget _buildEnhancedTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
    void Function(String)? onChanged,
    int? maxLength,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      validator: validator,
      onChanged: onChanged,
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
      ),
    );
  }

  // Action Button (same as AddBusPage)
  Widget _buildActionButton({
    required VoidCallback? onPressed,
    required String label,
    IconData? icon,
    required bool isPrimary,
    bool isLoading = false,
  }) {
    return SizedBox(
      height: 56,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: isPrimary ? const Color(0xFF1A365D) : Colors.white,
          foregroundColor: isPrimary ? Colors.white : const Color(0xFF1A365D),
          elevation: isPrimary ? 3 : 1,
          shadowColor: isPrimary
              ? const Color(0xFF1A365D).withOpacity(0.3)
              : Colors.grey.withOpacity(0.2),
          side: isPrimary
              ? null
              : BorderSide(
                  color: const Color(0xFF1A365D).withOpacity(0.2),
                  width: 1.5,
                ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (isLoading)
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    isPrimary ? Colors.white : const Color(0xFF1A365D),
                  ),
                ),
              )
            else if (icon != null)
              Icon(icon, size: 20),
            if ((icon != null || isLoading) && label.isNotEmpty) const SizedBox(width: 8),
            if (label.isNotEmpty)
              Text(
                label,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: isPrimary ? Colors.white : const Color(0xFF1A365D),
                ),
              ),
          ],
        ),
      ),
    );
  }
}