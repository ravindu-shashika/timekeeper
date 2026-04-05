import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:logger/logger.dart';
import '../constants.dart';

class UserProvider extends ChangeNotifier {
  String? _userId;
  bool _loading = false;
  int _totalBuses = 0;
  int _reservations = 0;
  int _cancelled = 0;
  Map<DateTime, List<String>> _bookings = {};
  String? _error;

  // Getters
  String? get userId => _userId;
  bool get isLoading => _loading;
  int get totalBuses => _totalBuses;
  int get reservations => _reservations;
  int get cancelled => _cancelled;
  Map<DateTime, List<String>> get bookings => _bookings;
  String? get error => _error;

  void setUserId(String id, {bool fetch = true}) {
    if (_userId == id) return; // avoid duplicate fetches
    _userId = id;
    if (fetch) {
      refreshData();
    } else {
      notifyListeners();
    }
  }

  Future<void> refreshData() async {
    if (_userId == null) return;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      await Future.wait([
        _fetchStats(_userId!),
        // _fetchBookings(_userId!),
      ]);
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> _fetchStats(String userId) async {
    List<String> errors = [];
    // Buses
    try {
      final busesRes = await http.get(Uri.parse('$importurl/get-buses-timekeeper/$userId'));
    Logger().d('Buses response: ${busesRes.statusCode} - ${busesRes.body}');
      if (busesRes.statusCode == 200) {
        final jsonData = json.decode(busesRes.body);
        final list = jsonData['buses'] as List? ?? [];
        _totalBuses = list.length;
      } else {
        errors.add('buses:${busesRes.statusCode}');
      }
    } catch (e) { errors.add('buses:${e.toString()}'); }
    // Reservations
    try {
    //  final reservationsRes = await http.get(Uri.parse('$importurl/reservations-timekeeper/$userId'));
      // if (reservationsRes.statusCode == 200) {
        // final jsonData = json.decode(reservationsRes.body);
        // final list = jsonData['reservations'] as List? ?? [];
        // _reservations = list.length;
        _reservations = 5;
      // } else {
      //   errors.add('reservations:${reservationsRes.statusCode}');
      // }
    } catch (e) { errors.add('reservations:${e.toString()}'); }
    // Cancelled
    try {
      // final cancelledRes = await http.get(Uri.parse('$importurl/cancelled-timekeeper/$userId'));
      // if (cancelledRes.statusCode == 200) {
      //   final jsonData = json.decode(cancelledRes.body);
      //   final list = jsonData['cancelled'] as List? ?? [];
        // _cancelled = list.length;
        _cancelled = 2;
      // } else {
      //   errors.add('cancelled:${cancelledRes.statusCode}');
      // }
    } catch (e) { errors.add('cancelled:${e.toString()}'); }

    if (errors.isNotEmpty) {
      _error = 'Partial load issues: ${errors.join(', ')}';
    }
  }

  Future<void> _fetchBookings(String userId) async {
    try {
      final reservationsRes = await http.get(Uri.parse('$importurl/reservations-timekeeper/$userId'));
      if (reservationsRes.statusCode != 200) {
        _error = 'Bookings load failed (${reservationsRes.statusCode})';
        return;
      }
      final jsonData = json.decode(reservationsRes.body);
      final list = jsonData['reservations'] as List? ?? [];
      Map<DateTime, List<String>> aggregated = {};
      for (var item in list) {
        final dateStr = item['date'] ?? item['reservation_date'] ?? '';
        if (dateStr.isEmpty) continue;
        DateTime? date;
        try { date = DateTime.parse(dateStr); } catch (_) { date = null; }
        if (date == null) continue;
        final key = DateTime(date.year, date.month, date.day);
        final busName = item['bus_name'] ?? item['transport_name'] ?? 'Bus';
        final time = item['time'] ?? item['departure_at'] ?? '';
        final info = time.isNotEmpty ? '$busName - $time' : busName;
        aggregated.putIfAbsent(key, () => []).add(info);
      }
      _bookings = aggregated;
    } catch (e) {
      _error = 'Bookings error: ${e.toString()}';
    }
  }
}
