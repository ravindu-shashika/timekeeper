import 'package:TimeKeeperLK/constants.dart';
import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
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
  // Time Row 1
  TimeOfDay? departureTime;
  TimeOfDay? reachTime;

  // Time Row 2
  TimeOfDay? departureTime2;
  TimeOfDay? reachTime2;

  late TextEditingController _notesController;

  List<dynamic> buses = [];
  dynamic selectedBus;
  bool isBusLoading = true;
  bool isUpdating = false;

  @override
  void initState() {
    super.initState();
    _notesController = TextEditingController(text: widget.time['notes']);

    // Parse times from the new 'times' array format if available,
    // or fallback to old fields for compatibility
    final List<dynamic>? timesArray = widget.time['times'];

    if (timesArray != null && timesArray.isNotEmpty) {
      // Row 1
      departureTime = _parseTime(timesArray[0]['departure_at']);
      reachTime = _parseTime(timesArray[0]['reach_at']);

      // Row 2 (if exists)
      if (timesArray.length > 1) {
        departureTime2 = _parseTime(timesArray[1]['departure_at']);
        reachTime2 = _parseTime(timesArray[1]['reach_at']);
      }
    } else {
      // Fallback to old single time format
      departureTime = _parseTime(widget.time['departure_at']);
      reachTime = _parseTime(widget.time['reach_at']);
    }

    _loadBuses();
  }

  TimeOfDay? _parseTime(String? timeStr) {
    if (timeStr == null || timeStr.isEmpty) return null;
    try {
      final parts = timeStr.split(' ');
      if (parts.length != 2) return null;

      final timeParts = parts[0].split(':');
      if (timeParts.length != 2) return null;

      int hour = int.parse(timeParts[0]);
      final int minute = int.parse(timeParts[1]);

      if (parts[1].toUpperCase() == 'PM' && hour != 12) hour += 12;
      if (parts[1].toUpperCase() == 'AM' && hour == 12) hour = 0;

      return TimeOfDay(hour: hour, minute: minute);
    } catch (e) {
      return null;
    }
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
    setState(() {
      isUpdating = true;
    });

    final url = Uri.parse(
        '$importurl/${widget.isReturn ? 'update-busreturn-time' : 'update-bustime'}/${widget.time['id']}');
    bool isEnglish = Localizations.localeOf(context).languageCode == 'en';

    try {
      final prefs = await SharedPreferences.getInstance();

      String formatTime(TimeOfDay t) => t.format(context);

      // Build times array matching the add page format
      List<Map<String, String>> times = [
        {
          'departure_at': formatTime(departureTime!),
          'reach_at': formatTime(reachTime!),
        }
      ];

      if (departureTime2 != null && reachTime2 != null) {
        times.add({
          'departure_at': formatTime(departureTime2!),
          'reach_at': formatTime(reachTime2!),
        });
      }

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'bus_id': selectedBus['id'],
          'transport_type_id': selectedBus['transport_type_id'],
          'time_keeper_id': prefs.get('userId'),
          'times': times,
          'notes':
              _notesController.text.isNotEmpty ? _notesController.text : null,
        }),
      );

      if (response.statusCode == 200) {
        widget.onUpdate();
        if (mounted) {
          AwesomeDialog(
            context: context,
            dialogType: DialogType.success,
            animType: AnimType.rightSlide,
            title: isEnglish ? 'Success' : 'සාර්ථකයි',
            desc: isEnglish
                ? 'Schedule updated successfully'
                : 'කාලසටහන සාර්ථකව යාවත්කාලීන කරන ලදී',
            autoHide: const Duration(seconds: 2),
            btnOkOnPress: () {},
          ).show().then((_) {
            if (mounted) Navigator.pop(context);
          });
        }
      } else {
        _showErrorDialog(
            isEnglish ? 'Failed to update' : 'යාවත්කාලීන කිරීම අසාර්ථකයි');
      }
    } catch (e) {
      _showErrorDialog(isEnglish ? 'An error occurred' : 'දෝෂයක් ඇතිවිය');
    } finally {
      if (mounted) {
        setState(() {
          isUpdating = false;
        });
      }
    }
  }

  void _showErrorDialog(String message) {
    AwesomeDialog(
      context: context,
      dialogType: DialogType.error,
      title: 'Error',
      desc: message,
      btnOkOnPress: () {},
    ).show();
  }

  @override
  Widget build(BuildContext context) {
    bool isEnglish = Localizations.localeOf(context).languageCode == 'en';

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(30),
          topRight: Radius.circular(30),
        ),
      ),
      child: DraggableScrollableSheet(
        initialChildSize: 0.9,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) {
          return Column(
            children: [
              // Handle bar
              Container(
                margin: const EdgeInsets.symmetric(vertical: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  child: Column(
                    children: [
                      _buildHeader(isEnglish),
                      const SizedBox(height: 20),
                      _buildRouteInfo(isEnglish),
                      const SizedBox(height: 20),
                      _buildBusSelection(isEnglish),
                      const SizedBox(height: 20),
                      _buildTimeSection(isEnglish),
                      const SizedBox(height: 20),
                      _buildNotesSection(isEnglish),
                      const SizedBox(height: 30),
                      _buildActionButtons(isEnglish),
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

  Widget _buildHeader(bool isEnglish) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF1A365D).withOpacity(0.1),
            borderRadius: BorderRadius.circular(15),
          ),
          child: Icon(
            widget.isReturn
                ? Icons.keyboard_return_rounded
                : Icons.schedule_rounded,
            color: const Color(0xFF1A365D),
            size: 28,
          ),
        ),
        const SizedBox(width: 15),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isEnglish ? 'Edit Schedule' : 'කාලසටහන සංස්කරණය',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1A365D),
                ),
              ),
              Text(
                isEnglish
                    ? 'Update time details'
                    : 'වේලා විස්තර යාවත්කාලීන කරන්න',
                style: TextStyle(color: Colors.grey[600], fontSize: 14),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRouteInfo(bool isEnglish) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          const Icon(Icons.route_rounded, color: Color(0xFF1A365D), size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isEnglish
                      ? '${widget.time['route']['from_en']} → ${widget.time['route']['to_en']}'
                      : '${widget.time['route']['from_si']} → ${widget.time['route']['to_si']}',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 16),
                ),
                Text('Route: ${widget.time['route']['route_num']}',
                    style: TextStyle(color: Colors.grey[600], fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBusSelection(bool isEnglish) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionLabel(isEnglish ? 'Select Bus' : 'බස් රථය තෝරන්න'),
        const SizedBox(height: 10),
        isBusLoading
            ? const Center(child: CircularProgressIndicator())
            : Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border:
                      Border.all(color: const Color(0xFFE2E8F0), width: 1.5),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<dynamic>(
                    value: selectedBus,
                    isExpanded: true,
                    items: buses.map((bus) {
                      return DropdownMenuItem(
                        value: bus,
                        child: Text(
                            '${bus['vehicle_number']} - ${bus['transport_name']}'),
                      );
                    }).toList(),
                    onChanged: (val) => setState(() => selectedBus = val),
                  ),
                ),
              ),
      ],
    );
  }

  Widget _buildTimeSection(bool isEnglish) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionLabel(isEnglish ? 'Schedule Times' : 'කාලසටහන් වේලාවන්'),
        const SizedBox(height: 12),
        // Row 1
        Row(
          children: [
            Expanded(
              child: _buildTimePicker(
                isEnglish ? 'Departure' : 'පිටත්වීම',
                departureTime,
                () async {
                  final t = await showTimePicker(
                      context: context,
                      initialTime: departureTime ?? TimeOfDay.now());
                  if (t != null) setState(() => departureTime = t);
                },
                true,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildTimePicker(
                isEnglish ? 'Arrival' : 'පැමිණීම',
                reachTime,
                () async {
                  final t = await showTimePicker(
                      context: context,
                      initialTime: reachTime ?? TimeOfDay.now());
                  if (t != null) setState(() => reachTime = t);
                },
                true,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // Row 2
        Row(
          children: [
            Expanded(
              child: _buildTimePicker(
                isEnglish ? 'Departure 2' : 'පිටත්වීම 2',
                departureTime2,
                () async {
                  final t = await showTimePicker(
                      context: context,
                      initialTime: departureTime2 ?? TimeOfDay.now());
                  if (t != null) setState(() => departureTime2 = t);
                },
                false,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildTimePicker(
                isEnglish ? 'Arrival 2' : 'පැමිණීම 2',
                reachTime2,
                () async {
                  final t = await showTimePicker(
                      context: context,
                      initialTime: reachTime2 ?? TimeOfDay.now());
                  if (t != null) setState(() => reachTime2 = t);
                },
                false,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTimePicker(
      String label, TimeOfDay? time, VoidCallback onTap, bool isRequired) {
    final hasValue = time != null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF64748B))),
          const SizedBox(height: 5),
          Container(
            height: 50,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: hasValue
                  ? const Color(0xFF1A365D).withOpacity(0.03)
                  : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: hasValue
                    ? const Color(0xFF1A365D).withOpacity(0.3)
                    : const Color(0xFFE2E8F0),
                width: 1.5,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(time?.format(context) ?? '--:--',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight:
                            hasValue ? FontWeight.bold : FontWeight.normal)),
                Icon(Icons.access_time_rounded,
                    size: 18,
                    color: hasValue ? const Color(0xFF1A365D) : Colors.grey),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotesSection(bool isEnglish) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionLabel(isEnglish ? 'Notes' : 'සටහන්'),
        const SizedBox(height: 10),
        TextField(
          controller: _notesController,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: isEnglish ? 'Add notes...' : 'සටහන් එකතු කරන්න...',
            filled: true,
            fillColor: const Color(0xFFF8FAFC),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none),
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons(bool isEnglish) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: () => Navigator.pop(context),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            child: Text(isEnglish ? 'Cancel' : 'අවලංගු කරන්න'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton(
            onPressed: isUpdating
                ? null
                : () {
                    if (departureTime == null || reachTime == null) {
                      _showErrorDialog(isEnglish
                          ? 'Row 1 times are required'
                          : 'පළමු පේළියේ වේලාවන් අවශ්‍ය වේ');
                      return;
                    }
                    _updateTime();
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1A365D),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            child: isUpdating
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2))
                : Text(isEnglish ? 'Update' : 'යාවත්කාලීන කරන්න'),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionLabel(String label) {
    return Text(label,
        style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1A365D)));
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }
}
