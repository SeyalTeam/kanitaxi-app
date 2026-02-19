import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../models/booking_model.dart';
import '../models/tariff_model.dart';
import '../widgets/booking_card.dart';
import 'login_page.dart';
import 'tariff_edit_page.dart';
import 'tariff_create_page.dart';
import 'vehicle_edit_page.dart';
import 'vehicle_create_page.dart';
import 'booking_form_page.dart';
import '../models/driver_model.dart';
import '../services/notification_service.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final ApiService _apiService = ApiService();
  late Future<List<Booking>> _bookingsFuture;
  late Future<List<Tariff>> _tariffsFuture;
  String _selectedTripType = 'All';
  DateTime? _selectedDate = DateTime.now();
  String _selectedRecentStatus = 'All';

  late Future<List<Vehicle>> _vehiclesFuture;
  String _selectedVehicleCategory = 'All';
  final TextEditingController _vehicleSearchController =
      TextEditingController();

  late Future<List<Driver>> _driversFuture;
  String _selectedDriverStatus = 'All';
  final TextEditingController _driverSearchController = TextEditingController();

  int _currentTabIndex = 0;
  String? _pendingBookingId;
  String? _pendingBookingShortId;

  Timer? _pollingTimer;
  Set<String> _notifiedBookingIds = {};
  bool _isInitialLoad = true;

  void _startPolling() {
    _pollingTimer = Timer.periodic(const Duration(seconds: 5), (timer) async {
      final bookings = await _apiService.getBookings();
      if (bookings.isNotEmpty) {
        final currentIds = bookings.map((b) => b.id).toSet();

        if (_isInitialLoad) {
          _notifiedBookingIds = currentIds;
          _isInitialLoad = false;
          return;
        }

        for (var booking in bookings) {
          if (!_notifiedBookingIds.contains(booking.id)) {
            // New booking found!
            await NotificationService().showNotification(
              id: booking.id.hashCode,
              title: 'New Booking Received',
              body:
                  'Booking from ${booking.customerName} for ${booking.pickupLocationName}',
            );
            _notifiedBookingIds.add(booking.id);

            // Also refresh the UI if we are on the home tab
            if (_currentTabIndex == 0) {
              _refreshBookings();
            }
          }
        }

        // Cleanup old IDs that are no longer in the list (optional, but keeps memory clean)
        _notifiedBookingIds.retainAll(currentIds);
      }
    });
  }

  void _startDriverAssignment(String id, String shortId) {
    setState(() {
      _pendingBookingId = id;
      _pendingBookingShortId = shortId;
      _currentTabIndex = 3; // Switch to Drivers tab
    });
  }

  void _cancelAssignment() {
    setState(() {
      _pendingBookingId = null;
      _pendingBookingShortId = null;
    });
  }

  void _onBookingAction(Map result) {
    if (result['action'] == 'assign_driver') {
      _startDriverAssignment(result['id'], result['shortId']);
    }
  }

  Future<void> _assignDriverToBooking(Driver driver) async {
    if (_pendingBookingId == null) return;

    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E293B),
        title: const Text(
          'Confirm Assignment',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          'Do you want to assign ${driver.name} to booking #$_pendingBookingShortId?',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              'CANCEL',
              style: TextStyle(color: Colors.white54),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'ASSIGN',
              style: TextStyle(
                color: Color(0xFF3B82F6),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final success = await _apiService.assignDriver(
      _pendingBookingId!,
      driver.id,
    );

    if (mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Driver ${driver.name} assigned successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        setState(() {
          _pendingBookingId = null;
          _pendingBookingShortId = null;
          _currentTabIndex = 0; // Go back to Home
        });
        _refreshBookings();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to assign driver. Please try again.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _bookingsFuture = _apiService.getBookings();
    _tariffsFuture = _apiService.getTariffs();
    _vehiclesFuture = _apiService.getVehicles();
    _driversFuture = _apiService.getDrivers();
    _startPolling();
  }

  Future<void> _handleRefreshBookings() async {
    setState(() {
      _bookingsFuture = _apiService.getBookings();
    });
    await _bookingsFuture;
  }

  Future<void> _handleRefreshTariffs() async {
    setState(() {
      _tariffsFuture = _apiService.getTariffs();
    });
    await _tariffsFuture;
  }

  Future<void> _handleRefreshVehicles() async {
    setState(() {
      _vehiclesFuture = _apiService.getVehicles();
    });
    await _vehiclesFuture;
  }

  Future<void> _handleRefreshDrivers() async {
    setState(() {
      _driversFuture = _apiService.getDrivers();
    });
    await _driversFuture;
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _vehicleSearchController.dispose();
    _driverSearchController.dispose();
    super.dispose();
  }

  void _refreshBookings() {
    setState(() {
      _bookingsFuture = _apiService.getBookings();
      _selectedTripType = 'All';
      _selectedDate = DateTime.now();
    });
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2023),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFF3B82F6),
              onPrimary: Colors.white,
              surface: Color(0xFF1E293B),
              onSurface: Colors.white,
            ),
            dialogBackgroundColor: const Color(0xFF0E172A),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  // Helper to build current tab content
  Widget _buildTabContent() {
    switch (_currentTabIndex) {
      case 0:
        return _buildHomeTab();
      case 1:
        return _buildTariffTab();
      case 2:
        return _buildVehiclesTab();
      case 3:
        return _buildDriversTab();
      default:
        return _buildHomeTab();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0E172A),
      extendBody: true, // Crucial for floating nav bar logic
      appBar: _currentTabIndex == 0
          ? AppBar(
              title: const Text(
                'Booking Management',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              backgroundColor: const Color(0xFF0E172A),
              elevation: 0,
              actions: [
                IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: _refreshBookings,
                ),
                IconButton(
                  icon: const Icon(Icons.logout),
                  onPressed: () async {
                    final authProvider = Provider.of<AuthProvider>(
                      context,
                      listen: false,
                    );
                    await authProvider.logout();
                    if (mounted) {
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute(builder: (_) => const LoginPage()),
                      );
                    }
                  },
                ),
              ],
            )
          : null,
      body: Stack(
        children: [
          _buildTabContent(),
          // Floating Navigation Bar
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _buildFloatingNavBar(),
          ),
        ],
      ),
      floatingActionButton: null,
    );
  }

  Widget _buildHomeTab() {
    return FutureBuilder<List<Booking>>(
      future: _bookingsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFFBAE6FE)),
          );
        } else if (snapshot.hasError) {
          return Center(
            child: Text(
              'Error: ${snapshot.error}',
              style: const TextStyle(color: Colors.red),
            ),
          );
        } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(
            child: Text(
              'No bookings found',
              style: TextStyle(color: Color(0xFF94A3B8)),
            ),
          );
        }

        final allBookings = snapshot.data!.where((b) {
          bool matchesType = true;
          if (_selectedTripType != 'All') {
            final normalizedSelected = _selectedTripType
                .replaceAll(' ', '')
                .toLowerCase();
            final filterValue = normalizedSelected == 'tour'
                ? 'multilocation'
                : normalizedSelected;
            matchesType = b.tripType.toLowerCase() == filterValue;
          }

          bool matchesDate = true;
          if (_selectedDate != null) {
            matchesDate =
                b.pickupDateTime.year == _selectedDate!.year &&
                b.pickupDateTime.month == _selectedDate!.month &&
                b.pickupDateTime.day == _selectedDate!.day;
          }

          return matchesType && matchesDate;
        }).toList();

        final activeBookings = allBookings.where((b) {
          return b.status.toLowerCase() == 'confirmed';
        }).toList();

        final recentBookings = allBookings.where((b) {
          if (_selectedRecentStatus == 'All') return true;
          return b.status.toLowerCase() == _selectedRecentStatus.toLowerCase();
        }).toList();

        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        final bool isPastDate =
            _selectedDate != null &&
            (DateTime(
              _selectedDate!.year,
              _selectedDate!.month,
              _selectedDate!.day,
            ).isBefore(today));

        return RefreshIndicator(
          onRefresh: _handleRefreshBookings,
          color: const Color(0xFF3B82F6),
          backgroundColor: const Color(0xFF1E293B),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(top: 0, bottom: 100),
            children: [
              const SizedBox(height: 16),
              // Filter Group 1: Trip Type
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildFilterChip(
                        'One Way',
                        Icons.arrow_right_alt_rounded,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildFilterChip(
                        'Round Trip',
                        Icons.sync_alt_rounded,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildFilterChip('Tour', Icons.map_outlined),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildFilterChip(
                        'Packages',
                        Icons.inventory_2_outlined,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Date Filter Header
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    Text(
                      DateFormat(
                        'MMMM yyyy',
                      ).format(_selectedDate ?? DateTime.now()).toUpperCase(),
                      style: const TextStyle(
                        color: Color(0xFF94A3B8),
                        fontSize: 12,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),

              // Date Strip
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: List.generate(21, (index) {
                    final date = DateTime.now().add(Duration(days: index));
                    final isSelected =
                        _selectedDate != null &&
                        date.year == _selectedDate!.year &&
                        date.month == _selectedDate!.month &&
                        date.day == _selectedDate!.day;

                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedDate = date;
                        });
                      },
                      onLongPress: () => _selectDate(context),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.only(right: 10),
                        width: 55,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          gradient: isSelected
                              ? const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Color(0xFF3B82F6),
                                    Color(0xFF2563EB),
                                  ],
                                )
                              : null,
                          color: isSelected
                              ? null
                              : Colors.white.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: const Color(
                                      0xFF3B82F6,
                                    ).withOpacity(0.3),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ]
                              : null,
                          border: Border.all(
                            color: isSelected
                                ? Colors.transparent
                                : Colors.white.withOpacity(0.05),
                          ),
                        ),
                        child: Column(
                          children: [
                            Text(
                              DateFormat('EEE').format(date).toUpperCase(),
                              style: TextStyle(
                                color: isSelected
                                    ? Colors.white.withOpacity(0.8)
                                    : Colors.white54,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              date.day.toString(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (isSelected) ...[
                              const SizedBox(height: 4),
                              Container(
                                width: 4,
                                height: 4,
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(height: 32),

              if (isPastDate) ...[
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16.0),
                  child: Text(
                    'History Booking',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                if (allBookings.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40.0),
                    child: Center(
                      child: Text(
                        'No bookings for this date',
                        style: TextStyle(color: Color(0xFF94A3B8)),
                      ),
                    ),
                  )
                else
                  ...allBookings.map(
                    (b) => Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: BookingCard(
                        booking: b,
                        onRefresh: _refreshBookings,
                        onAction: _onBookingAction,
                      ),
                    ),
                  ),
              ] else ...[
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16.0),
                  child: Text(
                    'Ongoing Bookings',
                    style: TextStyle(
                      color: Color(0xFF10B981), // Emerald Green
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                if (allBookings.isEmpty) ...[
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40.0),
                    child: Center(
                      child: Text(
                        'No bookings for this date',
                        style: TextStyle(color: Color(0xFF94A3B8)),
                      ),
                    ),
                  ),
                ] else ...[
                  if (activeBookings.isNotEmpty)
                    SizedBox(
                      height: 200,
                      child: PageView.builder(
                        itemCount: activeBookings.length,
                        controller: PageController(viewportFraction: 0.95),
                        itemBuilder: (context, index) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4.0,
                            ),
                            child: BookingCard(
                              booking: activeBookings[index],
                              onRefresh: _refreshBookings,
                              onAction: _onBookingAction,
                            ),
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 24),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Recent Bookings',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: ['All', 'Pending', 'Confirmed', 'Completed']
                              .map((status) {
                                final bool isSelected =
                                    _selectedRecentStatus == status;
                                return GestureDetector(
                                  onTap: () => setState(
                                    () => _selectedRecentStatus = status,
                                  ),
                                  child: Container(
                                    margin: const EdgeInsets.only(right: 8),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? const Color(0xFF3B82F6)
                                          : Colors.white.withOpacity(0.05),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: isSelected
                                            ? Colors.transparent
                                            : Colors.white.withOpacity(0.1),
                                      ),
                                    ),
                                    child: Text(
                                      status,
                                      style: TextStyle(
                                        color: isSelected
                                            ? Colors.white
                                            : Colors.white54,
                                        fontSize: 12,
                                        fontWeight: isSelected
                                            ? FontWeight.bold
                                            : FontWeight.normal,
                                      ),
                                    ),
                                  ),
                                );
                              })
                              .toList(),
                        ),
                        const SizedBox(height: 16),
                        if (recentBookings.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 24.0),
                            child: Center(
                              child: Text(
                                'No other bookings',
                                style: TextStyle(color: Color(0xFF94A3B8)),
                              ),
                            ),
                          )
                        else
                          ...recentBookings.map(
                            (b) => Padding(
                              padding: const EdgeInsets.only(bottom: 16.0),
                              child: BookingCard(
                                booking: b,
                                onRefresh: _refreshBookings,
                                onAction: _onBookingAction,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildFloatingNavBar() {
    return SizedBox(
      height: 75,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          // The Curved Background
          CustomPaint(
            size: const Size(double.infinity, 58),
            painter: _NavBarPainter(),
            child: Container(
              height: 58,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildNavBarItem(0, Icons.home_outlined, Icons.home),
                  _buildNavBarItem(
                    1,
                    Icons.receipt_long_outlined,
                    Icons.receipt_long,
                  ),
                  const SizedBox(width: 50), // Space for FAB
                  _buildNavBarItem(
                    2,
                    Icons.local_taxi_outlined,
                    Icons.local_taxi,
                  ),
                  _buildNavBarItem(
                    3,
                    Icons.supervised_user_circle_outlined,
                    Icons.supervised_user_circle,
                  ),
                ],
              ),
            ),
          ),
          // Central FAB
          Positioned(
            top: 0,
            child: GestureDetector(
              onTap: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const BookingFormPage()),
                );
                if (result == true) {
                  _handleRefreshTariffs();
                }
              },
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFFF59E0B),
                      Color(0xFFFBBF24),
                    ], // Premium Gold/Amber
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFF59E0B).withOpacity(0.4),
                      blurRadius: 15,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Icon(Icons.add, color: Colors.white, size: 20),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavBarItem(int index, IconData icon, IconData activeIcon) {
    bool isSelected = _currentTabIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _currentTabIndex = index),
      child: Container(
        padding: const EdgeInsets.all(12),
        child: Icon(
          isSelected ? activeIcon : icon,
          color: isSelected ? const Color(0xFF3B82F6) : Colors.white54,
          size: 28,
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, IconData icon) {
    final bool isSelected = _selectedTripType == label;
    return GestureDetector(
      onTap: () {
        setState(() {
          // Toggle logic: if clicking already selected, reset to 'All'
          _selectedTripType = isSelected ? 'All' : label;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          gradient: isSelected
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF3B82F6), Color(0xFF2563EB)],
                )
              : null,
          color: isSelected ? null : Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? Colors.transparent
                : Colors.white.withOpacity(0.05),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? Colors.white : Colors.white54,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.white70,
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTariffTab() {
    return FutureBuilder<List<Tariff>>(
      future: _tariffsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFFBAE6FE)),
          );
        } else if (snapshot.hasError) {
          return Center(
            child: Text(
              'Error: ${snapshot.error}',
              style: const TextStyle(color: Colors.red),
            ),
          );
        } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(
            child: Text(
              'No tariffs available',
              style: TextStyle(color: Color(0xFF94A3B8)),
            ),
          );
        }

        final tariffs = snapshot.data!;

        return RefreshIndicator(
          onRefresh: _handleRefreshTariffs,
          color: const Color(0xFF3B82F6),
          backgroundColor: const Color(0xFF1E293B),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 40, 16, 120),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Tariffs',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -1,
                    ),
                  ),
                  IconButton(
                    onPressed: () async {
                      final existingVehicleIds = tariffs
                          .map((t) => t.vehicle.id)
                          .toList();
                      final result = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => TariffCreatePage(
                            existingVehicleIds: existingVehicleIds,
                          ),
                        ),
                      );
                      if (result == true) {
                        _handleRefreshTariffs();
                      }
                    },
                    icon: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF3B82F6).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFF3B82F6).withOpacity(0.2),
                        ),
                      ),
                      child: const Icon(
                        Icons.add,
                        color: Color(0xFF3B82F6),
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ...tariffs
                  .map(
                    (t) => GestureDetector(
                      onTap: () async {
                        final result = await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => TariffEditPage(tariff: t),
                          ),
                        );
                        if (result == true) {
                          setState(() {}); // Refresh FutureBuilder
                        }
                      },
                      child: _buildTariffCard(t),
                    ),
                  )
                  .toList(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTariffCard(Tariff tariff) {
    // Collect all meaningful extras
    final List<String> allExtras = [
      if (tariff.oneway.extras != null && tariff.oneway.extras!.length > 2)
        tariff.oneway.extras!,
      if (tariff.roundtrip.extras != null &&
          tariff.roundtrip.extras!.length > 2 &&
          tariff.roundtrip.extras != tariff.oneway.extras)
        tariff.roundtrip.extras!,
      if (tariff.packages.extras != null &&
          tariff.packages.extras!.length > 2 &&
          tariff.packages.extras != tariff.oneway.extras)
        tariff.packages.extras!,
    ];

    // Local helper to format numbers (removes .0)
    String f(num val) => val.toString().replaceAll(RegExp(r'\.0$'), '');

    // Premium color palette for different vehicles
    final colors = [
      const Color(0xFF60A5FA), // Blue
      const Color(0xFF34D399), // Emerald
      const Color(0xFFFBBF24), // Amber
      const Color(0xFFA78BFA), // Violet
      const Color(0xFFF87171), // Red
    ];
    final color = colors[tariff.id.hashCode % colors.length];

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withOpacity(0.12),
            const Color(0xFF1E293B).withOpacity(0.6),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color.withOpacity(0.15)),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Subtle accent glow
          Positioned(
            right: -20,
            top: -20,
            child: Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withOpacity(0.05),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            color.withOpacity(0.2),
                            color.withOpacity(0.05),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: color.withOpacity(0.2)),
                      ),
                      child: tariff.vehicle.iconUrl != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Padding(
                                padding: const EdgeInsets.all(8),
                                child: Image.network(
                                  'https://kanitaxi.com${tariff.vehicle.iconUrl}',
                                  fit: BoxFit.contain,
                                  errorBuilder: (context, error, stackTrace) =>
                                      Icon(
                                        Icons.directions_car_rounded,
                                        color: color,
                                        size: 28,
                                      ),
                                ),
                              ),
                            )
                          : Icon(
                              Icons.directions_car_rounded,
                              color: color,
                              size: 28,
                            ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tariff.vehicle.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: color.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'PREMIUM SERVICE',
                              style: TextStyle(
                                color: color,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: Colors.white24,
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Rates Grid
                Row(
                  children: [
                    Expanded(
                      child: _buildRateItem(
                        'One Way',
                        '₹${f(tariff.oneway.perKmRate)}',
                        'Min ${f(tariff.oneway.minDistance)}km',
                        Icons.trending_flat_rounded,
                        color,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildRateItem(
                        'Round Trip',
                        '₹${f(tariff.roundtrip.perKmRate)}',
                        'Min ${f(tariff.roundtrip.minDistance)}km',
                        Icons.sync_rounded,
                        color,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildRateItem(
                        'Package',
                        '₹${f(tariff.packages.perHourRate)}',
                        '/hr · ${f(tariff.packages.km)}km / ${f(tariff.packages.hours)}h',
                        Icons.local_offer_rounded,
                        color,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildRateItem(
                        'Driver Bata',
                        '₹${f(tariff.oneway.bata)}',
                        'Per Day (Included)',
                        Icons.person_rounded,
                        color,
                      ),
                    ),
                  ],
                ),

                // Row for Extra Rates and Night Bata (Optional)
                if (tariff.packages.extraKmRate > 0 ||
                    tariff.packages.extraHourRate > 0 ||
                    tariff.packages.nightBata > 0) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      if (tariff.packages.extraKmRate > 0 ||
                          tariff.packages.extraHourRate > 0)
                        Expanded(
                          child: _buildRateItem(
                            'Extra Rates',
                            tariff.packages.extraKmRate > 0 &&
                                    tariff.packages.extraHourRate > 0
                                ? '₹${f(tariff.packages.extraKmRate)} / ₹${f(tariff.packages.extraHourRate)}'
                                : tariff.packages.extraKmRate > 0
                                ? '₹${f(tariff.packages.extraKmRate)}'
                                : '₹${f(tariff.packages.extraHourRate)}',
                            'Per Extra KM / Hour',
                            Icons.add_circle_outline_rounded,
                            color,
                          ),
                        ),
                      if (tariff.packages.nightBata > 0) ...[
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildRateItem(
                            'Night Bata',
                            '₹${f(tariff.packages.nightBata)}',
                            '10 PM - 6 AM',
                            Icons.nights_stay_rounded,
                            color,
                          ),
                        ),
                      ] else if (tariff.packages.extraKmRate > 0 ||
                          tariff.packages.extraHourRate > 0)
                        const Spacer(),
                    ],
                  ),
                ],

                if (allExtras.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.02),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: allExtras
                          .map(
                            (extra) => Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.auto_awesome_rounded,
                                    size: 10,
                                    color: color.withOpacity(0.5),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      extra,
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.4),
                                        fontSize: 10,
                                        height: 1.4,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRateItem(
    String label,
    String value,
    String subValue,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: color.withOpacity(0.8)),
              const SizedBox(width: 6),
              Text(
                label.toUpperCase(),
                style: TextStyle(
                  color: Colors.white.withOpacity(0.5),
                  fontSize: 10.5,
                  letterSpacing: 0.8,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  subValue,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.3),
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildVehiclesTab() {
    return FutureBuilder<List<Vehicle>>(
      future: _vehiclesFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFFBAE6FE)),
          );
        } else if (snapshot.hasError) {
          return Center(
            child: Text(
              'Error: ${snapshot.error}',
              style: const TextStyle(color: Colors.red),
            ),
          );
        } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(
            child: Text(
              'No vehicles found',
              style: TextStyle(color: Color(0xFF94A3B8)),
            ),
          );
        }

        final allVehicles = snapshot.data!;
        final filteredVehicles = allVehicles.where((v) {
          final bool matchesCategory =
              _selectedVehicleCategory == 'All' ||
              v.category?.toLowerCase() ==
                  _selectedVehicleCategory.toLowerCase();

          final String query = _vehicleSearchController.text.toLowerCase();
          final bool matchesSearch =
              query.isEmpty ||
              v.name.toLowerCase().contains(query) ||
              (v.number?.toLowerCase().contains(query) ?? false) ||
              (v.ownerName?.toLowerCase().contains(query) ?? false);

          return matchesCategory && matchesSearch;
        }).toList();

        return RefreshIndicator(
          onRefresh: _handleRefreshVehicles,
          color: const Color(0xFF3B82F6),
          backgroundColor: const Color(0xFF1E293B),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 40, 16, 120),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Vehicles',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -1,
                    ),
                  ),
                  IconButton(
                    onPressed: () async {
                      final result = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const VehicleCreatePage(),
                        ),
                      );
                      if (result == true) {
                        _handleRefreshVehicles();
                      }
                    },
                    icon: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF3B82F6).withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.add,
                        color: Color(0xFF3B82F6),
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              // Search Bar
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withOpacity(0.05)),
                ),
                child: TextField(
                  controller: _vehicleSearchController,
                  style: const TextStyle(color: Colors.white),
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search by model, number or owner...',
                    hintStyle: TextStyle(
                      color: Colors.white.withOpacity(0.3),
                      fontSize: 14,
                    ),
                    prefixIcon: Icon(
                      Icons.search,
                      color: Colors.white.withOpacity(0.3),
                      size: 20,
                    ),
                    suffixIcon: _vehicleSearchController.text.isNotEmpty
                        ? GestureDetector(
                            onTap: () {
                              _vehicleSearchController.clear();
                              setState(() {});
                            },
                            child: Icon(
                              Icons.close,
                              color: Colors.white.withOpacity(0.3),
                              size: 18,
                            ),
                          )
                        : null,
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Category Filter Bar
              Row(
                children:
                    [
                      {'label': 'All', 'icon': Icons.grid_view_rounded},
                      {'label': 'Tariff', 'icon': Icons.currency_rupee_rounded},
                      {'label': 'Attachment', 'icon': Icons.link_rounded},
                    ].map((item) {
                      final String label = item['label'] as String;
                      final IconData icon = item['icon'] as IconData;
                      final bool isSelected = _selectedVehicleCategory == label;

                      return Expanded(
                        child: GestureDetector(
                          onTap: () =>
                              setState(() => _selectedVehicleCategory = label),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              gradient: isSelected
                                  ? const LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        Color(0xFF3B82F6),
                                        Color(0xFF2563EB),
                                      ],
                                    )
                                  : null,
                              color: isSelected
                                  ? null
                                  : Colors.white.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected
                                    ? Colors.transparent
                                    : Colors.white.withOpacity(0.05),
                              ),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  icon,
                                  size: 16,
                                  color: isSelected
                                      ? Colors.white
                                      : Colors.white54,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: isSelected
                                        ? Colors.white
                                        : Colors.white70,
                                    fontSize: 11,
                                    fontWeight: isSelected
                                        ? FontWeight.bold
                                        : FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }).toList(),
              ),
              const SizedBox(height: 24),
              if (filteredVehicles.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 40),
                    child: Text(
                      'No $_selectedVehicleCategory vehicles found',
                      style: const TextStyle(color: Color(0xFF94A3B8)),
                    ),
                  ),
                )
              else
                ...filteredVehicles.map((v) => _buildVehicleCard(v)).toList(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildVehicleCard(Vehicle vehicle) {
    final colors = [
      const Color(0xFF60A5FA), // Blue
      const Color(0xFF34D399), // Emerald
      const Color(0xFFFBBF24), // Amber
      const Color(0xFFA78BFA), // Violet
      const Color(0xFFF87171), // Red
    ];
    final color = colors[vehicle.id.hashCode % colors.length];

    return GestureDetector(
      onTap: () async {
        final result = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => VehicleEditPage(vehicle: vehicle),
          ),
        );
        if (result == true) {
          _handleRefreshVehicles();
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF1E293B).withOpacity(0.5),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withOpacity(0.05)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: vehicle.iconUrl != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.network(
                          'https://kanitaxi.com${vehicle.iconUrl}',
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Icon(
                            Icons.directions_car_rounded,
                            color: color,
                            size: 28,
                          ),
                        ),
                      )
                    : Icon(
                        Icons.directions_car_rounded,
                        color: color,
                        size: 28,
                      ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            vehicle.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: color.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: color.withOpacity(0.2)),
                          ),
                          child: Text(
                            (vehicle.category ?? 'Economy').toUpperCase(),
                            style: TextStyle(
                              color: color,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          Icons.pin_outlined,
                          size: 13,
                          color: Colors.white.withOpacity(0.4),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          vehicle.number ?? 'N/A',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.7),
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Icon(
                          Icons.person_outline,
                          size: 13,
                          color: Colors.white.withOpacity(0.4),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            vehicle.ownerName ?? 'N/A',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.7),
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          Icons.airline_seat_recline_normal_rounded,
                          size: 13,
                          color: Colors.white.withOpacity(0.4),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${vehicle.seatCount ?? 0} Seats',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.7),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Icon(
                          Icons.event_note_rounded,
                          size: 13,
                          color: Colors.white.withOpacity(0.4),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            vehicle.lastFc != null
                                ? 'FC: ${DateFormat('dd/MM/yyyy').format(vehicle.lastFc!)}'
                                : 'FC: N/A',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.7),
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDriversTab() {
    return FutureBuilder<List<dynamic>>(
      future: Future.wait([_driversFuture, _bookingsFuture]),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFFBAE6FE)),
          );
        } else if (snapshot.hasError) {
          return Center(
            child: Text(
              'Error: ${snapshot.error}',
              style: const TextStyle(color: Colors.red),
            ),
          );
        } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(
            child: Text(
              'No drivers found',
              style: TextStyle(color: Color(0xFF94A3B8)),
            ),
          );
        }

        final allDrivers = snapshot.data![0] as List<Driver>;
        final allBookings = snapshot.data![1] as List<Booking>;

        final filteredDrivers = allDrivers.where((d) {
          final bool matchesStatus =
              _selectedDriverStatus == 'All' ||
              (_selectedDriverStatus == 'Not Available'
                  ? d.status.toLowerCase() == 'busy'
                  : d.status.toLowerCase() ==
                        _selectedDriverStatus.toLowerCase());

          final String query = _driverSearchController.text.toLowerCase();
          final bool matchesSearch =
              query.isEmpty ||
              d.name.toLowerCase().contains(query) ||
              d.phone.toLowerCase().contains(query);

          return matchesStatus && matchesSearch;
        }).toList();

        return RefreshIndicator(
          onRefresh: _handleRefreshDrivers,
          color: const Color(0xFF3B82F6),
          backgroundColor: const Color(0xFF1E293B),
          child: Column(
            children: [
              if (_pendingBookingId != null)
                Container(
                  width: double.infinity,
                  color: const Color(0xFF3B82F6).withOpacity(0.1),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.info_outline_rounded,
                        color: Color(0xFF3B82F6),
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Assigning Driver to #$_pendingBookingShortId',
                          style: const TextStyle(
                            color: Color(0xFF3B82F6),
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _cancelAssignment,
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(50, 30),
                        ),
                        child: const Text(
                          'CANCEL',
                          style: TextStyle(fontSize: 11, color: Colors.red),
                        ),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 120),
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Drivers',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -1,
                          ),
                        ),
                        IconButton(
                          onPressed: _handleRefreshDrivers,
                          icon: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF3B82F6).withOpacity(0.1),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.refresh,
                              color: Color(0xFF3B82F6),
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    // Search Bar
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.05),
                        ),
                      ),
                      child: TextField(
                        controller: _driverSearchController,
                        style: const TextStyle(color: Colors.white),
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: 'Search by name or phone...',
                          hintStyle: TextStyle(
                            color: Colors.white.withOpacity(0.3),
                            fontSize: 14,
                          ),
                          prefixIcon: Icon(
                            Icons.search,
                            color: Colors.white.withOpacity(0.3),
                            size: 20,
                          ),
                          suffixIcon: _driverSearchController.text.isNotEmpty
                              ? GestureDetector(
                                  onTap: () {
                                    _driverSearchController.clear();
                                    setState(() {});
                                  },
                                  child: Icon(
                                    Icons.close,
                                    color: Colors.white.withOpacity(0.3),
                                    size: 18,
                                  ),
                                )
                              : null,
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 14,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Status Filter Bar
                    Row(
                      children:
                          [
                            {'label': 'All', 'icon': Icons.grid_view_rounded},
                            {
                              'label': 'Available',
                              'icon': Icons.check_circle_outline,
                            },
                            {
                              'label': 'Driving',
                              'icon': Icons.directions_car_outlined,
                            },
                            {
                              'label': 'Not Available',
                              'icon': Icons.block_rounded,
                            },
                          ].map((item) {
                            final String label = item['label'] as String;
                            final IconData icon = item['icon'] as IconData;
                            final bool isSelected =
                                _selectedDriverStatus == label;

                            return Expanded(
                              child: GestureDetector(
                                onTap: () => setState(
                                  () => _selectedDriverStatus = label,
                                ),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: isSelected
                                        ? const LinearGradient(
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                            colors: [
                                              Color(0xFF3B82F6),
                                              Color(0xFF2563EB),
                                            ],
                                          )
                                        : null,
                                    color: isSelected
                                        ? null
                                        : Colors.white.withOpacity(0.05),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: isSelected
                                          ? Colors.transparent
                                          : Colors.white.withOpacity(0.05),
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        icon,
                                        color: isSelected
                                            ? Colors.white
                                            : Colors.white38,
                                        size: 18,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        label,
                                        style: TextStyle(
                                          color: isSelected
                                              ? Colors.white
                                              : Colors.white38,
                                          fontSize: 10,
                                          fontWeight: isSelected
                                              ? FontWeight.bold
                                              : FontWeight.normal,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                    ),
                    const SizedBox(height: 16),
                    if (filteredDrivers.isEmpty)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.only(top: 40),
                          child: Text(
                            'No drivers found',
                            style: TextStyle(color: Color(0xFF94A3B8)),
                          ),
                        ),
                      )
                    else
                      ...filteredDrivers
                          .map((d) => _buildDriverCard(d, allBookings))
                          .toList(),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDriverCard(Driver driver, List<Booking> allBookings) {
    final colors = [
      const Color(0xFF60A5FA), // Blue
      const Color(0xFF34D399), // Emerald
      const Color(0xFFFBBF24), // Amber
      const Color(0xFFA78BFA), // Violet
      const Color(0xFFF87171), // Red
    ];
    final color = colors[driver.id.hashCode % colors.length];
    final String status = driver.status.toLowerCase();

    Booking? activeBooking;
    try {
      activeBooking = allBookings.firstWhere(
        (b) =>
            b.driver?.id == driver.id && b.status.toLowerCase() == 'confirmed',
      );
    } catch (_) {}

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B).withOpacity(0.5),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: driver.photoUrl != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.network(
                            'https://kanitaxi.com${driver.photoUrl}',
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => Icon(
                              Icons.person_rounded,
                              color: color,
                              size: 28,
                            ),
                          ),
                        )
                      : Icon(Icons.person_rounded, color: color, size: 28),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Icon(
                                  Icons.person_outline,
                                  size: 16,
                                  color: Colors.white.withOpacity(0.5),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    driver.name,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (_pendingBookingId != null)
                            ElevatedButton(
                              onPressed: () => _assignDriverToBooking(driver),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF3B82F6),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 4,
                                ),
                                minimumSize: const Size(60, 30),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                elevation: 0,
                              ),
                              child: const Text(
                                'ASSIGN',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            )
                          else
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    (status == 'available'
                                            ? Colors.green
                                            : (status == 'driving' ||
                                                      status == 'busy'
                                                  ? Colors.blue
                                                  : Colors.red))
                                        .withOpacity(0.15),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color:
                                      (status == 'available'
                                              ? Colors.green
                                              : (status == 'driving' ||
                                                        status == 'busy'
                                                    ? Colors.blue
                                                    : Colors.red))
                                          .withOpacity(0.2),
                                ),
                              ),
                              child: Text(
                                status.toUpperCase(),
                                style: TextStyle(
                                  color: status == 'available'
                                      ? Colors.green
                                      : (status == 'driving' || status == 'busy'
                                            ? Colors.blue
                                            : Colors.red),
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(
                            Icons.phone_outlined,
                            size: 13,
                            color: Colors.white.withOpacity(0.4),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            driver.phone,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.7),
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (activeBooking != null &&
              (status == 'driving' || status == 'busy')) ...[
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Divider(color: Colors.white10, height: 1),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  const Icon(
                    Icons.route_outlined,
                    size: 14,
                    color: Color(0xFF3B82F6),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: RichText(
                      text: TextSpan(
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.6),
                          fontSize: 12,
                        ),
                        children: [
                          TextSpan(
                            text: activeBooking.pickupLocationName
                                .split(',')
                                .first
                                .trim(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const TextSpan(text: '  →  '),
                          TextSpan(
                            text: activeBooking.effectiveDropoffName
                                .split(',')
                                .first
                                .trim(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// Custom painter for the notched navigation bar
class _NavBarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    Paint paint = Paint()
      ..color = const Color(0xFF1E293B)
      ..style = PaintingStyle.fill;

    // double radius = 0; // Removed radius for full width look at bottom
    double topRadius = 20; // Radius for top corners
    double fabRadius = 45; // Increased curve size further
    double center = size.width / 2;

    Path path = Path();
    path.moveTo(0, topRadius); // Start at top left curve start

    // Top left rounded corner
    path.quadraticBezierTo(0, 0, topRadius, 0);

    // Top left side line to notch
    path.lineTo(center - fabRadius, 0);

    // The Notch
    path.cubicTo(
      center - (fabRadius / 1.5),
      0,
      center - (fabRadius / 2),
      fabRadius * 0.8,
      center,
      fabRadius * 0.8,
    );
    path.cubicTo(
      center + (fabRadius / 2),
      fabRadius * 0.8,
      center + (fabRadius / 1.5),
      0,
      center + fabRadius,
      0,
    );

    // Top right side line
    path.lineTo(size.width - topRadius, 0);

    // Top right rounded corner
    path.quadraticBezierTo(size.width, 0, size.width, topRadius);

    // Right side line down
    path.lineTo(size.width, size.height);

    // Bottom side line
    path.lineTo(0, size.height);

    // Left side line up
    path.lineTo(0, topRadius);

    path.close();

    canvas.drawShadow(path, Colors.black, 20, false);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
