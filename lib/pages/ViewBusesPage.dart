import 'package:TimeKeeperLK/constants.dart';
import 'package:TimeKeeperLK/pages/EditBusModal.dart';
import 'package:flutter/material.dart';
import 'package:logger/logger.dart';
import 'package:http/http.dart' as http;
import 'package:TimeKeeperLK/models/bus.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

import 'BusImagesPage.dart';

class ViewBusesPage extends StatefulWidget {
  const ViewBusesPage({super.key});

  @override
  _ViewBusesPageState createState() => _ViewBusesPageState();
}

class _ViewBusesPageState extends State<ViewBusesPage> {
  List<Bus> buses = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadBuses();
  }

  Future<void> _loadBuses() async {
    setState(() {
      isLoading = true;
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.get('userId');
      final response = await http.get(
        Uri.parse('$importurl/get-buses-timekeeper/$userId'),
      );
      Logger().d("Buses response: ${response.body}");
      if (response.statusCode == 200) {
        final Map<String, dynamic> responseData = json.decode(response.body);
        final List<dynamic> data = responseData['buses'] ?? [];
        setState(() {
          buses = data.map((busesJson) => Bus.fromJson(busesJson)).toList();
          isLoading = false;
        });
      } else {
        setState(() {
          isLoading = false;
        });
      }
    } catch (error) {
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isEnglish = Localizations.localeOf(context).languageCode == 'en';

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF1A365D).withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.arrow_back_ios,
              color: Color(0xFF1A365D),
              size: 18,
            ),
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Column(
          children: [
            Text(
              isEnglish ? 'Bus Management' : 'බස්රථ කළමනාකරණය',
              style: const TextStyle(
                color: Color(0xFF1A365D),
                fontSize: 20,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
              ),
            ),
            Text(
              isEnglish ? 'View and manage your buses' : 'ඔබේ බස් රථ බලන්න සහ කළමනාකරණය කරන්න',
              style: const TextStyle(
                color: Color(0xFF64748B),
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
      body: Column(
        children: [
          Expanded(
            child: isLoading
                ? _buildLoadingState(isEnglish)
                : buses.isEmpty
                    ? _buildEmptyState(isEnglish)
                    : Container(
                        margin: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            ),
                          ],
                          border: Border.all(
                            color: const Color(0xFF1A365D).withOpacity(0.1),
                          ),
                        ),
                        child: Column(
                          children: [
                            // Table Header
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    const Color(0xFF1A365D).withOpacity(0.05),
                                    const Color(0xFF2D5A87).withOpacity(0.05),
                                  ],
                                ),
                                borderRadius: const BorderRadius.only(
                                  topLeft: Radius.circular(16),
                                  topRight: Radius.circular(16),
                                ),
                                border: Border(
                                  bottom: BorderSide(
                                    color: const Color(0xFF1A365D).withOpacity(0.1),
                                    width: 1,
                                  ),
                                ),
                              ),
                              child: Row(
                                children: [
                                  _buildTableHeaderCell(
                                    isEnglish ? 'Bus Details' : 'බස් විස්තර',
                                    flex: 3,
                                    icon: Icons.directions_bus,
                                  ),
                                  _buildTableHeaderCell(
                                    isEnglish ? 'Route' : 'මාර්ගය',
                                    flex: 2,
                                    icon: Icons.route,
                                  ),

                                  _buildTableHeaderCell(
                                    isEnglish ? 'Actions' : 'ක්‍රියා',
                                    flex: 2,
                                    icon: Icons.settings,
                                  ),
                                ],
                              ),
                            ),

                            // Table Body
                            Expanded(
                              child: RefreshIndicator(
                                onRefresh: _loadBuses,
                                color: const Color(0xFF1A365D),
                                child: ListView.separated(
                                  padding: const EdgeInsets.all(0),
                                  itemCount: buses.length,
                                  separatorBuilder: (_, __) => Container(
                                    height: 1,
                                    margin: const EdgeInsets.symmetric(horizontal: 20),
                                    color: const Color(0xFF1A365D).withOpacity(0.05),
                                  ),
                                  itemBuilder: (context, index) {
                                    final bus = buses[index];
                                    return _buildTableRow(bus, isEnglish, context, index);
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
          ),
          const SizedBox(height: 14),
        ],
      ),
    );
  }

  Widget _buildTableHeaderCell(String title, {int flex = 1, IconData? icon}) {
    return Expanded(
      flex: flex,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: 14,
              color: const Color(0xFF1A365D),
            ),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1A365D),
                letterSpacing: 0.3,
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTableRow(Bus bus, bool isEnglish, BuildContext context, int index) {
    return Container(
      decoration: BoxDecoration(
        color: index % 2 == 0 ? Colors.transparent : const Color(0xFF1A365D).withOpacity(0.01),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () async {
            await showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (context) => EditBusModal(bus: bus),
            );
            _loadBuses();
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Row(
              children: [
                // Bus Details
                Expanded(
                  flex: 3,
                  child: Row(
                    children: [

                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              bus.transportName ?? 'Unknown Bus',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF1A365D),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              bus.vehicleNumber ?? 'No Number',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF64748B),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Route
                Expanded(
                  flex: 2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: const Color(0xFF10B981).withOpacity(0.3),
                        width: 1,
                      ),
                    ),
                    child: Text(
                      bus.routeNum ?? 'N/A',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF10B981),
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),


                   // Actions
                // Actions
                Expanded(
                  flex: 1,
                  child: InkWell(
                    onTap: () async {
                      await showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (context) => EditBusModal(bus: bus),
                      );
                      _loadBuses();
                    },
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1A365D).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.edit,
                        color: Color(0xFF1A365D),
                        size: 16,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  flex: 1,
                  child: InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => BusImagesPage(busId: bus.id), // 👈 pass busId
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1A365D).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.image,
                        color: Color(0xFF1A365D),
                        size: 16,
                      ),
                    ),
                  ),
                ),

              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingState(bool isEnglish) {
    return Center(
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
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1A365D), Color(0xFF2D5A87)],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const SizedBox(
                width: 32,
                height: 32,
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  strokeWidth: 3,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              isEnglish ? 'Loading bus data...' : 'බස් දත්ත පූරණය වෙමින්...',
              style: const TextStyle(
                fontSize: 16,
                color: Color(0xFF4A5568),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(bool isEnglish) {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(24),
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
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF64748B).withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(
                Icons.table_chart_outlined,
                size: 48,
                color: Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              isEnglish ? 'No Bus Data' : 'බස් දත්ත නැත',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1A365D),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isEnglish
                ? 'No buses have been registered yet.\nAdd your first bus to see the table!'
                : 'තවම බස් රථයක් ලියාපදිංචි කර නැත.\nตารางเห็นするために පළමු බස් එකතු කරන්න!',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF64748B),
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.add, size: 20),
              label: Text(isEnglish ? 'Add First Bus' : 'පළමු බස් එකතු කරන්න'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1A365D),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getTypeColor(String type) {
    switch (type.toLowerCase()) {
      case 'luxury':
        return const Color(0xFF8B5CF6);
      case 'semi luxury':
        return const Color(0xFF06B6D4);
      case 'normal':
        return const Color(0xFF10B981);
      case 'sltb':
      case 'sltb normal':
      case 'sltb semi luxury':
      case 'sltb luxury':
        return const Color(0xFFEF4444);
      default:
        return const Color(0xFF64748B);
    }
  }

  String _getShortType(String type) {
    switch (type.toLowerCase()) {
      case 'semi luxury':
        return 'Semi';
      case 'sltb normal':
        return 'SLTB';
      case 'sltb semi luxury':
        return 'SLTB Semi';
      case 'sltb luxury':
        return 'SLTB Lux';
      default:
        return type.length > 8 ? '${type.substring(0, 8)}...' : type;
    }
  }
}
