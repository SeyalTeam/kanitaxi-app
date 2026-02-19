import 'driver_model.dart';

class Booking {
  final String id;
  final String customerName;
  final String customerPhone;
  final String tripType;
  final String pickupLocationName;
  final String? dropoffLocationName;
  final DateTime pickupDateTime;
  final DateTime? dropDateTime;
  final double? estimatedFare;
  final double? distanceKm;
  final List<String>? tourLocations;
  final String status;
  final String paymentStatus;
  final double? paymentAmount;
  final String? paymentType;
  final String? bookingCode;

  final String? vehicleName;
  final Driver? driver;

  Booking({
    required this.id,
    required this.customerName,
    required this.customerPhone,
    required this.tripType,
    required this.pickupLocationName,
    this.dropoffLocationName,
    this.tourLocations,
    required this.pickupDateTime,
    this.dropDateTime,
    this.estimatedFare,
    this.distanceKm,
    required this.status,
    required this.paymentStatus,
    this.paymentAmount,
    this.paymentType,
    this.bookingCode,
    this.vehicleName,
    this.driver,
  });

  factory Booking.fromJson(Map<String, dynamic> json) {
    List<String>? tourLocs;
    if (json['tourLocations'] != null) {
      tourLocs = (json['tourLocations'] as List)
          .map((loc) => loc['name'] as String)
          .toList();
    }

    String? vName;
    if (json['vehicle'] != null && json['vehicle'] is Map) {
      vName = json['vehicle']['name'];
    }

    return Booking(
      id: json['id'] ?? json['_id']?['\$oid'] ?? '',
      customerName: json['customerName'],
      customerPhone: json['customerPhone'],
      tripType: json['tripType'],
      pickupLocationName: json['pickupLocationName'],
      dropoffLocationName: json['dropoffLocationName'],
      tourLocations: tourLocs,
      pickupDateTime: DateTime.parse(
        json['pickupDateTime'] is Map
            ? json['pickupDateTime']['\$date']
            : json['pickupDateTime'],
      ).toLocal(),
      dropDateTime: json['dropDateTime'] != null
          ? DateTime.parse(
              json['dropDateTime'] is Map
                  ? json['dropDateTime']['\$date']
                  : json['dropDateTime'],
            ).toLocal()
          : null,
      estimatedFare: json['estimatedFare']?.toDouble(),
      distanceKm: json['distanceKm']?.toDouble(),
      status: json['status'] ?? 'pending',
      paymentStatus: json['paymentStatus'] ?? 'unpaid',
      paymentAmount: json['paymentAmount']?.toDouble(),
      paymentType: json['paymentType'],
      bookingCode: json['bookingCode'],
      vehicleName: vName,
      driver: json['driver'] != null && json['driver'] is Map<String, dynamic>
          ? Driver.fromJson(json['driver'])
          : null,
    );
  }

  String get effectiveDropoffName {
    if (tripType == 'multilocation' &&
        tourLocations != null &&
        tourLocations!.isNotEmpty) {
      return tourLocations!.last;
    }
    return dropoffLocationName ?? 'TBD';
  }

  String get shortId =>
      id.length > 8 ? '#${id.substring(id.length - 8).toUpperCase()}' : '#$id';
}
