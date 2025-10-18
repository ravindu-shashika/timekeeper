import 'package:TimeKeeperLK/constants.dart';
import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:logger/logger.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:awesome_dialog/awesome_dialog.dart';

class EditTimeModal extends StatefulWidget {
  final dynamic time;
  final bool isReturn;
  final VoidCallback onUpdate;

  const EditTimeModal({
    super.key,
    required this.time,
    required this.isReturn,
    required this.onUpdate,
  });

  @override
  State<EditTimeModal> createState() => _EditTimeModalState();
}

class _EditTimeModalState extends State<EditTimeModal> {
  final _formKey = GlobalKey<FormState>();
  TimeOfDay? departureTime;
  TimeOfDay? reachTime;
  late TextEditingController _notesController;

  List<dynamic> buses = [];
  dynamic selectedBus;
  bool isBusLoading = true;
  bool isUpdating = false;

  @override
  void initState() {
    super.initState();
    _notesController = TextEditingController(text: widget.time['more_time']);
    departureTime = _parseTime(widget.time['departure_at']);
    reachTime = _parseTime(widget.time['reach_at']);
    _loadBuses();
  }

  TimeOfDay? _parseTime(String? timeStr) {
    if (timeStr == null) return null;
    final parts = timeStr.split(' ');
    if (parts.length != 2) return null;
    
    final timeParts = parts[0].split(':');
    if (timeParts.length != 2) return null;

    int hour = int.parse(timeParts[0]);
    final int minute = int.parse(timeParts[1]);
    
    if (parts[1] == 'PM' && hour != 12) hour += 12;
    if (parts[1] == 'AM' && hour == 12) hour = 0;

    return TimeOfDay(hour: hour, minute: minute);
  }

  Future<void> _loadBuses() async {
    try {
      final response = await http.get(
        Uri.parse('$importurl/load-buses/${widget.time['route_id']}'),
      );
      
      if (response.statusCode == 200) {
        setState(() {
          buses = json.decode(response.body);
          selectedBus = buses.firstWhere(
            (bus) => bus['id'] == widget.time['bus_id'],
            orElse: () => null,
          );
          isBusLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        isBusLoading = false;
      });
    }
  }

  Future<void> _updateTime() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      isUpdating = true;
    });

    final url = Uri.parse('$importurl/${widget.isReturn ? 'update-busreturn-time' : 'update-bustime'}/${widget.time['id']}');
    bool isEnglish = Localizations.localeOf(context).languageCode == 'en';
    
    try {
      final prefs = await SharedPreferences.getInstance();
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'departure_at': departureTime!.format(context),
          'reach_at': reachTime!.format(context),
          'more_time': _notesController.text,
          'bus_id': selectedBus['id'],
          'transport_type_id': selectedBus['transport_type_id'],
          'time_keeper_id': prefs.get('userId'),
        }),
      );
      Logger().i('Update Time Response: ${response.body}');
      if (response.statusCode == 200) {
        widget.onUpdate();
        if (mounted) {
          AwesomeDialog(
            context: context,
            dialogType: DialogType.success,
            animType: AnimType.rightSlide,
            title: isEnglish ? 'Success' : 'සාර්ථකයි',
            desc: isEnglish
                ? 'Bus time updated successfully'
                : 'බස් වේලාව සාර්ථකව යාවත්කාලීන කරන ලදී',
            autoHide: const Duration(seconds: 2),
            autoDismiss: true,
            btnOkColor: Colors.green,
            btnOkOnPress: () {},
          ).show().then((_) {
            if (mounted) Navigator.pop(context);
          });
        }
      } else {
        if (mounted) {
          AwesomeDialog(
            context: context,
            dialogType: DialogType.error,
            animType: AnimType.rightSlide,
            title: isEnglish ? 'Failed' : 'අසාර්ථකයි',
            desc: isEnglish
                ? 'Failed to update bus time'
                : 'බස් වේලාව යාවත්කාලීන කිරීම අසාර්ථකයි',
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
          title: isEnglish ? 'Error' : 'දෝෂයක්',
          desc: isEnglish
              ? 'An error occurred while updating bus time'
              : 'බස් වේලාව යාවත්කාලීන කිරීමේදී දෝෂයක් ඇතිවිය',
          btnOkOnPress: () {},
        ).show();
      }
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
        initialChildSize: 0.85,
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
                              child: Icon(
                                widget.isReturn ? Icons.keyboard_return : Icons.schedule,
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
                                    isEnglish 
                                        ? 'Edit Schedule Time' 
                                        : 'කාලසටහන් වේලාව සංස්කරණය',
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF1A365D),
                                    ),
                                  ),
                                  Text(
                                    isEnglish 
                                        ? widget.isReturn 
                                            ? 'Update return time details'
                                            : 'Update departure time details'
                                        : widget.isReturn
                                            ? 'ආපසු වේලා විස්තර යාවත්කාලීන කරන්න'
                                            : 'පිටත්වීමේ වේලා විස්තර යාවත්කාලීන කරන්න',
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

                      // Route Information Display
                      Container(
                        padding: const EdgeInsets.all(16),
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
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: const Color(0xFF10B981).withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.route,
                                color: Color(0xFF10B981),
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isEnglish 
                                        ? widget.isReturn
                                            ? '${widget.time['route']['to_en']} → ${widget.time['route']['from_en']}'
                                            : '${widget.time['route']['from_en']} → ${widget.time['route']['to_en']}'
                                        : widget.isReturn
                                            ? '${widget.time['route']['to_si']} → ${widget.time['route']['from_si']}'
                                            : '${widget.time['route']['from_si']} → ${widget.time['route']['to_si']}',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF1A365D),
                                    ),
                                  ),
                                  Text(
                                    'Route: ${widget.time['route']['route_num']}',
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
                      const SizedBox(height: 24),

                      // Bus Selection Section
                      _buildSectionTitle(
                        isEnglish ? 'Bus Selection' : 'බස් රථ තේරීම',
                        Icons.directions_bus,
                      ),
                      const SizedBox(height: 12),

                      if (isBusLoading)
                        _buildLoadingDropdown(isEnglish)
                      else
                        _buildEnhancedDropdown(
                          value: selectedBus,
                          label: isEnglish ? 'Select Bus' : 'බස් රථය තෝරන්න',
                          hint: isEnglish ? 'Choose bus for this schedule' : 'මෙම කාලසටහන සඳහා බස් රථයක් තෝරන්න',
                          icon: Icons.directions_bus,
                          items: buses.map<DropdownMenuItem>((bus) {
                            return DropdownMenuItem(
                              value: bus,
                              child: Row(
                                mainAxisSize: MainAxisSize.min, // <-- Add this
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF1A365D).withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Icon(
                                      Icons.directions_bus,
                                      size: 16,
                                      color: Color(0xFF1A365D),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible( // <-- Use Flexible instead of Expanded
                                    child: Text(
                                      [
                                        bus['vehicle_number'] ?? '',
                                        bus['transport_name'] ?? '',
                                      ].where((e) => e != null && e.toString().trim().isNotEmpty).join(' - '),
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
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
                      const SizedBox(height: 24),

                      // Time Settings Section
                      _buildSectionTitle(
                        isEnglish ? 'Time Settings' : 'වේලා සැකසුම්',
                        Icons.access_time,
                      ),
                      const SizedBox(height: 12),

                      // Departure Time
                      _buildTimeSelector(
                        label: isEnglish ? 'Departure Time' : 'පිටත්වන වේලාව',
                        time: departureTime,
                        icon: Icons.departure_board,
                        color: const Color(0xFF10B981),
                        onTap: () async {
                          final TimeOfDay? time = await showTimePicker(
                            context: context,
                            initialTime: departureTime ?? TimeOfDay.now(),
                            builder: (context, child) {
                              return Theme(
                                data: Theme.of(context).copyWith(
                                  colorScheme: Theme.of(context).colorScheme.copyWith(
                                    primary: const Color(0xFF1A365D),
                                  ),
                                ),
                                child: child!,
                              );
                            },
                          );
                          if (time != null) {
                            setState(() => departureTime = time);
                          }
                        },
                      ),
                      const SizedBox(height: 16),

                      // Arrival Time
                      _buildTimeSelector(
                        label: isEnglish ? 'Arrival Time' : 'ළඟාවන වේලාව',
                        time: reachTime,
                        icon: Icons.access_time,
                        color: const Color(0xFF8B5CF6),
                        onTap: () async {
                          final TimeOfDay? time = await showTimePicker(
                            context: context,
                            initialTime: reachTime ?? TimeOfDay.now(),
                            builder: (context, child) {
                              return Theme(
                                data: Theme.of(context).copyWith(
                                  colorScheme: Theme.of(context).colorScheme.copyWith(
                                    primary: const Color(0xFF1A365D),
                                  ),
                                ),
                                child: child!,
                              );
                            },
                          );
                          if (time != null) {
                            setState(() => reachTime = time);
                          }
                        },
                      ),
                      const SizedBox(height: 24),

                      // Notes Section
                      _buildSectionTitle(
                        isEnglish ? 'Additional Notes' : 'අමතර සටහන්',
                        Icons.note,
                      ),
                      const SizedBox(height: 12),

                      _buildEnhancedTextField(
                        controller: _notesController,
                        label: isEnglish ? 'Notes' : 'සටහන්',
                        hint: isEnglish ? 'Add any additional information...' : 'අමතර තොරතුරු එකතු කරන්න...',
                        icon: Icons.note_add,
                        maxLines: 3,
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
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 1,
                            child: _buildActionButton(
                              onPressed: isUpdating ? null : _updateTime,
                              label: isUpdating
                                  ? (isEnglish ? 'Updating...' : 'යාවත්කාලීන වෙමින්...')
                                  : (isEnglish ? 'Update ' : 'කාලසටහන යාවත්කාලීන කරන්න'),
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
            ],
          );
        },
      ),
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

  // Loading dropdown placeholder
  Widget _buildLoadingDropdown(bool isEnglish) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
          width: 1.5,
        ),
      ),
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
            isEnglish ? 'Loading buses...' : 'බස් රථ පූරණය වෙමින්...',
            style: const TextStyle(
              color: Color(0xFF64748B),
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  // Enhanced Dropdown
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

  // Enhanced TextField
  Widget _buildEnhancedTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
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
        alignLabelWithHint: maxLines > 1,
      ),
    );
  }

  // Time Selector Widget
  Widget _buildTimeSelector({
    required String label,
    required TimeOfDay? time,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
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
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                color: color,
                size: 20,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Color(0xFF64748B),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    time?.format(context) ?? '--:--',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: time != null ? const Color(0xFF1A365D) : const Color(0xFF94A3B8),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.access_time,
              color: Color(0xFF64748B),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  // Action Button
  Widget _buildActionButton({
    required VoidCallback? onPressed,
    required String label,
    IconData? icon,
    required bool isPrimary,
    bool isLoading = false,
  }) {
    return SizedBox(
      height: 50,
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

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }
}