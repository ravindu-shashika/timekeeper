import 'package:flutter/material.dart';
import 'package:logger/logger.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:TimeKeeperLK/models/bustime.dart';
import 'package:TimeKeeperLK/models/bus.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:TimeKeeperLK/constants.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'seat_reservation_map.dart';
import 'package:TimeKeeperLK/providers/seat_reservation_provider.dart';

class SeatReservationPage extends StatefulWidget {
  const SeatReservationPage({super.key});

  @override
  State<SeatReservationPage> createState() => _SeatReservationPageState();
}

class _SeatReservationPageState extends State<SeatReservationPage> {
  List<Bus> _buses = [];
  bool _isLoadingBuses = true;
  List<Bus> _filteredBuses = [];
  final TextEditingController _searchController = TextEditingController();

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
          _filteredBuses = List.from(_buses);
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
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _filterBuses(String query) {
    final q = query.toLowerCase().trim();
    setState(() {
      if (q.isEmpty) {
        _filteredBuses = List.from(_buses);
      } else {
        _filteredBuses = _buses.where((b) {
          final name = b.transportName.toLowerCase();
          final number = b.vehicleNumber.toLowerCase();
          return name.contains(q) || number.contains(q);
        }).toList();
      }
    });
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
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: TextField(
                        controller: _searchController,
                        onChanged: _filterBuses,
                        decoration: InputDecoration(
                          hintText: isEnglish ? 'Search by name or number' : 'නම හෝ අංකය අනුව සෙවීම',
                          prefixIcon: const Icon(Icons.search),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
                        ),
                      ),
                    ),
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: _filteredBuses.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final bus = _filteredBuses[index];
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
                    ),
                  ],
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
  // Prefetched bus times
  List<BusTime> _busTimes = [];
  List<BusTime> _busReturnTimes = [];
  int? _busTransportTypeId;
  int? _routeNormalPrice;
  int? _routeSemiPrice;
  int? _routeLuxuryPrice;

  @override
  void initState() {
    super.initState();
    _fetchBookings();
    _fetchBusDetails();
  }

  Future<void> _fetchBusDetails() async {
  // start fetching
    try {
      final resp = await http.get(Uri.parse('https://traveller.newgenideas.com/api/get-busdet/${widget.bus.id}'));
     Logger().d('bus id : ${widget.bus.id}');
      Logger().d('Bus details response: ${resp.body}');
      if (resp.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(resp.body);
        final List<dynamic> timesJson = data['times'] ?? [];
        final List<dynamic> returnJson = data['returntimes'] ?? [];
        final parsedTimes = timesJson.map((t) => BusTime.fromJson(t)).toList();
        final parsedReturn = returnJson.map((t) => BusTime.fromJson(t)).toList();
        // also extract pricing and transport type if present
        int? transportTypeId;
        int? normalP;
        int? semiP;
        int? luxuryP;
        try {
          transportTypeId = (data['transport_type_id'] is int) ? data['transport_type_id'] : int.tryParse('${data['transport_type_id']}');
        } catch (_) {}
        try {
          final routeMap = data['route'] ?? {};
          normalP = routeMap['normal_ticket_price'] is int ? routeMap['normal_ticket_price'] : int.tryParse('${routeMap['normal_ticket_price'] ?? 0}');
          semiP = routeMap['semi_ticket_price'] is int ? routeMap['semi_ticket_price'] : int.tryParse('${routeMap['semi_ticket_price'] ?? 0}');
          luxuryP = routeMap['luxury_ticket_price'] is int ? routeMap['luxury_ticket_price'] : int.tryParse('${routeMap['luxury_ticket_price'] ?? 0}');
        } catch (_) {}
        setState(() {
          _busTimes = List<BusTime>.from(parsedTimes);
          _busReturnTimes = List<BusTime>.from(parsedReturn);
          _busTransportTypeId = transportTypeId;
          _routeNormalPrice = normalP ?? 0;
          _routeSemiPrice = semiP ?? 0;
          _routeLuxuryPrice = luxuryP ?? 0;
        });
        return;
      }
    } catch (e) {
      // ignore
    }
    // fallback to widget.bus.times
    try {
      setState(() {
        _busTimes = widget.bus.times;
        _busReturnTimes = [];
        _busTransportTypeId = null;
        _routeNormalPrice = null;
        _routeSemiPrice = null;
        _routeLuxuryPrice = null;
      });
    } catch (e) {
      setState(() {
        _busTimes = [];
        _busReturnTimes = [];
      });
    }
  }

  void _fetchBookings() async {
    final reservations = await FirebaseFirestore.instance
        .collection('reservation')
        .where('transport_id', isEqualTo: widget.bus.id)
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
        onPressed: () async {
          // open modal to create booking; prefill date if selected
          final created = await showModalBottomSheet<bool>(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (_) => Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
              child: BookingFormModal(
                bus: widget.bus,
                initialDate: _selectedDay,
                prefetchedTimes: _busTimes,
                prefetchedReturnTimes: _busReturnTimes,
                prefetchedTransportTypeId: _busTransportTypeId,
                prefetchedRouteNormalPrice: _routeNormalPrice,
                prefetchedRouteSemiPrice: _routeSemiPrice,
                prefetchedRouteLuxuryPrice: _routeLuxuryPrice,
              ),
            ),
          );
          if (created == true) {
            // refresh bookings after a new reservation was created
            _fetchBookings();
          }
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

class BookingFormModal extends StatefulWidget {
  final Bus bus;
  final DateTime? initialDate;
  final List<BusTime>? prefetchedTimes;
  final List<BusTime>? prefetchedReturnTimes;
  final int? prefetchedTransportTypeId;
  final int? prefetchedRouteNormalPrice;
  final int? prefetchedRouteSemiPrice;
  final int? prefetchedRouteLuxuryPrice;
  const BookingFormModal({
    super.key,
    required this.bus,
    this.initialDate,
    this.prefetchedTimes,
    this.prefetchedReturnTimes,
    this.prefetchedTransportTypeId,
    this.prefetchedRouteNormalPrice,
    this.prefetchedRouteSemiPrice,
    this.prefetchedRouteLuxuryPrice,
  });

  @override
  State<BookingFormModal> createState() => _BookingFormModalState();
}

class _BookingFormModalState extends State<BookingFormModal> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _mobileCtrl = TextEditingController();
  String? _mobileWarning;
  final TextEditingController _nicCtrl = TextEditingController();
  String? _nicWarning;
  DateTime _selectedDate = DateTime.now();
  List<BusTime> _times = [];
  List<BusTime> _returnTimes = [];
  BusTime? _selectedTime;
  String _tripType = 'main'; // 'main' or 'return'
  bool _isLoadingBusDetails = true;
  final TextEditingController _priceCtrl = TextEditingController(text: '100');
  int _seatId = 26; // Default seat ID
  String _selectedTitle = 'Mr.'; // Default title
  bool _isSaving = false;
  bool _seatsSelected = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialDate != null) _selectedDate = widget.initialDate!;
    if (widget.prefetchedTimes != null && widget.prefetchedTimes!.isNotEmpty) {
      _times = widget.prefetchedTimes!;
      _selectedTime = _times.isNotEmpty ? _times.first : null;
      _returnTimes = widget.prefetchedReturnTimes ?? [];
      _isLoadingBusDetails = false;
      _applyPrefetchedPrice();
    } else {
      _fetchBusDetails();
    }
  }

  bool get _canSelectSeats {
    return _nameCtrl.text.isNotEmpty && _selectedTime != null && _priceCtrl.text.isNotEmpty;
  }

  void _applyPrefetchedPrice() {
    final tid = widget.prefetchedTransportTypeId;
    final normal = widget.prefetchedRouteNormalPrice ?? 0;
    final semi = widget.prefetchedRouteSemiPrice ?? 0;
    final luxury = widget.prefetchedRouteLuxuryPrice ?? 0;
    if (tid == null) return;
    // mapping: 1 or 4 -> normal, 2 or 5 -> semi, 3 or 6 -> luxury
    if (tid == 1 || tid == 4) {
      _priceCtrl.text = '$normal';
    } else if (tid == 2 || tid == 5) {
      _priceCtrl.text = '$semi';
    } else if (tid == 3 || tid == 6) {
      _priceCtrl.text = '$luxury';
    }
  }

  Future<void> _fetchBusDetails() async {
    setState(() => _isLoadingBusDetails = true);
    try {
      final resp = await http.get(Uri.parse('https://traveller.newgenideas.com/api/get-busdet/${widget.bus.id}'));
      if (resp.statusCode == 200) {
        Logger().d('Bus details response: ${resp.body}');
        final Map<String, dynamic> data = json.decode(resp.body);
        final List<dynamic> timesJson = data['times'] ?? [];
        final List<dynamic> returnJson = data['returntimes'] ?? [];
        final parsedTimes = timesJson.map((t) => BusTime.fromJson(t)).toList();
        final parsedReturn = returnJson.map((t) => BusTime.fromJson(t)).toList();
        setState(() {
          _times = List<BusTime>.from(parsedTimes);
          _returnTimes = List<BusTime>.from(parsedReturn);
          // default selected time based on trip type
          _selectedTime = (_tripType == 'main'
              ? (_times.isNotEmpty ? _times.first : null)
              : (_returnTimes.isNotEmpty ? _returnTimes.first : null));
          _isLoadingBusDetails = false;
        });
        return;
      }
    } catch (e) {
      // ignore and fallback to bus.times
    }
    // fallback to whatever bus.times had
    try {
      setState(() {
        _times = widget.bus.times;
        _selectedTime = _times.isNotEmpty ? _times.first : null;
        _isLoadingBusDetails = false;
      });
    } catch (e) {
      setState(() {
        _times = [];
        _returnTimes = [];
        _selectedTime = null;
        _isLoadingBusDetails = false;
      });
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _mobileCtrl.dispose();
    _nicCtrl.dispose();
    super.dispose();
  }

  Future<void> _goToSeatSelection() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    final picked = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => ChangeNotifierProvider<SeatReservationProvider>(
        create: (_) => SeatReservationProvider(),
        child: SeatReservationMapPage(
          bus: widget.bus,
          seatTypeId: widget.bus.seatTypeId,
          transportType: widget.bus.transportType,
          tripType: _tripType,
          time: _selectedTime?.departureAt ?? '',
          timeId: _selectedTime?.id ?? 0,
          initialDate: _selectedDate,
          normalPrice: (widget.prefetchedRouteNormalPrice ?? 0).toDouble(),
          semiPrice: (widget.prefetchedRouteSemiPrice ?? 0).toDouble(),
          luxuryPrice: (widget.prefetchedRouteLuxuryPrice ?? 0).toDouble(),
          passengerName: _nameCtrl.text,
          passengerTitle: _selectedTitle,
          mobile: _mobileCtrl.text,
          nic: _nicCtrl.text,
        ),
      )),
    );
    setState(() => _isSaving = false);
    if (picked == true) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header section
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1A365D).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.event_seat,
                          color: Color(0xFF1A365D),
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'New Booking',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey[800],
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              widget.bus.transportName,
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[600],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Bus info card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A365D).withOpacity(0.05),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF1A365D).withOpacity(0.1)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Vehicle', style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                              Text(widget.bus.vehicleNumber, style: const TextStyle(fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Route', style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                              Text(widget.bus.routeNum, style: const TextStyle(fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Type', style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                              Text(widget.bus.transportType, style: const TextStyle(fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Passenger Information
                  Text(
                    'Passenger Information',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[800],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Title selector
                  DropdownButtonFormField<String>(
                    value: _selectedTitle,
                    items: const [
                      DropdownMenuItem(value: 'Mr.', child: Text('Mr.')),
                      DropdownMenuItem(value: 'Mrs.', child: Text('Mrs.')),
                      DropdownMenuItem(value: 'Miss', child: Text('Miss')),
                      DropdownMenuItem(value: 'Dr.', child: Text('Dr.')),
                      DropdownMenuItem(value: 'Prof.', child: Text('Prof.')),
                    ],
                    onChanged: (value) => setState(() => _selectedTitle = value!),
                    decoration: InputDecoration(
                      labelText: 'Title',
                      prefixIcon: const Icon(Icons.person),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFF1A365D)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  TextFormField(
                    controller: _nameCtrl,
                    decoration: InputDecoration(
                      labelText: 'Full Name',
                      prefixIcon: const Icon(Icons.person_outline),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFF1A365D)),
                      ),
                    ),
                    validator: (v) => v == null || v.isEmpty ? 'Full name is required' : null,
                  ),
                  const SizedBox(height: 16),
                  
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TextFormField(
                              controller: _mobileCtrl,
                              keyboardType: TextInputType.phone,
                              maxLength: 10,
                              decoration: InputDecoration(
                                labelText: 'Mobile Number',
                                prefixIcon: const Icon(Icons.phone_outlined),
                                counterText: '',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: Colors.grey[300]!),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(color: Color(0xFF1A365D)),
                                ),
                              ),
                              onChanged: (v) {
                                setState(() {
                                  if (v.isEmpty) {
                                    _mobileWarning = null;
                                  } else if (v.length != 10) {
                                    _mobileWarning = 'Mobile number must be 10 digits';
                                  } else if (!RegExp(r'^[0-9]+$').hasMatch(v)) {
                                    _mobileWarning = 'Mobile number must contain only digits';
                                  } else {
                                    _mobileWarning = null;
                                  }
                                });
                              },
                              onFieldSubmitted: (_) {
                                final v = _mobileCtrl.text;
                                setState(() {
                                  if (v.isEmpty) {
                                    _mobileWarning = null;
                                  } else if (v.length != 10) {
                                    _mobileWarning = 'Mobile number must be 10 digits';
                                  } else if (!RegExp(r'^[0-9]+$').hasMatch(v)) {
                                    _mobileWarning = 'Mobile number must contain only digits';
                                  } else {
                                    _mobileWarning = null;
                                  }
                                });
                              },
                            ),
                            if (_mobileWarning != null)
                              Padding(
                                padding: const EdgeInsets.only(left: 8, top: 4),
                                child: Text(
                                  _mobileWarning!,
                                  style: const TextStyle(color: Colors.red, fontSize: 12),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TextFormField(
                              controller: _nicCtrl,
                              decoration: InputDecoration(
                                labelText: 'NIC',
                                prefixIcon: const Icon(Icons.badge_outlined),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: Colors.grey[300]!),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(color: Color(0xFF1A365D)),
                                ),
                              ),
                              onChanged: (v) {
                                setState(() {
                                  if (v.isEmpty) {
                                    _nicWarning = null;
                                  } else {
                                    final oldNicPattern = RegExp(r'^[0-9]{9}[vVxX]$');
                                    final newNicPattern = RegExp(r'^[0-9]{12}$');
                                    if (!oldNicPattern.hasMatch(v) && !newNicPattern.hasMatch(v)) {
                                      _nicWarning = 'NIC must be 9 digits + V/X or 12 digits';
                                    } else {
                                      _nicWarning = null;
                                    }
                                  }
                                });
                              },
                              onFieldSubmitted: (_) {
                                final v = _nicCtrl.text;
                                setState(() {
                                  if (v.isEmpty) {
                                    _nicWarning = null;
                                  } else {
                                    final oldNicPattern = RegExp(r'^[0-9]{9}[vVxX]$');
                                    final newNicPattern = RegExp(r'^[0-9]{12}$');
                                    if (!oldNicPattern.hasMatch(v) && !newNicPattern.hasMatch(v)) {
                                      _nicWarning = 'NIC must be 9 digits + V/X or 12 digits';
                                    } else {
                                      _nicWarning = null;
                                    }
                                  }
                                });
                              },
                            ),
                            if (_nicWarning != null)
                              Padding(
                                padding: const EdgeInsets.only(left: 8, top: 4),
                                child: Text(
                                  _nicWarning!,
                                  style: const TextStyle(color: Colors.red, fontSize: 12),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Trip Details
                  Text(
                    'Trip Details',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[800],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Trip type selection
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () {
                            setState(() {
                              _tripType = 'main';
                              _selectedTime = _times.isNotEmpty ? _times.first : null;
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: _tripType == 'main' ? const Color(0xFF1A365D) : Colors.grey[50],
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: _tripType == 'main' ? const Color(0xFF1A365D) : Colors.grey[300]!,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.arrow_forward,
                                  color: _tripType == 'main' ? Colors.white : Colors.grey[600],
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Main Trip',
                                  style: TextStyle(
                                    color: _tripType == 'main' ? Colors.white : Colors.grey[600],
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: InkWell(
                          onTap: () {
                            setState(() {
                              _tripType = 'return';
                              _selectedTime = _returnTimes.isNotEmpty ? _returnTimes.first : null;
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: _tripType == 'return' ? const Color(0xFF1A365D) : Colors.grey[50],
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: _tripType == 'return' ? const Color(0xFF1A365D) : Colors.grey[300]!,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.arrow_back,
                                  color: _tripType == 'return' ? Colors.white : Colors.grey[600],
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Return Trip',
                                  style: TextStyle(
                                    color: _tripType == 'return' ? Colors.white : Colors.grey[600],
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Time selection
                  _isLoadingBusDetails
                      ? Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.grey[50],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                              SizedBox(width: 12),
                              Text('Loading times...'),
                            ],
                          ),
                        )
                      : DropdownButtonFormField<BusTime>(
                          value: _selectedTime,
                          items: (_tripType == 'main' ? _times : _returnTimes)
                              .map((t) => DropdownMenuItem(
                                    value: t,
                                    child: Row(
                                      children: [
                                        Icon(Icons.schedule, size: 16, color: Colors.grey[600]),
                                        const SizedBox(width: 8),
                                        Text(t.departureAt),
                                      ],
                                    ),
                                  ))
                              .toList(),
                          onChanged: (t) => setState(() => _selectedTime = t),
                          decoration: InputDecoration(
                            labelText: 'Departure Time',
                            prefixIcon: const Icon(Icons.access_time),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: Colors.grey[300]!),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: Color(0xFF1A365D)),
                            ),
                          ),
                        ),
                  const SizedBox(height: 16),

                  // Price field (read-only)
                  TextFormField(
                    controller: _priceCtrl,
                    keyboardType: TextInputType.number,
                    readOnly: true,
                    decoration: InputDecoration(
                      labelText: 'Ticket Price (LKR)',
                      prefixIcon: const Icon(Icons.payments_outlined),
                      suffixIcon: const Icon(Icons.lock_outline, size: 16),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFF1A365D)),
                      ),
                      fillColor: Colors.grey[50],
                      filled: true,
                    ),
                    validator: (v) => v == null || v.isEmpty ? 'Ticket price is required' : null,
                  ),
                  const SizedBox(height: 12),
                  // Select seats button
                

                  // Action buttons
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            side: BorderSide(color: Colors.grey[400]!),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            'Cancel',
                            style: TextStyle(
                              color: Colors.grey[700],
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton(
                          onPressed: _isSaving ? null : _goToSeatSelection,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1A365D),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 0,
                          ),
                          child: _isSaving
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text(
                                  'Next',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 16,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}