import 'package:flutter/material.dart';
import '../models/driver_model.dart';
import '../services/api_service.dart';

class DriverSelectionDialog extends StatefulWidget {
  final String bookingId;

  const DriverSelectionDialog({super.key, required this.bookingId});

  @override
  State<DriverSelectionDialog> createState() => _DriverSelectionDialogState();
}

class _DriverSelectionDialogState extends State<DriverSelectionDialog> {
  final ApiService _apiService = ApiService();
  final TextEditingController _searchController = TextEditingController();
  List<Driver> _allDrivers = [];
  List<Driver> _filteredDrivers = [];
  bool _isLoading = true;
  bool _isAssigning = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchDrivers();
    _searchController.addListener(_filterDrivers);
  }

  @override
  void dispose() {
    _searchController.removeListener(_filterDrivers);
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchDrivers() async {
    try {
      final drivers = await _apiService.getDrivers();
      setState(() {
        _allDrivers = drivers;
        _filteredDrivers = drivers;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Failed to load drivers';
        _isLoading = false;
      });
    }
  }

  void _filterDrivers() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredDrivers = _allDrivers.where((driver) {
        return driver.name.toLowerCase().contains(query) ||
            driver.phone.toLowerCase().contains(query);
      }).toList();
    });
  }

  Future<void> _assignDriver(Driver driver) async {
    setState(() => _isAssigning = true);

    final success = await _apiService.assignDriver(widget.bookingId, driver.id);

    if (mounted) {
      setState(() => _isAssigning = false);
      if (success) {
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to assign driver. Please try again.'),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFF0F172A),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(maxWidth: 500),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Container(
                padding: const EdgeInsets.fromLTRB(24, 20, 16, 16),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B),
                  border: Border(
                    bottom: BorderSide(color: Colors.white.withOpacity(0.05)),
                  ),
                ),
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Assign Driver',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.5,
                            ),
                          ),
                          Text(
                            'Select an available driver for this trip',
                            style: TextStyle(
                              color: Colors.white54,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Colors.white54,
                        size: 28,
                      ),
                    ),
                  ],
                ),
              ),

              // Search Bar
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: TextField(
                  controller: _searchController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Search by name or phone...',
                    hintStyle: TextStyle(color: Colors.white.withOpacity(0.3)),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: Color(0xFF3B82F6),
                    ),
                    filled: true,
                    fillColor: const Color(0xFF1E293B),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(
                        color: Colors.white.withOpacity(0.05),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(
                        color: Color(0xFF3B82F6),
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ),

              // Driver List
              Flexible(
                child: _isLoading
                    ? const Padding(
                        padding: EdgeInsets.all(40.0),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: Color(0xFF3B82F6),
                          ),
                        ),
                      )
                    : _error != null
                    ? Padding(
                        padding: const EdgeInsets.all(40.0),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.error_outline_rounded,
                              color: Colors.redAccent,
                              size: 48,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _error!,
                              style: const TextStyle(color: Colors.white70),
                            ),
                            TextButton(
                              onPressed: _fetchDrivers,
                              child: const Text(
                                'Retry',
                                style: TextStyle(color: Color(0xFF3B82F6)),
                              ),
                            ),
                          ],
                        ),
                      )
                    : _filteredDrivers.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(40.0),
                        child: Text(
                          'No drivers found',
                          style: TextStyle(color: Colors.white38),
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        padding: const EdgeInsets.all(20),
                        itemCount: _filteredDrivers.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final driver = _filteredDrivers[index];
                          final bool isAvailable =
                              driver.status.toLowerCase() == 'available';

                          return InkWell(
                            onTap: _isAssigning
                                ? null
                                : () => _assignDriver(driver),
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1E293B),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.05),
                                ),
                              ),
                              child: Row(
                                children: [
                                  // Driver Avatar
                                  Container(
                                    width: 52,
                                    height: 52,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF0F172A),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: isAvailable
                                            ? Colors.green.withOpacity(0.3)
                                            : Colors.orange.withOpacity(0.3),
                                        width: 2,
                                      ),
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: driver.photoUrl != null
                                          ? Image.network(
                                              'https://kanitaxi.com${driver.photoUrl}',
                                              fit: BoxFit.cover,
                                              errorBuilder:
                                                  (
                                                    context,
                                                    error,
                                                    stackTrace,
                                                  ) => const Icon(
                                                    Icons.person_rounded,
                                                    color: Colors.white24,
                                                    size: 30,
                                                  ),
                                            )
                                          : const Icon(
                                              Icons.person_rounded,
                                              color: Colors.white24,
                                              size: 30,
                                            ),
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  // Driver Info
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          driver.name,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w900,
                                            fontSize: 15,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Row(
                                          children: [
                                            Icon(
                                              Icons.phone_rounded,
                                              color: Colors.white.withOpacity(
                                                0.3,
                                              ),
                                              size: 12,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              driver.phone,
                                              style: TextStyle(
                                                color: Colors.white.withOpacity(
                                                  0.5,
                                                ),
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  // Status + Action
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color:
                                              (isAvailable
                                                      ? Colors.green
                                                      : Colors.orange)
                                                  .withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          border: Border.all(
                                            color:
                                                (isAvailable
                                                        ? Colors.green
                                                        : Colors.orange)
                                                    .withOpacity(0.2),
                                          ),
                                        ),
                                        child: Text(
                                          driver.status.toUpperCase(),
                                          style: TextStyle(
                                            color: isAvailable
                                                ? Colors.green
                                                : Colors.orange,
                                            fontSize: 9,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      _isAssigning
                                          ? const SizedBox(
                                              width: 16,
                                              height: 16,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: Color(0xFF3B82F6),
                                              ),
                                            )
                                          : const Icon(
                                              Icons.chevron_right_rounded,
                                              color: Colors.white24,
                                            ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}
