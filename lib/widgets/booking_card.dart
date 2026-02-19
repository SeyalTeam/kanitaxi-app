import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/booking_model.dart';
import '../screens/booking_details_page.dart';

class BookingCard extends StatelessWidget {
  final Booking booking;
  final VoidCallback? onRefresh;
  final Function(Map)? onAction;
  final Color? customColor;

  const BookingCard({
    super.key,
    required this.booking,
    this.onRefresh,
    this.onAction,
    this.customColor,
  });

  @override
  Widget build(BuildContext context) {
    final timeFormat = DateFormat('hh:mm a');
    final dateOnlyFormat = DateFormat('dd MMM');

    // Dynamic card color based on status, with customColor override
    final Color cardColor =
        customColor ??
        (booking.status.toLowerCase() == 'confirmed'
            ? const Color(0xFF10B981) // Emerald Green for Confirmed
            : booking.status.toLowerCase() == 'pending'
            ? const Color(0xFF3B82F6) // Premium Blue for Pending
            : booking.status.toLowerCase() == 'completed'
            ? const Color(0xFF64748B) // Slate for Completed
            : const Color(0xFF475569)); // Darker slate for others/cancelled
    const Color textColor = Colors.white;
    const Color subTextColor = Colors.white70;

    String pickupLabel = booking.pickupLocationName.split(',').first.trim();
    String dropoffLabel = booking.effectiveDropoffName.split(',').first.trim();

    String tripTypeLabel = booking.tripType
        .replaceAll('multilocation', 'Tour')
        .toUpperCase();

    return GestureDetector(
      onTap: () async {
        final result = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => BookingDetailsPage(booking: booking),
          ),
        );
        if (result == true && onRefresh != null) {
          onRefresh!();
        } else if (result is Map && onAction != null) {
          onAction!(result);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Row: Title & Price
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        children: [
                          Text(
                            tripTypeLabel,
                            style: const TextStyle(
                              color: textColor,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (booking.vehicleName != null)
                            Text(
                              booking.vehicleName!.toUpperCase(),
                              style: const TextStyle(
                                color: subTextColor,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          if (booking.bookingCode != null)
                            Text(
                              '#${booking.bookingCode}',
                              style: TextStyle(
                                color: textColor.withOpacity(0.9),
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              booking.status.toUpperCase(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: _getPaymentStatusColor(
                                booking.paymentStatus,
                              ).withOpacity(0.3),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: _getPaymentStatusColor(
                                  booking.paymentStatus,
                                ).withOpacity(0.8),
                                width: 1.0,
                              ),
                            ),
                            child: Text(
                              booking.paymentStatus.toUpperCase(),
                              style: TextStyle(
                                color: _getPaymentStatusColor(
                                  booking.paymentStatus,
                                ),
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '₹${booking.estimatedFare?.toInt() ?? 0}',
                      style: const TextStyle(
                        color: textColor,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (booking.paymentAmount != null &&
                        booking.paymentAmount! > 0)
                      Text(
                        'PAID: ₹${booking.paymentAmount!.toInt()}${booking.paymentType != null ? " (${booking.paymentType})" : ""}',
                        style: const TextStyle(
                          color: Colors.greenAccent,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Middle Row: Timeline
            Row(
              children: [
                // Pickup Info
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        timeFormat.format(booking.pickupDateTime),
                        style: const TextStyle(
                          color: subTextColor,
                          fontSize: 10,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        dateOnlyFormat
                            .format(booking.pickupDateTime)
                            .toUpperCase(),
                        style: const TextStyle(
                          color: textColor,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),

                // Connector
                Expanded(
                  flex: 4,
                  child: Column(
                    children: [
                      Text(
                        '${booking.distanceKm?.toStringAsFixed(1) ?? "0"} KM',
                        style: const TextStyle(
                          color: subTextColor,
                          fontSize: 10,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const CircleAvatar(
                            radius: 3,
                            backgroundColor: textColor,
                          ),
                          Expanded(
                            child: Container(height: 1, color: subTextColor),
                          ),
                          const CircleAvatar(
                            radius: 3,
                            backgroundColor: textColor,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Dropoff Info
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        booking.dropDateTime != null
                            ? timeFormat.format(booking.dropDateTime!)
                            : '--:--',
                        style: const TextStyle(
                          color: subTextColor,
                          fontSize: 10,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        booking.dropDateTime != null
                            ? dateOnlyFormat
                                  .format(booking.dropDateTime!)
                                  .toUpperCase()
                            : 'TBD',
                        style: const TextStyle(
                          color: textColor,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),

            // Bottom Row: Location Names
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pickupLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: textColor,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        dropoffLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: const TextStyle(
                          color: textColor,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Icons/Contact Info
            Row(
              children: [
                const Icon(Icons.person_outline, color: subTextColor, size: 14),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    booking.customerName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: textColor, fontSize: 12),
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.phone_outlined, color: subTextColor, size: 14),
                const SizedBox(width: 4),
                Text(
                  booking.customerPhone,
                  style: const TextStyle(color: textColor, fontSize: 12),
                ),
                if (booking.bookingCode != null) ...[
                  const SizedBox(width: 8),
                  const Icon(Icons.tag, color: subTextColor, size: 14),
                  const SizedBox(width: 2),
                  Text(
                    booking.bookingCode!,
                    style: const TextStyle(
                      color: textColor,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
                const Spacer(),
                const Icon(Icons.info_outline, color: textColor, size: 16),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _getPaymentStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'paid':
        return Colors.greenAccent;
      case 'partial':
        return Colors.orangeAccent;
      case 'failed':
        return Colors.redAccent;
      case 'unpaid':
      default:
        return Colors.white;
    }
  }
}
