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
  final TextEditingController _busModelController = TextEditingController();
  final TextEditingController _contactController = TextEditingController();
  final TextEditingController _whatsappController = TextEditingController();

  bool isLoading = true;

  String? selectedTransportType;
  List<dynamic> transportTypes = [];
  List<dynamic> seatStructures = [];
  int? selectedSeatStructureId;
  bool _seatBookingEnabled = false;

  int get seatCountFromStructure {
    if (selectedSeatStructureId == null || seatStructures.isEmpty) return 0;
    final structure = seatStructures.firstWhere(
      (s) => s['id'] == selectedSeatStructureId,
      orElse: () => {'total_seats': 0},
    );
    return (structure['total_seats'] ?? 0) as int;
  }

  @override
  void initState() {
    super.initState();
    fetchData();
  }

  Future<void> fetchData() async {
    setState(() => isLoading = true);
    try {
      await Future.wait([
        fetchSeatTypes(),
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


  Future<void> fetchSeatTypes() async {
    try {
      final response = await http.get(Uri.parse('$importurl/get-seat-types'));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          seatStructures = data['seat_types'];
        });
      }
    } catch (e) {
      Logger().e('Error fetching seat types: $e');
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

  Future<void> _saveBus() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      final bodyData = {
        'transport_type': selectedTransportType,
        'transport_name': _busNameController.text,
        'bus_number': _busNumberController.text,
        'model': _busModelController.text,
        'mobile': _contactController.text,
        'timekeeper_id': prefs.get('userId') ?? prefs.get('id'),
        'seat_type_id': selectedSeatStructureId,
        'total_seats': seatCountFromStructure,
        'has_booking_facility': _seatBookingEnabled ? 1 : 0,
        'is_active': 1,
      };

      final response = await http.post(
        Uri.parse("$importurl/add-bus"),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(bodyData),
      );

      bool isEnglish = Localizations.localeOf(context).languageCode == 'en';
      if (response.statusCode == 200) {
        AwesomeDialog(
          context: context,
          dialogType: DialogType.success,
          animType: AnimType.bottomSlide,
          title: isEnglish ? 'Success' : 'සාර්ථකයි',
          desc: isEnglish ? 'Bus added successfully' : 'බස් රථය සාර්ථකව එකතු කරන ලදී',
          btnOkOnPress: () {},
        ).show();
        _clearForm();
      } else {
        throw Exception('Failed to save bus');
      }
    } catch (e) {
      bool isEnglish = Localizations.localeOf(context).languageCode == 'en';
      AwesomeDialog(
        context: context,
        dialogType: DialogType.error,
        title: isEnglish ? 'Failed' : 'අසාර්ථකයි',
        desc: isEnglish ? 'Failed to add bus' : 'බස් රථය එකතු කිරීම අසාර්ථක විය',
        btnOkOnPress: () {},
      ).show();
    }
  }

  void _clearForm() {
    setState(() {
      selectedTransportType = null;
      selectedSeatStructureId = null;
      _seatBookingEnabled = false;
      _busNameController.clear();
      _busNumberController.clear();
      _busModelController.clear();
      _contactController.clear();
      _whatsappController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    bool isEnglish = Localizations.localeOf(context).languageCode == 'en';
    const primaryBlue = Color(0xFF1A365D);
    const accentBlue = Color(0xFF3182CE);
    const backgroundGrey = Color(0xFFF8FAFC);

    return Scaffold(
      backgroundColor: backgroundGrey,
      appBar: AppBar(
        backgroundColor: primaryBlue,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          isEnglish ? 'Register Bus' : 'බස් රථය ලියාපදිංචි කරන්න',
          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: primaryBlue))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 10),
                    _buildSectionTitle(isEnglish ? 'Bus Details' : 'බස් විස්තර', Icons.directions_bus, accentBlue),
                    const SizedBox(height: 12),
                    _buildEnhancedDropdown(
                      value: selectedTransportType,
                      label: isEnglish ? 'Transport Type' : 'ප්‍රවාහන වර්ගය',
                      hint: isEnglish ? 'Select type' : 'වර්ගය තෝරන්න',
                      icon: Icons.category,
                      items: transportTypes.map((t) => DropdownMenuItem(value: t['value'] as String, child: Text(isEnglish ? t['label_en']! : t['label_si']!))).toList(),
                      onChanged: (v) => setState(() => selectedTransportType = v),
                      primaryColor: primaryBlue,
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(_busNameController, isEnglish ? 'Bus Name' : 'බස් නම', isEnglish ? 'e.g. Gemunu Express' : 'උදා: ගැමුණු එක්ස්ප්‍රස්', Icons.label, primaryBlue),
                    const SizedBox(height: 16),
                    _buildTextField(_busNumberController, isEnglish ? 'Register Number' : 'ලියාපදිංචි අංකය', 'NB-1234', Icons.pin, primaryBlue, maxLength: 7),
                    const SizedBox(height: 16),
                    _buildTextField(_busModelController, isEnglish ? 'Bus Model' : 'බස් මොඩලය', 'Ashok Leyland', Icons.info_outline, primaryBlue),
                    const SizedBox(height: 16),
                    _buildTextField(_contactController, isEnglish ? 'Contact Number' : 'දුරකථන අංකය', '0771234567', Icons.phone, primaryBlue, keyboardType: TextInputType.phone, maxLength: 10),
                    const SizedBox(height: 24),
                    _buildSectionTitle(isEnglish ? 'Seat Configuration' : 'ආසන වින්‍යාසය', Icons.airline_seat_recline_normal, accentBlue),
                    const SizedBox(height: 12),
                    _buildSeatStructureDropdown(isEnglish, primaryBlue),
                    const SizedBox(height: 16),
                    _buildBookingToggle(isEnglish, primaryBlue),
                    const SizedBox(height: 40),
                    _buildSubmitButtons(isEnglish, primaryBlue),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
    );
  }


  Widget _buildSectionTitle(String title, IconData icon, Color color) {
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 8),
        Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: color, letterSpacing: 0.5)),
      ],
    );
  }


  Widget _buildTextField(TextEditingController controller, String label, String hint, IconData icon, Color primaryColor, {int? maxLength, TextInputType? keyboardType}) {
    return TextFormField(
      controller: controller,
      maxLength: maxLength,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, color: primaryColor, size: 20),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.withOpacity(0.2))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: primaryColor, width: 2)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
      validator: (v) => v == null || v.isEmpty ? 'Required' : null,
    );
  }

  Widget _buildEnhancedDropdown({required String? value, required String label, required String hint, required IconData icon, required List<DropdownMenuItem<String>> items, required ValueChanged<String?> onChanged, required Color primaryColor}) {
    return DropdownButtonFormField<String>(
      value: value,
      items: items,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, color: primaryColor, size: 20),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.withOpacity(0.2))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: primaryColor, width: 2)),
      ),
      validator: (v) => v == null ? 'Required' : null,
    );
  }

  Widget _buildSeatStructureDropdown(bool isEnglish, Color primaryColor) {
    return DropdownButtonFormField<int>(
      value: selectedSeatStructureId,
      items: seatStructures.map((s) => DropdownMenuItem<int>(value: s['id'], child: Text('${s['name']} (${s['total_seats']} seats)'))).toList(),
      onChanged: (v) => setState(() => selectedSeatStructureId = v),
      decoration: InputDecoration(
        labelText: isEnglish ? 'Seat Layout' : 'ආසන සැලැස්ම',
        prefixIcon: Icon(Icons.grid_view, color: primaryColor, size: 20),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.withOpacity(0.2))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: primaryColor, width: 2)),
      ),
    );
  }

  Widget _buildBookingToggle(bool isEnglish, Color primaryColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.withOpacity(0.2))),
      child: SwitchListTile(
        title: Text(isEnglish ? 'Enable Bookings' : 'වෙන්කිරීම් සක්‍රීය කරන්න', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
        value: _seatBookingEnabled,
        onChanged: (v) => setState(() => _seatBookingEnabled = v),
        activeColor: primaryColor,
      ),
    );
  }

  Widget _buildSubmitButtons(bool isEnglish, Color color) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: _clearForm,
            style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16), side: BorderSide(color: color), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: Text(isEnglish ? 'Clear' : 'හිස් කරන්න', style: TextStyle(color: color, fontWeight: FontWeight.bold)),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: ElevatedButton(
            onPressed: () {
              if (_formKey.currentState!.validate()) _saveBus();
            },
            style: ElevatedButton.styleFrom(backgroundColor: color, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 2),
            child: Text(isEnglish ? 'Save Bus' : 'බස් එක සුරකින්න', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }
}
