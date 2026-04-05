import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:TimeKeeperLK/providers/seat_reservation_provider.dart';
import 'package:TimeKeeperLK/models/bus.dart';

class SeatReservationMapPage extends StatefulWidget {
  final Bus bus;
  final int seatTypeId;
  final String? transportType;
  final String tripType; // 'main' or 'return'
  final String time; // departure time string
  final int timeId; // schedule id
  final double normalPrice;
  final double semiPrice;
  final double luxuryPrice;
  final DateTime? initialDate;

  final String passengerName;
  final String passengerTitle;
  final String mobile;
  final String nic;
  const SeatReservationMapPage({
    super.key,
    required this.bus,
    required this.seatTypeId,
    this.transportType,
    required this.tripType,
    required this.time,
    required this.timeId,
    required this.normalPrice,
    required this.semiPrice,
    required this.luxuryPrice,
    this.initialDate,
    required this.passengerName,
    required this.passengerTitle,
    required this.mobile,
    required this.nic,
  });

  @override
  State<SeatReservationMapPage> createState() => _SeatReservationMapPageState();
}

class _SeatReservationMapPageState extends State<SeatReservationMapPage> {
  DateTime? selectedDate;
  late String tripType;

  @override
  void initState() {
    super.initState();
    tripType = widget.tripType;
    selectedDate = widget.initialDate ?? DateTime.now();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<SeatReservationProvider>(context, listen: false);
      provider.initializeSeatLayout(widget.seatTypeId);
      provider.setSelectedFare(widget.transportType);
      provider.fetchAvailableSeats(widget.bus.id, tripType, selectedDate!, timeId: widget.timeId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<SeatReservationProvider>(context);
    final isEnglish = Localizations.localeOf(context).languageCode == 'en';

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A365D),
        elevation: 0,
        title: Text(
          '${widget.bus.transportName} - ${widget.bus.vehicleNumber}',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: provider.loadingSeats 
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF1A365D))) 
          : Column(
              children: [
                _buildSeatLegend(isEnglish),
                Expanded(child: _buildSeatLayoutSwitcher(provider, isEnglish)),
                _buildBottomReservationBar(provider, isEnglish),
              ],
            ),
    );
  }

  // Switch between different seat layout widgets by seatType.
  Widget _buildSeatLayoutSwitcher(SeatReservationProvider provider, bool isEnglish) {
    switch (widget.seatTypeId) {
      case 1:
        // Keep existing layout for seat type 1
        return _buildSeatMap(provider, isEnglish);
      case 2:
        return SeatLayoutType2(
          provider: provider,
          isEnglish: isEnglish,
          seatBuilder: (idx) => _buildSeat(provider, idx, margin: 0, width: 54, height: 54),
          seatBuilderTight: (idx) => _buildSeat(provider, idx, margin: 0, width: 54, height: 54),
        );
      case 2:
        return SeatLayoutType2(
          provider: provider,
          isEnglish: isEnglish,
          seatBuilder: (idx) => _buildSeat(provider, idx, margin: 0, width: 54, height: 54),
          seatBuilderTight: (idx) => _buildSeat(provider, idx, margin: 0, width: 54, height: 54),
        );
        return SeatLayoutType4(
          provider: provider,
          isEnglish: isEnglish,
          seatBuilder: (idx) => _buildSeat(provider, idx),
        );
      case 5:
        return SeatLayoutType5(
          provider: provider,
          isEnglish: isEnglish,
          seatBuilder: (idx) => _buildSeat(provider, idx),
        );
      default:
        return _buildSeatMap(provider, isEnglish);
    }
  }

  Widget _buildSeatLegend(bool isEnglish) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildLegendItem(
            const Color(0xFFDC2626), 
            Colors.white, 
            'Booked'
          ),
          _buildLegendItem(
            Colors.white, 
            const Color(0xFF6B7280), 
            'Available'
          ),
          // Counter status removed
          _buildLegendItem(
            const Color(0xFF059669), 
            Colors.white, 
            'Processing'
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(Color bgColor, Color textColor, String label) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: bgColor == Colors.white ? const Color(0xFF6B7280) : bgColor, width: 2),
          ),
          child: Center(
            child: Text(
              '01',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: Colors.grey[700],
          ),
        ),
      ],
    );
  }

  Widget _buildSeatMap(SeatReservationProvider provider, bool isEnglish) {
    if (provider.rowsLayout.isEmpty) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFF1A365D)));
    }
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: SingleChildScrollView(
        child: Column(
          children: [
            // Bus front indicator
            Container(
              width: 80,
              height: 6,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF1A365D),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            Text(
              isEnglish ? 'FRONT' : 'ඉදිරිය',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: Colors.grey[600],
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(height: 8),
            ...provider.rowsLayout.asMap().entries.map((entry) {
              final rowIndex = entry.key;
              final row = entry.value;
              final isFinalRow = rowIndex == provider.rowsLayout.length - 1;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: _buildRowChildren(provider, row, isFinalRow),
                ),
              );
            }).toList(),
            const SizedBox(height: 20), // Extra padding at bottom
          ],
        ),
      ),
    );
  }

  List<Widget> _buildRowChildren(SeatReservationProvider provider, List<int> row, bool isFinalRow) {
    
    // Special case: if a row contains exactly seats 46,47,48 (display numbers)
    // treat it as a door row with only right-side seats and placeholders on the left.
    final displaySeats = row.map((i) => i + 1).toList()..sort();
    if (displaySeats.length == 3 &&
        displaySeats.first == 46 &&
        displaySeats[1] == 47 &&
        displaySeats.last == 48) {
      final seats = displaySeats.map((ds) => _buildSeat(provider, ds - 1, width: 54, height: 54, margin: 0)).toList();
      return [
        SizedBox(
          width: 6 * 54.0,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: seats,
          ),
        ),
      ];
    }

    // Final row with 6 seats spanning the full width (bench-like last row)
    if (isFinalRow && row.length >= 6) {
      final seatWidgets = row.take(6).map((idx) => _buildSeat(provider, idx, width: 54, height: 54, margin: 0)).toList();
      // Remove space between seats: use MainAxisAlignment.center and no spacing
      return [
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: seatWidgets,
          ),
        ),
      ];
    }
    
    // For standard 2+3 layout (like in the image)
    // Standard rows: group 2 (left) and 3 (right) and stretch to full width
    if (row.length >= 5) {
      final left = [
        _buildSeat(provider, row[0], width: 54, height: 54, margin: 0),
        _buildSeat(provider, row[1], width: 54, height: 54, margin: 0),
      ];
      final right = [
        _buildSeat(provider, row[2], width: 54, height: 54, margin: 0),
        _buildSeat(provider, row[3], width: 54, height: 54, margin: 0),
        _buildSeat(provider, row[4], width: 54, height: 54, margin: 0),
      ];
      return [
        SizedBox(
          width: 6 * 54.0, // match last row width
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(children: left),
              Row(children: right),
            ],
          ),
        ),
      ];
    }

    // Fallback for other row shapes: still stretch full width
    final fallback = row.map((idx) => _buildSeat(provider, idx, width: 54, height: 54, margin: 0)).toList();
    return [
      Expanded(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: fallback,
        ),
      ),
    ];
  }

  Widget _buildSeat(SeatReservationProvider p, int idx, {double margin = 1.5, double width = 42, double height = 42}) {
    final isSelected = p.selectedSeats.contains(idx);
    final status = p.seatStatus[idx] ?? 0;
    final displayNumber = idx + 1;
    
    Color bgColor;
    Color borderColor;
    Color textColor;
    
    switch (status) {
      case 1: // Booked - Red
        bgColor = const Color(0xFFDC2626);
        borderColor = const Color(0xFFB91C1C);
        textColor = Colors.white;
        break;
      case 2: // Processing (Ongoing) - Green
        bgColor = const Color(0xFF059669);
        borderColor = const Color(0xFF047857);
        textColor = Colors.white;
        break;
      default: // Available or Selected
        if (isSelected) {
          bgColor = const Color(0xFF059669); // Processing - Green
          borderColor = const Color(0xFF047857);
          textColor = Colors.white;
        } else {
          bgColor = Colors.white; // Available
          borderColor = const Color(0xFF6B7280);
          textColor = const Color(0xFF374151);
        }
    }

    return GestureDetector(
      onTap: status == 0 ? () => p.toggleSeatSelection(idx, context) : null,
      child: Container(
        margin: EdgeInsets.all(margin),
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: borderColor, width: 2),
        ),
        child: Stack(
          children: [
            // Seat base
            Positioned(
              bottom: 7,
              left: 7,
              right: 7,
              child: Container(
                height: 5,
                decoration: BoxDecoration(
                  color: borderColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            // Seat number
            Center(
              child: Text(
                '$displayNumber',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                  color: textColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomReservationBar(SeatReservationProvider provider, bool isEnglish) {
    final perSeat = provider.getPerSeatPriceForFare(provider.selectedFare, widget.normalPrice, widget.semiPrice, widget.luxuryPrice);
    final computedBase = perSeat * provider.selectedSeats.length;
    final computedTotal = (computedBase + provider.bookingFee).round();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (provider.selectedSeats.isNotEmpty) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isEnglish ? 'Selected Seats:' : 'තෝරාගත් ආසන:',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[700],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A365D).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      provider.selectedSeats.map((i) => '${i + 1}').join(', '),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1A365D),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isEnglish ? 'Total Amount:' : 'මුළු මුදල:',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[800],
                    ),
                  ),
                  Text(
                    'Rs. $computedTotal',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1A365D),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: provider.selectedSeats.isEmpty ? null : () async {
                  // Check for seat status conflicts before saving
                  bool hasConflict = false;
                  for (final seat in provider.selectedSeats) {
                    final status = provider.seatStatus[seat] ?? 0;
                    if (status == 1 || status == 2) {
                      hasConflict = true;
                      break;
                    }
                  }
                  if (hasConflict) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(isEnglish ? 'Some selected seats are already booked or processing. Please reselect.' : 'තෝරාගත් ආසන කිහිපයක් දැනටමත් වෙන් කර ඇත. නැවත තෝරන්න.')),
                    );
                    provider.fetchAvailableSeats(widget.bus.id, tripType, selectedDate!, timeId: widget.timeId);
                    setState(() {});
                    return;
                  }
                  final result = await showDialog<bool>(
                    context: context,
                    builder: (_) => AlertDialog(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      title: Text(
                        isEnglish ? 'Confirm Reservation' : 'වෙන්කිරීම තහවුරු කරන්න',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      content: Text(
                        isEnglish 
                            ? 'Reserve ${provider.selectedSeats.length} seat(s) for Rs. $computedTotal?'
                            : 'ආසන ${provider.selectedSeats.length}ක් Rs. $computedTotal කට වෙන් කරන්නද?',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(false),
                          child: Text(
                            isEnglish ? 'Cancel' : 'අවලංගු කරන්න',
                            style: TextStyle(color: Colors.grey[600]),
                          ),
                        ),
                        ElevatedButton(
                          onPressed: () => Navigator.of(context).pop(true),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1A365D),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          child: Text(
                            isEnglish ? 'Confirm' : 'තහවුරු කරන්න',
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  );
                  if (result == true) {
                    final now = DateTime.now();
                    final dateStr = DateFormat('yyyy-MM-dd').format(selectedDate!);
                    for (final seat in provider.selectedSeats) {
                      final expiresAt = now.add(const Duration(minutes: 10));
                      final doc = await FirebaseFirestore.instance.collection('reservation').add({
                        'transport_id': widget.bus.id,
                        'route_id': widget.bus.routeId,
                        'seat_id': seat + 1,
                        'date': dateStr,
                        'time': widget.time,
                        'time_id': widget.timeId,
                        'total': computedTotal,
                        'passenger_title': widget.passengerTitle,
                        'passenger_name': widget.passengerName,
                        'nic': widget.nic,
                        'mobile': widget.mobile,
                        'booking_type': tripType,
                        'fare_type': provider.selectedFare,
                        'booking_fee': provider.bookingFee,
                        'status': 'booked',
                        'timestamp': FieldValue.serverTimestamp(),
                        'expiresAt': Timestamp.fromDate(expiresAt),
                      });
                      provider.ongoingReservationDocIds[seat] = doc.id;
                      provider.selectedSeatExpiresAt[seat] = expiresAt;
                      provider.seatStatus[seat] = 1;
                    }
                    provider.startTimer();
                    setState(() {});
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(isEnglish ? 'Booking Success!' : 'වෙන්කිරීම සාර්ථකයි!')),
                    );
                    Navigator.of(context).pop(true);
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: provider.selectedSeats.isEmpty 
                      ? Colors.grey[300] 
                      : const Color(0xFF1A365D),
                  foregroundColor: provider.selectedSeats.isEmpty 
                      ? Colors.grey[500] 
                      : Colors.white,
                  elevation: provider.selectedSeats.isEmpty ? 0 : 4,
                  shadowColor: const Color(0xFF1A365D).withOpacity(0.3),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: Text(
                  provider.selectedSeats.isEmpty
                      ? (isEnglish ? 'Select Seats' : 'ආසන තෝරන්න')
                      : (isEnglish ? 'Next' : 'ඊළඟ'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ===== Additional seat layout widgets (stubs) =====
typedef SeatBuilder = Widget Function(int index);

class SeatLayoutType2 extends StatelessWidget {
  final SeatReservationProvider provider;
  final bool isEnglish;
  final SeatBuilder seatBuilder;
  final SeatBuilder seatBuilderTight; // zero-margin seats
  const SeatLayoutType2({super.key, required this.provider, required this.isEnglish, required this.seatBuilder, required this.seatBuilderTight});
  @override
  Widget build(BuildContext context) {
    // Custom layout: 2 + aisle + 2 for all rows, and last row has 5 seats across.
    // We render each row as five equal-width columns so the last row width matches other rows.
    return _TypeScaffold(
      child: SingleChildScrollView(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Bus front indicator
            Container(
              width: 80,
              height: 6,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF1A365D),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            Text(
              isEnglish ? 'FRONT' : 'ඉදිරිය',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: Colors.grey[600],
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(height: 12),
            ...provider.rowsLayout.asMap().entries.map((entry) {
              final row = entry.value;
              final isLastRow = row.length == 5;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: _buildType2RowColumns(row, isLastRow),
                ),
              );
            }).toList(),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  // Build five equal-width columns so every row matches the last row width: [col0, col1, col2, col3, col4]
  // For normal rows: seats in col0, col1, (col2 = aisle empty), col3, col4
  // For last row: seats occupy all five columns
  List<Widget> _buildType2RowColumns(List<int> row, bool isLastRow) {
    // Last row: 5 seats in a single row
    if (isLastRow && row.length == 5) {
      return [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: row.map((idx) => seatBuilderTight(idx)).toList(),
        ),
      ];
    }

    // Normal rows: left 2, aisle gap, right 2 (no space between double seats)
    if (row.length == 4) {
      return [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            seatBuilderTight(row[0]),
            seatBuilderTight(row[1]),
            const SizedBox(width: 22),
            const SizedBox(width: 32), // aisle gap
            seatBuilderTight(row[2]),
            seatBuilderTight(row[3]),
          ],
        ),
      ];
    }

    // Fallback for incomplete rows
    return [
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: row.map((idx) => seatBuilderTight(idx)).toList(),
      ),
    ];
  }
}

class SeatLayoutType3 extends StatelessWidget {
  final SeatReservationProvider provider;
  final bool isEnglish;
  final SeatBuilder seatBuilder;
  const SeatLayoutType3({super.key, required this.provider, required this.isEnglish, required this.seatBuilder});
  @override
  Widget build(BuildContext context) {
    return _TypeScaffold(child: _TypeCommonGrid(provider: provider, seatBuilder: seatBuilder));
  }
}

class SeatLayoutType4 extends StatelessWidget {
  final SeatReservationProvider provider;
  final bool isEnglish;
  final SeatBuilder seatBuilder;
  const SeatLayoutType4({super.key, required this.provider, required this.isEnglish, required this.seatBuilder});
  @override
  Widget build(BuildContext context) {
    return _TypeScaffold(child: _TypeCommonGrid(provider: provider, seatBuilder: seatBuilder));
  }
}

class SeatLayoutType5 extends StatelessWidget {
  final SeatReservationProvider provider;
  final bool isEnglish;
  final SeatBuilder seatBuilder;
  const SeatLayoutType5({super.key, required this.provider, required this.isEnglish, required this.seatBuilder});
  @override
  Widget build(BuildContext context) {
    return _TypeScaffold(child: _TypeCommonGrid(provider: provider, seatBuilder: seatBuilder));
  }
}

class _TypeScaffold extends StatelessWidget {
  final Widget child;
  const _TypeScaffold({required this.child});
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 500),
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: child,
      ),
    );
  }
}

class _TypeCommonGrid extends StatelessWidget {
  final SeatReservationProvider provider;
  final SeatBuilder seatBuilder;
  const _TypeCommonGrid({required this.provider, required this.seatBuilder});
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        children: provider.rowsLayout.map((row) => Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: row.map(seatBuilder).toList(),
        )).toList(),
      ),
    );
  }
}
