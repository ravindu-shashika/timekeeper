import 'package:TimeKeeperLK/constants.dart';
import 'package:TimeKeeperLK/pages/EditTimeModal.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class ViewBusTimesPage extends StatefulWidget {
  const ViewBusTimesPage({super.key});

  @override
  State<ViewBusTimesPage> createState() => _ViewBusTimesPageState();
}

class _ViewBusTimesPageState extends State<ViewBusTimesPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool isLoading = true;
  List<dynamic> times = [];
  List<dynamic> returnTimes = [];
  List<dynamic> allTimes = [];
  List<dynamic> allReturnTimes = [];
  List<dynamic> routes = [];

  // Search and Filter
  TextEditingController searchController = TextEditingController();
  String? selectedRouteId;
  String searchQuery = '';

  // Pagination variables
  int currentPageTimes = 1;
  int currentPageReturnTimes = 1;
  final int itemsPerPage = 10;
  bool isLoadingMoreTimes = false;
  bool isLoadingMoreReturnTimes = false;
  bool hasMoreTimes = true;
  bool hasMoreReturnTimes = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadBusTimes();
    _loadRoutes();
    searchController.addListener(_onSearchChanged);
  }

  void _onSearchChanged() {
    setState(() {
      searchQuery = searchController.text.toLowerCase();
      _filterTimes();
    });
  }

  void _filterTimes() {
    // Filter departure times
    List<dynamic> filteredTimes = allTimes.where((time) {
      // Check for search query
      bool matchesSearch = searchQuery.isEmpty ||
          (time['route']?['route_num']
                  ?.toString()
                  .toLowerCase()
                  .contains(searchQuery) ??
              false) ||
          (time['route']?['from_en']
                  ?.toString()
                  .toLowerCase()
                  .contains(searchQuery) ??
              false) ||
          (time['route']?['to_en']
                  ?.toString()
                  .toLowerCase()
                  .contains(searchQuery) ??
              false) ||
          (time['route']?['from_si']
                  ?.toString()
                  .toLowerCase()
                  .contains(searchQuery) ??
              false) ||
          (time['route']?['to_si']
                  ?.toString()
                  .toLowerCase()
                  .contains(searchQuery) ??
              false) ||
          (time['bus']?['vehicle_number']
                  ?.toString()
                  .toLowerCase()
                  .contains(searchQuery) ??
              false);

      // Check for route filter
      // We check both time['route_id'] and time['route']?['id'] to be safe
      String? timeRouteId =
          time['route_id']?.toString() ?? time['route']?['id']?.toString();
      bool matchesRoute =
          selectedRouteId == null || timeRouteId == selectedRouteId;

      return matchesSearch && matchesRoute;
    }).toList();

    // Filter return times
    List<dynamic> filteredReturnTimes = allReturnTimes.where((time) {
      // Check for search query
      bool matchesSearch = searchQuery.isEmpty ||
          (time['route']?['route_num']
                  ?.toString()
                  .toLowerCase()
                  .contains(searchQuery) ??
              false) ||
          (time['route']?['from_en']
                  ?.toString()
                  .toLowerCase()
                  .contains(searchQuery) ??
              false) ||
          (time['route']?['to_en']
                  ?.toString()
                  .toLowerCase()
                  .contains(searchQuery) ??
              false) ||
          (time['route']?['from_si']
                  ?.toString()
                  .toLowerCase()
                  .contains(searchQuery) ??
              false) ||
          (time['route']?['to_si']
                  ?.toString()
                  .toLowerCase()
                  .contains(searchQuery) ??
              false) ||
          (time['bus']?['vehicle_number']
                  ?.toString()
                  .toLowerCase()
                  .contains(searchQuery) ??
              false);

      // Check for route filter
      String? timeRouteId =
          time['route_id']?.toString() ?? time['route']?['id']?.toString();
      bool matchesRoute =
          selectedRouteId == null || timeRouteId == selectedRouteId;

      return matchesSearch && matchesRoute;
    }).toList();

    setState(() {
      times = filteredTimes;
      returnTimes = filteredReturnTimes;
    });
  }

  Future<void> _loadRoutes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.get('userId');
      final response = await http.get(
        Uri.parse('$importurl/get-routs-timekeeper/$userId'),
      );
      if (response.statusCode == 200) {
        setState(() {
          routes = json.decode(response.body);
        });
      }
    } catch (error) {
      print('Error loading routes: $error');
    }
  }

  Future<void> _loadBusTimes({bool isRefresh = false}) async {
    if (isRefresh) {
      setState(() {
        isLoading = true;
        currentPageTimes = 1;
        currentPageReturnTimes = 1;
        times.clear();
        returnTimes.clear();
        hasMoreTimes = true;
        hasMoreReturnTimes = true;
      });
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.get('userId');
      final response = await http.get(
        Uri.parse(
            '$importurl/get-bustimes-timekeeper/$userId?page=1&limit=$itemsPerPage'),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        setState(() {
          allTimes = data['times'] ?? [];
          allReturnTimes = data['return_times'] ?? [];
          times = allTimes;
          returnTimes = allReturnTimes;
          hasMoreTimes = (data['times']?.length ?? 0) >= itemsPerPage;
          hasMoreReturnTimes =
              (data['return_times']?.length ?? 0) >= itemsPerPage;
          isLoading = false;
          _filterTimes();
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

  Future<void> _loadMoreData(bool isReturnTab) async {
    if (isReturnTab) {
      if (isLoadingMoreReturnTimes || !hasMoreReturnTimes) return;
      setState(() {
        isLoadingMoreReturnTimes = true;
      });
    } else {
      if (isLoadingMoreTimes || !hasMoreTimes) return;
      setState(() {
        isLoadingMoreTimes = true;
      });
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.get('userId');
      final page =
          isReturnTab ? currentPageReturnTimes + 1 : currentPageTimes + 1;

      final response = await http.get(
        Uri.parse(
            '$importurl/get-bustimes-timekeeper/$userId?page=$page&limit=$itemsPerPage&type=${isReturnTab ? 'return' : 'departure'}'),
      );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        final newItems =
            isReturnTab ? (data['return_times'] ?? []) : (data['times'] ?? []);

        setState(() {
          if (isReturnTab) {
            allReturnTimes.addAll(newItems);
            currentPageReturnTimes = page;
            hasMoreReturnTimes = newItems.length >= itemsPerPage;
            isLoadingMoreReturnTimes = false;
          } else {
            allTimes.addAll(newItems);
            currentPageTimes = page;
            hasMoreTimes = newItems.length >= itemsPerPage;
            isLoadingMoreTimes = false;
          }
          _filterTimes();
        });
      } else {
        setState(() {
          if (isReturnTab) {
            isLoadingMoreReturnTimes = false;
          } else {
            isLoadingMoreTimes = false;
          }
        });
      }
    } catch (error) {
      setState(() {
        if (isReturnTab) {
          isLoadingMoreReturnTimes = false;
        } else {
          isLoadingMoreTimes = false;
        }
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
              isEnglish ? 'Bus Schedule Management' : 'බස් කාලසටහන් කළමනාකරණය',
              style: const TextStyle(
                color: Color(0xFF1A365D),
                fontSize: 20,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
              ),
            ),
            Text(
              isEnglish
                  ? 'View and manage bus times'
                  : 'බස් වේලාවන් බලන්න සහ කළමනාකරණය කරන්න',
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
          // Search and Filter Section
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                // Search Bar
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFFE2E8F0),
                    ),
                  ),
                  child: TextField(
                    controller: searchController,
                    style: const TextStyle(fontSize: 14),
                    decoration: InputDecoration(
                      hintText: isEnglish
                          ? 'Search by route number, location, vehicle...'
                          : 'මාර්ග අංකය, ස්ථානය, වාහනය අනුව සොයන්න...',
                      hintStyle: const TextStyle(
                        color: Color(0xFF94A3B8),
                        fontSize: 13,
                      ),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: Color(0xFF64748B),
                        size: 20,
                      ),
                      suffixIcon: searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(
                                Icons.clear_rounded,
                                color: Color(0xFF64748B),
                                size: 20,
                              ),
                              onPressed: () {
                                searchController.clear();
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Filter by Route
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFFE2E8F0),
                    ),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: selectedRouteId,
                      isExpanded: true,
                      hint: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.filter_list_rounded,
                              color: Color(0xFF64748B),
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              isEnglish
                                  ? 'Filter by Route'
                                  : 'මාර්ගය අනුව පෙරීම',
                              style: const TextStyle(
                                color: Color(0xFF94A3B8),
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      icon: const Padding(
                        padding: EdgeInsets.only(right: 16),
                        child: Icon(
                          Icons.arrow_drop_down_rounded,
                          color: Color(0xFF64748B),
                        ),
                      ),
                      items: [
                        DropdownMenuItem<String>(
                          value: null,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.all_inclusive_rounded,
                                  size: 18,
                                  color: Color(0xFF1A365D),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  isEnglish ? 'All Routes' : 'සියලුම මාර්ග',
                                  style: const TextStyle(fontSize: 14),
                                ),
                              ],
                            ),
                          ),
                        ),
                        ...routes.map((route) {
                          return DropdownMenuItem<String>(
                            value: route['id'].toString(),
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 16),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF1A365D)
                                          .withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      route['route_num']?.toString() ?? '',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF1A365D),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      '${isEnglish ? route['from_en'] : route['from_si']} → ${isEnglish ? route['to_en'] : route['to_si']}',
                                      style: const TextStyle(fontSize: 13),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ],
                      onChanged: (value) {
                        setState(() {
                          selectedRouteId = value;
                          _filterTimes();
                        });
                      },
                    ),
                  ),
                ),

                // Results count
                if (searchQuery.isNotEmpty || selectedRouteId != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1A365D).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.check_circle_rounded,
                                size: 14,
                                color: Color(0xFF1A365D),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '${times.length + returnTimes.length} ${isEnglish ? 'results found' : 'ප්‍රතිඵල හමු විය'}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF1A365D),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        if (searchQuery.isNotEmpty || selectedRouteId != null)
                          TextButton.icon(
                            onPressed: () {
                              setState(() {
                                searchController.clear();
                                selectedRouteId = null;
                                _filterTimes();
                              });
                            },
                            icon: const Icon(
                              Icons.clear_all_rounded,
                              size: 16,
                            ),
                            label: Text(
                                isEnglish ? 'Clear All' : 'සියල්ල හිස් කරන්න'),
                            style: TextButton.styleFrom(
                              foregroundColor: const Color(0xFFEF4444),
                              textStyle: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          // Times Table
          Expanded(
            child: Container(
              margin: const EdgeInsets.all(10),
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
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A365D).withOpacity(0.05),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(16),
                        topRight: Radius.circular(16),
                      ),
                    ),
                    child: TabBar(
                      controller: _tabController,
                      labelColor: const Color(0xFF1A365D),
                      unselectedLabelColor: const Color(0xFF64748B),
                      indicatorColor: const Color(0xFF1A365D),
                      indicatorWeight: 3,
                      labelStyle: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                      tabs: [
                        Tab(
                          icon: const Icon(Icons.departure_board, size: 20),
                          text: isEnglish
                              ? 'Departure Times'
                              : 'පිටත්වීමේ වේලාවන්',
                        ),
                        Tab(
                          icon: const Icon(Icons.keyboard_return, size: 20),
                          text: isEnglish ? 'Return Times' : 'ආපසු වේලාවන්',
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: isLoading
                        ? _buildLoadingState(isEnglish)
                        : TabBarView(
                            controller: _tabController,
                            children: [
                              _buildTimesTable(times, isEnglish, false),
                              _buildTimesTable(returnTimes, isEnglish, true),
                            ],
                          ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildLoadingState(bool isEnglish) {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(32),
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
              isEnglish ? 'Loading schedules...' : 'කාලසටහන් පූරණය වෙමින්...',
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

  Widget _buildTimesTable(
      List<dynamic> timesList, bool isEnglish, bool isReturn) {
    if (timesList.isEmpty) {
      return _buildEmptyState(isEnglish, isReturn);
    }

    return RefreshIndicator(
      onRefresh: () => _loadBusTimes(isRefresh: true),
      color: const Color(0xFF1A365D),
      child: Column(
        children: [
          // Table Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  const Color(0xFF1A365D).withOpacity(0.05),
                  const Color(0xFF2D5A87).withOpacity(0.05),
                ],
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
                  isEnglish ? 'Route Details' : 'මාර්ග විස්තර',
                  flex: 3,
                  icon: Icons.route,
                ),
                _buildTableHeaderCell(
                  isEnglish ? 'Departure' : 'පිටත්වීම',
                  flex: 2,
                  icon: Icons.departure_board,
                ),
                _buildTableHeaderCell(
                  isEnglish ? 'Actions' : 'ක්‍රියා',
                  flex: 1,
                  icon: Icons.settings,
                ),
              ],
            ),
          ),

          // Table Body with Pagination
          Expanded(
            child: NotificationListener<ScrollNotification>(
              onNotification: (ScrollNotification scrollInfo) {
                if (scrollInfo.metrics.pixels ==
                    scrollInfo.metrics.maxScrollExtent) {
                  _loadMoreData(isReturn);
                }
                return false;
              },
              child: ListView.separated(
                padding: const EdgeInsets.all(0),
                itemCount: timesList.length +
                    (isReturn
                        ? (hasMoreReturnTimes || isLoadingMoreReturnTimes
                            ? 1
                            : 0)
                        : (hasMoreTimes || isLoadingMoreTimes ? 1 : 0)),
                separatorBuilder: (_, index) {
                  if (index >= timesList.length) return const SizedBox.shrink();
                  return Container(
                    height: 1,
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                    color: const Color(0xFF1A365D).withOpacity(0.05),
                  );
                },
                itemBuilder: (context, index) {
                  if (index >= timesList.length) {
                    return _buildLoadMoreIndicator(isEnglish, isReturn);
                  }
                  final time = timesList[index];
                  return _buildTableRow(time, isEnglish, isReturn, index);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadMoreIndicator(bool isEnglish, bool isReturn) {
    final isLoadingMore =
        isReturn ? isLoadingMoreReturnTimes : isLoadingMoreTimes;
    final hasMore = isReturn ? hasMoreReturnTimes : hasMoreTimes;

    return Container(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: isLoadingMore
            ? Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(Color(0xFF1A365D)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    isEnglish ? 'Loading more...' : 'තව පූරණය වෙමින්...',
                    style: const TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              )
            : hasMore
                ? InkWell(
                    onTap: () => _loadMoreData(isReturn),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1A365D).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: const Color(0xFF1A365D).withOpacity(0.2),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.expand_more,
                            color: Color(0xFF1A365D),
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            isEnglish ? 'Load More' : 'තව පූරණය කරන්න',
                            style: const TextStyle(
                              color: Color(0xFF1A365D),
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : Container(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      isEnglish
                          ? 'No more schedules to load'
                          : 'තවත් කාලසටහන් නැත',
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 14,
                        fontStyle: FontStyle.italic,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
      ),
    );
  }

  Widget _buildTableHeaderCell(String title, {int flex = 1, IconData? icon}) {
    return Expanded(
      flex: flex,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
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

  Widget _buildTableRow(
      dynamic time, bool isEnglish, bool isReturn, int index) {
    return Container(
      decoration: BoxDecoration(
        color: index % 2 == 0
            ? Colors.transparent
            : const Color(0xFF1A365D).withOpacity(0.01),
      ),
      child: Material(
        color: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(
            children: [
              // Route Details
              Expanded(
                flex: 3,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isEnglish
                                ? isReturn
                                    ? '${time['route']['to_en']} → ${time['route']['from_en']}'
                                    : '${time['route']['from_en']} → ${time['route']['to_en']}'
                                : isReturn
                                    ? '${time['route']['to_si']} → ${time['route']['from_si']}'
                                    : '${time['route']['from_si']} → ${time['route']['to_si']}',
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
                            'Route: ${time['route']['route_num']}',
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

              // Departure Time
              Expanded(
                flex: 1,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: const Color(0xFF10B981).withOpacity(0.3),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          time['departure_at'] ?? 'N/A',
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
                    ],
                  ),
                ),
              ),

              const SizedBox(width: 10),
              Expanded(
                flex: 1,
                child: InkWell(
                  onTap: () => _showEditModal(time, isReturn),
                  borderRadius: BorderRadius.circular(8),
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
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(bool isEnglish, bool isReturn) {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF64748B).withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(
                isReturn ? Icons.keyboard_return : Icons.departure_board,
                size: 48,
                color: const Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              isEnglish
                  ? (isReturn ? 'No Return Times' : 'No Departure Times')
                  : (isReturn ? 'ආපසු වේලාවන් නැත' : 'පිටත්වීමේ වේලාවන් නැත'),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1A365D),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isEnglish
                  ? 'No time schedules have been added yet.'
                  : 'තවම කාලසටහන් එකතු කර නැත.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF64748B),
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditModal(dynamic time, bool isReturn) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => EditTimeModal(
        time: time,
        isReturn: isReturn,
        onUpdate: () {
          _loadBusTimes(isRefresh: true);
        },
      ),
    );
  }

  @override
  void dispose() {
    searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }
}
