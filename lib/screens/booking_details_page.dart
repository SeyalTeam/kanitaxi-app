import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/booking_model.dart';
import '../services/api_service.dart';
// import '../widgets/driver_selection_dialog.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:io';

class BookingDetailsPage extends StatefulWidget {
  final Booking booking;

  const BookingDetailsPage({super.key, required this.booking});

  @override
  State<BookingDetailsPage> createState() => _BookingDetailsPageState();
}

class _BookingDetailsPageState extends State<BookingDetailsPage> {
  final ApiService _apiService = ApiService();
  late Booking _booking;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _booking = widget.booking;
  }

  Future<void> _fetchBooking() async {
    setState(() => _isLoading = true);
    final updatedBooking = await _apiService.getBooking(_booking.id);
    if (mounted) {
      if (updatedBooking != null) {
        setState(() {
          _booking = updatedBooking;
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _confirmBooking() async {
    setState(() => _isLoading = true);

    final success = await _apiService.updateBookingStatus(
      _booking.id,
      'confirmed',
    );

    if (mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Booking confirmed successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        if (_booking.driver != null) {
          await _apiService.updateDriverStatus(_booking.driver!.id, 'driving');
        }
        await _fetchBooking(); // Refresh local state instead of popping
      } else {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to confirm booking. Please try again.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _completeBooking() async {
    setState(() => _isLoading = true);

    final success = await _apiService.updateBookingStatus(
      _booking.id,
      'completed',
    );

    if (mounted) {
      if (success) {
        if (_booking.driver != null) {
          await _apiService.updateDriverStatus(
            _booking.driver!.id,
            'available',
          );
        }
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Booking marked as completed!'),
            backgroundColor: Colors.blue,
          ),
        );
        await _fetchBooking();
      } else {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to complete booking. Please try again.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _shareAsPdf() async {
    final pdf = pw.Document();
    final booking = _booking;

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Header(
                level: 0,
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'KANI TAXI',
                      style: pw.TextStyle(
                        fontSize: 24,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      'ID: ${booking.id.toUpperCase()}',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 20),
              pw.Text(
                'TRIP DETAILS',
                style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.Divider(),
              pw.SizedBox(height: 10),
              _buildPdfRow('Trip ID:', booking.bookingCode ?? booking.shortId),
              _buildPdfRow('Status:', booking.status.toUpperCase()),
              _buildPdfRow(
                'Trip Type:',
                booking.tripType
                    .replaceAll('multilocation', 'Tour')
                    .toUpperCase(),
              ),
              _buildPdfRow(
                'Date:',
                DateFormat('dd MMM yyyy').format(booking.pickupDateTime),
              ),
              _buildPdfRow(
                'Time:',
                DateFormat('hh:mm a').format(booking.pickupDateTime),
              ),
              _buildPdfRow(
                'Vehicle:',
                booking.vehicleName?.toUpperCase() ?? 'N/A',
              ),
              pw.SizedBox(height: 20),
              pw.Text(
                'PASSENGER DETAILS',
                style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.Divider(),
              pw.SizedBox(height: 10),
              _buildPdfRow('Name:', booking.customerName),
              _buildPdfRow('Phone:', booking.customerPhone),
              pw.SizedBox(height: 20),
              pw.Text(
                'JOURNEY DETAILS',
                style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.Divider(),
              pw.SizedBox(height: 10),
              _buildPdfRow('From:', booking.pickupLocationName),
              _buildPdfRow('To:', booking.effectiveDropoffName),
              _buildPdfRow(
                'Distance:',
                '${booking.distanceKm?.toStringAsFixed(1) ?? "0"} KM',
              ),
              _buildPdfRow(
                'Estimated Fare:',
                'INR ${booking.estimatedFare?.toInt() ?? 0}',
              ),
              pw.SizedBox(height: 20),
              pw.Text(
                'PAYMENT DETAILS',
                style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.Divider(),
              pw.SizedBox(height: 10),
              _buildPdfRow(
                'Payment Status:',
                booking.paymentStatus.toUpperCase(),
              ),
              if (booking.paymentAmount != null &&
                  booking.paymentAmount! > 0) ...[
                _buildPdfRow(
                  'Amount Paid:',
                  'INR ${booking.paymentAmount!.toInt()}',
                ),
                _buildPdfRow(
                  'Payment Type:',
                  booking.paymentType?.toUpperCase() ?? 'N/A',
                ),
              ],
              pw.SizedBox(height: 20),
              if (booking.driver != null) ...[
                pw.Text(
                  'DRIVER DETAILS',
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.Divider(),
                pw.SizedBox(height: 10),
                _buildPdfRow('Name:', booking.driver!.name),
                _buildPdfRow('Phone:', booking.driver!.phone),
                pw.SizedBox(height: 20),
              ],
              pw.Spacer(),
              pw.Divider(),
              pw.Text(
                'Thank you for choosing KaniTaxi',
                style: pw.TextStyle(
                  fontSize: 12,
                  fontStyle: pw.FontStyle.italic,
                ),
              ),
            ],
          );
        },
      ),
    );

    final output = await getTemporaryDirectory();
    final file = File(
      "${output.path}/trip_${(booking.bookingCode ?? booking.shortId).replaceAll('#', '')}.pdf",
    );
    await file.writeAsBytes(await pdf.save());

    await Share.shareXFiles(
      [XFile(file.path)],
      text:
          'KaniTaxi Booking Details for Trip ${booking.bookingCode ?? booking.shortId}',
    );
  }

  pw.Widget _buildPdfRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 4),
      child: pw.Row(
        children: [
          pw.SizedBox(
            width: 120,
            child: pw.Text(
              label,
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.Expanded(child: pw.Text(value)),
        ],
      ),
    );
  }

  Future<void> _makePhoneCall(String phoneNumber) async {
    final Uri launchUri = Uri(scheme: 'tel', path: phoneNumber);
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not launch $phoneNumber')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final booking = _booking;
    final String status = booking.status.toLowerCase();
    final bool isConfirmed = status == 'confirmed';
    final bool isCompleted = status == 'completed';
    final bool isPending = status == 'pending';

    final Color statusColor = isCompleted
        ? Colors.blue
        : (isConfirmed ? Colors.green : Colors.orange);

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        title: Text(
          'TRIP ID #${booking.bookingCode ?? booking.shortId.replaceAll('#', '')}',
          style: const TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 16,
            letterSpacing: -0.5,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            onPressed: _shareAsPdf,
            icon: const Icon(
              Icons
                  .share_rounded, // Use share icon as fallback or direct choice
              color: Colors.green,
              size: 24,
            ),
            tooltip: 'Share via WhatsApp',
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF3B82F6)),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Column(
                children: [
                  // --- TICKET START ---
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E293B),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.3),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // 1. Header (Type & Status)
                        Padding(
                          padding: const EdgeInsets.all(24),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    booking.tripType.toUpperCase(),
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.5),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 1.5,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    booking.vehicleName?.toUpperCase() ??
                                        'TAXICAB',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: statusColor.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: statusColor.withOpacity(0.3),
                                  ),
                                ),
                                child: Text(
                                  booking.status.toUpperCase(),
                                  style: TextStyle(
                                    color: statusColor,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // 2. Flight / Boarding View (Route)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      booking.pickupLocationName
                                          .split(',')
                                          .first
                                          .trim()
                                          .toUpperCase(),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w900,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    if (booking.pickupLocationName.contains(
                                      ',',
                                    ))
                                      Text(
                                        booking.pickupLocationName
                                            .split(',')
                                            .sublist(1)
                                            .join(',')
                                            .trim()
                                            .toUpperCase(),
                                        style: TextStyle(
                                          color: Colors.white.withOpacity(0.5),
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    Text(
                                      'PICKUP',
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.4),
                                        fontSize: 8,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                child: Column(
                                  children: [
                                    Icon(
                                      Icons.directions_car_rounded,
                                      color: statusColor,
                                      size: 24,
                                    ),
                                    const SizedBox(height: 4),
                                    Container(
                                      width: 40,
                                      height: 2,
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(1),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      booking.effectiveDropoffName
                                          .split(',')
                                          .first
                                          .trim()
                                          .toUpperCase(),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w900,
                                      ),
                                      textAlign: TextAlign.end,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    if (booking.effectiveDropoffName.contains(
                                      ',',
                                    ))
                                      Text(
                                        booking.effectiveDropoffName
                                            .split(',')
                                            .sublist(1)
                                            .join(',')
                                            .trim()
                                            .toUpperCase(),
                                        style: TextStyle(
                                          color: Colors.white.withOpacity(0.5),
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                        textAlign: TextAlign.end,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    Text(
                                      'DESTINATION',
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.4),
                                        fontSize: 8,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 24),

                        // 3. Dashed Divider with Notches
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              child: Row(
                                children: List.generate(
                                  20,
                                  (index) => Expanded(
                                    child: Container(
                                      margin: const EdgeInsets.symmetric(
                                        horizontal: 2,
                                      ),
                                      height: 1,
                                      color: Colors.white.withOpacity(0.1),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  width: 20,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF0F172A),
                                    borderRadius: const BorderRadius.only(
                                      topRight: Radius.circular(20),
                                      bottomRight: Radius.circular(20),
                                    ),
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.05),
                                      width: 1,
                                    ),
                                  ),
                                ),
                                Container(
                                  width: 20,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF0F172A),
                                    borderRadius: const BorderRadius.only(
                                      topLeft: Radius.circular(20),
                                      bottomLeft: Radius.circular(20),
                                    ),
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.05),
                                      width: 1,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),

                        // 4. Booking Details (Grid style)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  _buildBookingInfoItem(
                                    'PASSENGER',
                                    booking.customerName,
                                    Icons.person_rounded,
                                    trailing: InkWell(
                                      onTap: () =>
                                          _makePhoneCall(booking.customerPhone),
                                      child: const Padding(
                                        padding: EdgeInsets.only(left: 12.0),
                                        child: Icon(
                                          Icons.phone_enabled_rounded,
                                          color: Colors.green,
                                          size: 16,
                                        ),
                                      ),
                                    ),
                                  ),
                                  _buildBookingInfoItem(
                                    'FARE',
                                    '₹${booking.estimatedFare?.toInt() ?? 0}',
                                    Icons.payments_rounded,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),
                              Row(
                                children: [
                                  _buildBookingInfoItem(
                                    'DATE',
                                    DateFormat(
                                      'dd MMM yyyy',
                                    ).format(booking.pickupDateTime),
                                    Icons.calendar_today_rounded,
                                  ),
                                  _buildBookingInfoItem(
                                    'TIME',
                                    DateFormat(
                                      'hh:mm a',
                                    ).format(booking.pickupDateTime),
                                    Icons.access_time_filled_rounded,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),
                              Row(
                                children: [
                                  _buildBookingInfoItem(
                                    'DISTANCE',
                                    '${booking.distanceKm?.toStringAsFixed(1) ?? "0"} KM',
                                    Icons.straighten_rounded,
                                  ),
                                  _buildBookingInfoItem(
                                    'TRIP ID',
                                    booking.bookingCode ??
                                        booking.shortId.replaceAll('#', ''),
                                    Icons.confirmation_number_rounded,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),
                              Row(
                                children: [
                                  _buildBookingInfoItem(
                                    'PAYMENT',
                                    booking.paymentStatus.toUpperCase(),
                                    Icons.payment_rounded,
                                    trailing: booking.paymentAmount != null
                                        ? Padding(
                                            padding: const EdgeInsets.only(
                                              left: 8.0,
                                            ),
                                            child: Text(
                                              '₹${booking.paymentAmount!.toInt()}',
                                              style: const TextStyle(
                                                color: Colors.greenAccent,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 12,
                                              ),
                                            ),
                                          )
                                        : null,
                                  ),
                                  _buildBookingInfoItem(
                                    'TYPE',
                                    booking.tripType
                                        .replaceAll('multilocation', 'Tour')
                                        .toUpperCase(),
                                    Icons.merge_type_rounded,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        // 5. Driver Section (if assigned)
                        if (booking.driver != null) ...[
                          Container(
                            margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.03),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 20,
                                  backgroundColor: const Color(
                                    0xFF3B82F6,
                                  ).withOpacity(0.1),
                                  child: const Icon(
                                    Icons.person,
                                    color: Color(0xFF3B82F6),
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        booking.driver!.name,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        'Assigned Driver',
                                        style: TextStyle(
                                          color: Colors.white.withOpacity(0.4),
                                          fontSize: 10,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  onPressed: () =>
                                      _makePhoneCall(booking.driver!.phone),
                                  icon: const Icon(
                                    Icons.phone_in_talk_rounded,
                                    color: Colors.green,
                                    size: 20,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ] else if (isPending || isConfirmed) ...[
                          Padding(
                            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                            child: SizedBox(
                              width: double.infinity,
                              child: TextButton.icon(
                                onPressed: () {
                                  Navigator.pop(context, {
                                    'action': 'assign_driver',
                                    'id': booking.id,
                                    'shortId': booking.shortId,
                                  });
                                },
                                icon: const Icon(
                                  Icons.person_add_rounded,
                                  size: 18,
                                ),
                                label: const Text('ASSIGN DRIVER'),
                                style: TextButton.styleFrom(
                                  foregroundColor: const Color(0xFF3B82F6),
                                  backgroundColor: const Color(
                                    0xFF3B82F6,
                                  ).withOpacity(0.05),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 32),

                  // 6. Action Button
                  if (isPending)
                    _buildActionButton(
                      'CONFIRM BOOKING',
                      Colors.green,
                      _confirmBooking,
                    )
                  else if (isConfirmed)
                    _buildActionButton(
                      'COMPLETE BOOKING',
                      const Color(0xFF3B82F6),
                      _completeBooking,
                    ),

                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: Colors.white.withOpacity(0.1)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text(
                        'CLOSE',
                        style: TextStyle(
                          color: Colors.white54,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
    );
  }

  Widget _buildBookingInfoItem(
    String label,
    String value,
    IconData icon, {
    CrossAxisAlignment crossAxisAlignment = CrossAxisAlignment.start,
    Widget? trailing,
  }) {
    return Expanded(
      child: Column(
        crossAxisAlignment: crossAxisAlignment,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (crossAxisAlignment == CrossAxisAlignment.start) ...[
                Icon(icon, size: 12, color: Colors.white.withOpacity(0.3)),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.3),
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
              if (crossAxisAlignment == CrossAxisAlignment.end) ...[
                const SizedBox(width: 4),
                Icon(icon, size: 12, color: Colors.white.withOpacity(0.3)),
              ],
            ],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: crossAxisAlignment == CrossAxisAlignment.start
                ? MainAxisAlignment.start
                : MainAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                  overflow: TextOverflow.ellipsis,
                  textAlign: crossAxisAlignment == CrossAxisAlignment.start
                      ? TextAlign.left
                      : TextAlign.right,
                ),
              ),
              if (trailing != null) trailing,
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(String label, Color color, VoidCallback onPressed) {
    return SizedBox(
      width: double.infinity,
      height: 58,
      child: ElevatedButton(
        onPressed: _isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          elevation: 0,
          shadowColor: color.withOpacity(0.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        child: _isLoading
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2.5,
                ),
              )
            : Text(
                label,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
                ),
              ),
      ),
    );
  }
}
