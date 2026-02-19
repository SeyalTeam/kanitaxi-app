class Vehicle {
  final String id;
  final String name;
  final String? number;
  final String? iconUrl;
  final String? category;
  final String? ownerName;
  final int? seatCount;
  final DateTime? lastFc;

  Vehicle({
    required this.id,
    required this.name,
    this.number,
    this.iconUrl,
    this.category,
    this.ownerName,
    this.seatCount,
    this.lastFc,
  });

  factory Vehicle.fromJson(Map<String, dynamic> json) {
    return Vehicle(
      id: json['id'],
      name: json['name'],
      number: json['number'],
      iconUrl: json['icon'] != null ? json['icon']['url'] : null,
      category: json['category'],
      ownerName: json['ownerName'] ?? json['owner'],
      seatCount: json['seatCount'],
      lastFc: json['lastFc'] != null ? DateTime.parse(json['lastFc']) : null,
    );
  }
}

class TripTariff {
  final double perKmRate;
  final double bata;
  final double minDistance;
  final String? extras;

  TripTariff({
    required this.perKmRate,
    required this.bata,
    required this.minDistance,
    this.extras,
  });

  factory TripTariff.fromJson(Map<String, dynamic> json) {
    return TripTariff(
      perKmRate: (json['perKmRate'] ?? 0).toDouble(),
      bata: (json['bata'] ?? 0).toDouble(),
      minDistance: (json['minDistance'] ?? 0).toDouble(),
      extras: json['extras']?.toString(),
    );
  }
}

class PackageTariff {
  final int hours;
  final double perHourRate;
  final int km;
  final double bata;
  final double extraKmRate;
  final double extraHourRate;
  final double nightBata;
  final String? extras;

  PackageTariff({
    required this.hours,
    required this.perHourRate,
    required this.km,
    required this.bata,
    required this.extraKmRate,
    required this.extraHourRate,
    required this.nightBata,
    this.extras,
  });

  factory PackageTariff.fromJson(Map<String, dynamic> json) {
    return PackageTariff(
      hours: json['hours'] ?? 0,
      perHourRate: (json['perHourRate'] ?? 0).toDouble(),
      km: json['km'] ?? 0,
      bata: (json['bata'] ?? 0).toDouble(),
      extraKmRate: (json['extraKmRate'] ?? 0).toDouble(),
      extraHourRate: (json['extraHourRate'] ?? 0).toDouble(),
      nightBata: (json['nightBata'] ?? 0).toDouble(),
      extras: json['extras']?.toString(),
    );
  }
}

class Tariff {
  final String id;
  final Vehicle vehicle;
  final TripTariff oneway;
  final TripTariff roundtrip;
  final PackageTariff packages;

  Tariff({
    required this.id,
    required this.vehicle,
    required this.oneway,
    required this.roundtrip,
    required this.packages,
  });

  factory Tariff.fromJson(Map<String, dynamic> json) {
    return Tariff(
      id: json['id'],
      vehicle: Vehicle.fromJson(json['vehicle']),
      oneway: TripTariff.fromJson(json['oneway']),
      roundtrip: TripTariff.fromJson(json['roundtrip']),
      packages: PackageTariff.fromJson(json['packages']),
    );
  }
}
