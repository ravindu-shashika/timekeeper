import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:TimeKeeperLK/models/bus.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:TimeKeeperLK/constants.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class SeatReservationPage extends StatefulWidget {
  const SeatReservationPage({super.key});

  @override
  State<SeatReservationPage> createState() => _SeatReservationPageState();
}

class _SeatReservationPageState extends State<SeatReservationPage> {
  List<Bus> _buses = [];
  bool _isLoadingBuses = true;

  @override
  void initState() {
    super.initState();
    _loadBuses();
  }

  Future<void> _loadBuses() async {
    setState(() { _isLoadingBuses = true; });
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.get('userId');
      final response = await http.get(
        Uri.parse('$importurl/get-buses-timekeeper/$userId'),
      );
      if (response.statusCode == 200) {
        final Map<String, dynamic> responseData = json.decode(response.body);
        final List<dynamic> data = responseData['buses'] ?? [];
        setState(() {
          _buses = data.map((busesJson) => Bus.fromJson(busesJson)).toList();
          _isLoadingBuses = false;
        });
      } else {
        setState(() { _isLoadingBuses = false; });
      }
    } catch (error) {
      setState(() { _isLoadingBuses = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isEnglish = Localizations.localeOf(context).languageCode == 'en';
    return Scaffold(
      appBar: AppBar(
        title: Text(isEnglish ? 'Select Bus' : 'බස් තෝරන්න'),
        backgroundColor: const Color(0xFF1A365D),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _isLoadingBuses
          ? const Center(child: CircularProgressIndicator())
          : _buses.isEmpty
              ? Center(child: Text(isEnglish ? 'No buses found.' : 'බස් නොමැත.'))
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: _buses.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final bus = _buses[index];
                    return Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: ListTile(
                        leading: const Icon(Icons.directions_bus, color: Color(0xFF1A365D)),
                        title: Text(bus.transportName, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('${bus.vehicleNumber} | ${bus.routeNum}'),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 18, color: Color(0xFF1A365D)),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => BusReservationCalendarPage(bus: bus),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
    );
  }
}

class BusReservationCalendarPage extends StatefulWidget {
  final Bus bus;
  const BusReservationCalendarPage({super.key, required this.bus});

  @override
  State<BusReservationCalendarPage> createState() => _BusReservationCalendarPageState();
}

class _BusReservationCalendarPageState extends State<BusReservationCalendarPage> {
  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  Map<DateTime, List<Map<String, dynamic>>> _bookings = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchBookings();
  }

  void _fetchBookings() async {
    final reservations = await FirebaseFirestore.instance
        .collection('reservation')
        .where('transport_id', isEqualTo: 3541)
        .get();
    Map<DateTime, List<Map<String, dynamic>>> bookings = {};
    for (var doc in reservations.docs) {
      final data = doc.data();
      // Use 'date' field for booking date
      if (data['date'] != null && data['time'] != null) {
        final dateParts = data['date'].split('-');
        if (dateParts.length == 3) {
          final date = DateTime(
            int.parse(dateParts[0]),
            int.parse(dateParts[1]),
            int.parse(dateParts[2]),
          );
          bookings.putIfAbsent(date, () => []).add(data);
        }
      }
    }
    setState(() {
      _bookings = bookings;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.bus.transportName} - ${widget.bus.vehicleNumber}'),
        backgroundColor: const Color(0xFF1A365D),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  TableCalendar(
                    firstDay: DateTime.utc(2020, 1, 1),
                    lastDay: DateTime.utc(2030, 12, 31),
                    focusedDay: _focusedDay,
                    calendarFormat: _calendarFormat,
                    selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                    onDaySelected: (selectedDay, focusedDay) {
                      setState(() {
                        _selectedDay = selectedDay;
                        _focusedDay = focusedDay;
                      });
                    },
                    onFormatChanged: (format) {
                      setState(() {
                        _calendarFormat = format;
                      });
                    },
                    eventLoader: (day) {
                      return _bookings[DateTime(day.year, day.month, day.day)] ?? [];
                    },
                    calendarStyle: const CalendarStyle(
                      todayDecoration: BoxDecoration(
                        color: Color(0xFF1A365D),
                        shape: BoxShape.circle,
                      ),
                      selectedDecoration: BoxDecoration(
                        color: Color(0xFF10B981),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (_selectedDay != null)
                    Expanded(
                      child: _buildBookingListForDay(_selectedDay!),
                    ),
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // TODO: Implement booking creation flow
        },
        backgroundColor: const Color(0xFF1A365D),
        child: const Icon(Icons.add, color: Colors.white),
        tooltip: 'Create Booking',
      ),
    );
  }

  Widget _buildBookingListForDay(DateTime day) {
    final bookings = _bookings[DateTime(day.year, day.month, day.day)] ?? [];
    if (bookings.isEmpty) {
      return Center(
        child: Text(Localizations.localeOf(context).languageCode == 'en'
            ? 'No bookings for this day.'
            : 'මෙම දිනය සඳහා වෙන්කිරීම් නොමැත.'),
      );
    }
    return ListView.builder(
      itemCount: bookings.length,
      itemBuilder: (context, idx) {
        final booking = bookings[idx];
        return Card(
          child: ListTile(
            leading: const Icon(Icons.event_seat, color: Color(0xFF1A365D)),
            title: Text('${booking['passenger_title'] ?? ''} ${booking['passenger_name'] ?? ''} (${booking['mobile'] ?? ''})'),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (booking['nic'] != null) Text('NIC: ${booking['nic']}'),
                if (booking['booking_type'] != null) Text('Trip Type: ${booking['booking_type']}'),
                if (booking['time'] != null) Text('Departure: ${booking['time']}'),
                if (booking['seat_id'] != null) Text('Seat: ${booking['seat_id']}'),
                if (booking['status'] != null) Text('Status: ${booking['status']}'),
                if (booking['payment_status'] != null) Text('Payment: ${booking['payment_status']}'),
                if (booking['timestamp'] != null && booking['timestamp'] is Timestamp)
                  Text('Booked at: ${booking['timestamp'].toDate()}'),
              ],
            ),
          ),
        );
      },
    );
  }
}