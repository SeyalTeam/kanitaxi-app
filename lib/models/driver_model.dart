class Driver {
  final String id;
  final String name;
  final String phone;
  final String? photoUrl;
  final String status;
  final bool isAvailable;

  Driver({
    required this.id,
    required this.name,
    required this.phone,
    this.photoUrl,
    this.status = 'available',
    this.isAvailable = true,
  });

  factory Driver.fromJson(Map<String, dynamic> json) {
    String? pUrl;
    if (json['photo'] != null && json['photo'] is Map) {
      pUrl = json['photo']['url'];
    }

    return Driver(
      id: json['id'] ?? json['_id']?['\$oid'] ?? '',
      name: json['name'] ?? 'Unknown Driver',
      phone: json['phone'] ?? '',
      photoUrl: pUrl,
      status: json['status'] ?? 'available',
      isAvailable: json['isAvailable'] ?? (json['status'] == 'available'),
    );
  }
}
