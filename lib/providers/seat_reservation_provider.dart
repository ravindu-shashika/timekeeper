import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'dart:async';

class SeatReservationProvider extends ChangeNotifier {
  // State variables
  List<int> selectedSeats = [];
  Map<int, int> seatStatus = {}; // 0: available, 1: booked, 2: ongoing
  Map<int, String> ongoingReservationDocIds = {};
  Map<int, DateTime> selectedSeatExpiresAt = {};
  bool loadingSeats = false;
  
  // Seat layout variables
  int seatCount = 54;
  int seatsPerRow = 5;
  int lastSeatRow = 6; // Number of seats in the last row (default 6 for 2+3 layout)
  List<List<int>> rowsLayout = [];
  
  // Booking variables
  String selectedFare = 'normal';
  final double bookingFee = 100.00;

  Timer? _timer;

  void initializeSeatLayout(int seatType) {
    switch (seatType) {
      case 1:
        // 2+3 layout (2 seats left | aisle | 3 seats right)
        seatCount = 54;
        seatsPerRow = 5;
        lastSeatRow = 6;
        break;
      case 2:
        // 2+2 layout (all rows 4 seats, last row 5 seats, no empty slots)
        seatCount = 49;
        seatsPerRow = 4;
        lastSeatRow = 5;
        break;
      case 3:
        // 2+4 layout (2 seats left | aisle | 4 seats right)
        seatCount = 54;
        seatsPerRow = 6;
        lastSeatRow = 5;
        break;
      default:
        seatCount = 54;
        seatsPerRow = 5;
        break;
    }
    rowsLayout = _computeRowsLayout();
    seatStatus = List.generate(seatCount, (index) => 0).asMap().map((k, v) => MapEntry(k, v));
    notifyListeners();
  }

  List<List<int>> _computeRowsLayout() {
    // Special handling for 2+2 layout (case 2): all rows 4 seats, last row 5 seats, no empty slots
    if (seatsPerRow == 4 && lastSeatRow == 5 && seatCount == 49) {
      final int numFullRows = (seatCount - lastSeatRow) ~/ seatsPerRow; // 44/4 = 11
      List<List<int>> rows = [];
      int idx = 0;
      for (int i = 0; i < numFullRows; i++) {
        rows.add(List.generate(seatsPerRow, (j) => idx++));
      }
      // Last row with 5 seats
      rows.add(List.generate(lastSeatRow, (j) => idx++));
      return rows;
    }
    // Default: reserve the last 6 seats to be in the final row (indices seatCount-6 .. seatCount-1)
    const int reserveLast = 6;
    final int reserveStart = seatCount - reserveLast;
    List<int> remaining = [];
    if (reserveStart > 0) {
      remaining = List.generate(reserveStart, (i) => i);
    }

    List<List<int>> rows = [];
    for (int i = 0; i < remaining.length; i += seatsPerRow) {
      int end = (i + seatsPerRow) < remaining.length ? (i + seatsPerRow) : remaining.length;
      rows.add(remaining.sublist(i, end));
    }

    // Add final reserved row with 6 seats
    if (reserveLast <= seatCount) {
      rows.add(List.generate(reserveLast, (i) => reserveStart + i));
    }

    return rows;
  }

  void setSelectedFare(String? transportType) {
    if (transportType != null && transportType.isNotEmpty) {
      final t = transportType.toLowerCase();
      if (t.contains('semi')) selectedFare = 'semi';
      else if (t.contains('lux')) selectedFare = 'luxury';
      else selectedFare = 'normal';
    }
    notifyListeners();
  }

  double getPerSeatPriceForFare(String fare, double normalPrice, double semiPrice, double luxuryPrice) {
    try {
      if (fare == 'semi') return semiPrice;
      if (fare == 'luxury') return luxuryPrice;
    } catch (_) {}
    return normalPrice;
  }

  void toggleSeatSelection(int index, BuildContext context) {
    // If seat is not available, show a helpful message instead of silently ignoring
    final status = seatStatus[index] ?? 0;
    if (status != 0) {
      if (status == 1) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('This seat is already booked'))
        );
      } else if (status == 2) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('This seat is temporarily reserved by another user'))
        );
      }
      return;
    }

    if (selectedSeats.contains(index)) {
      selectedSeats.remove(index);
    } else {
      selectedSeats.add(index);
    }
    notifyListeners();
  }

  Future<void> fetchAvailableSeats(int busId, String tripType, DateTime selectedDate, {int? timeId}) async {
    loadingSeats = true;
    notifyListeners();

    seatStatus.clear();
    ongoingReservationDocIds.clear();
    selectedSeatExpiresAt.clear();

    final dateStr = DateFormat('yyyy-MM-dd').format(selectedDate);
    Query<Map<String, dynamic>> base = FirebaseFirestore.instance
        .collection('reservation')
        .where('transport_id', isEqualTo: busId)
        .where('date', isEqualTo: dateStr);

    if (timeId != null) {
      base = base.where('time_id', isEqualTo: timeId);
    }

    final query = await base.get();

    final now = DateTime.now();
    for (var doc in query.docs) {
      final seatDisplayNumber = (doc['seat_id'] as num).toInt();
      final seatIndex = seatDisplayNumber - 1; // Convert display number (1-54) to index (0-53)
      final status = doc['status'] ?? 'booked';
      if (status == 'booked') {
        seatStatus[seatIndex] = 1;
      } else if (status == 'ongoing') {
        final expiresAt = doc.data().containsKey('expiresAt') ? (doc['expiresAt'] as Timestamp).toDate() : null;
        if (expiresAt != null && expiresAt.isBefore(now)) {
          await FirebaseFirestore.instance.collection('reservation').doc(doc.id).delete();
          continue;
        }
        seatStatus[seatIndex] = 2;
        ongoingReservationDocIds[seatIndex] = doc.id;
        if (selectedSeats.contains(seatIndex) && expiresAt != null) {
          selectedSeatExpiresAt[seatIndex] = expiresAt;
        }
      }
    }

    if (selectedSeatExpiresAt.isNotEmpty) {
      _startTimer();
    }

    loadingSeats = false;
    notifyListeners();
  }

  void _startTimer() {
    _timer?.cancel();
    if (selectedSeatExpiresAt.isEmpty) return;

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final now = DateTime.now();
      final expiredSeats = <int>[];

      selectedSeatExpiresAt.forEach((seat, expiresAt) {
        if (expiresAt.isBefore(now)) {
          expiredSeats.add(seat);
        }
      });

      if (expiredSeats.isNotEmpty) {
        for (final seat in expiredSeats) {
          selectedSeats.remove(seat);
          selectedSeatExpiresAt.remove(seat);
          if (ongoingReservationDocIds.containsKey(seat)) {
            FirebaseFirestore.instance.collection('reservation').doc(ongoingReservationDocIds[seat]!).delete();
            ongoingReservationDocIds.remove(seat);
          }
          seatStatus[seat] = 0;
        }
      }

      notifyListeners();

      if (selectedSeatExpiresAt.isEmpty) {
        _timer?.cancel();
      }
    });
  }

  void startTimer() {
    _startTimer();
  }

  void cancelTimer() {
    _timer?.cancel();
    notifyListeners();
  }

  /// Returns the minimum remaining duration among selected seats' expiresAt, or null
  /// if no expirations are being tracked.
  Duration? getRemainingDuration() {
    if (selectedSeatExpiresAt.isEmpty) return null;
    final now = DateTime.now();
    DateTime? earliest;
    for (final dt in selectedSeatExpiresAt.values) {
      if (earliest == null || dt.isBefore(earliest)) earliest = dt;
    }
    if (earliest == null) return null;
    final diff = earliest.difference(now);
    return diff.isNegative ? Duration.zero : diff;
  }

  String formatDuration(Duration d) {
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  /// Mark ongoing reservation documents (by doc id) as booked after successful payment.
  Future<bool> markReservationsAsBooked(Map<int, String> reservationDocIds, String paymentId) async {
    if (reservationDocIds.isEmpty) return false;
    final batch = FirebaseFirestore.instance.batch();
    final now = FieldValue.serverTimestamp();
    for (final entry in reservationDocIds.entries) {
      final docRef = FirebaseFirestore.instance.collection('reservation').doc(entry.value);
      batch.update(docRef, {
        'status': 'booked',
        'payment_status': 'paid',
        'payment_id': paymentId,
        'booked_at': now,
      });
    }
    try {
      await batch.commit();
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<void> cancelOngoingReservations(BuildContext context, bool isEnglish) async {
    if (ongoingReservationDocIds.isEmpty) return;
    
    final proceed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isEnglish ? 'Cancel Reservations' : 'වෙන්කිරීම් අවලංගු කරන්න'),
        content: Text(isEnglish
            ? 'Are you sure you want to cancel the temporary reservations? This will delete the reservation hold.'
            : 'ඔබ ප්‍රතික්ෂේප කිරීමේ වෙන්කිරීම් අවලංගු කිරීමට බලාපොරොත්තුද? මෙය තාවකාලික වෙන්කිරීම් මකා දමයි.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: Text(isEnglish ? 'No' : 'නැහැ')),
          ElevatedButton(onPressed: () => Navigator.of(ctx).pop(true), child: Text(isEnglish ? 'Yes, Cancel' : 'ඔව්, අවලංගු කරන්න')),
        ],
      ),
    );
    
    if (proceed != true) return;

    try {
      final batch = FirebaseFirestore.instance.batch();
      for (final docId in ongoingReservationDocIds.values) {
        final ref = FirebaseFirestore.instance.collection('reservation').doc(docId);
        batch.delete(ref);
      }
      await batch.commit();

      // Clear local state
      final seatsToClear = ongoingReservationDocIds.keys.toList();
      for (final s in seatsToClear) {
        seatStatus[s] = 0;
        selectedSeats.remove(s);
        selectedSeatExpiresAt.remove(s);
      }
      ongoingReservationDocIds.clear();
      _timer?.cancel();
      
      notifyListeners();
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(isEnglish ? 'Reservations cancelled' : 'වෙන්කිරීම් අවලංගු කරන ලදි'))
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Cancel failed: $e')));
    }
  }

  void clearSelectedSeats() {
    selectedSeats.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
