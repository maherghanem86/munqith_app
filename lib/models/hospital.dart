class Hospital {
  final int? id;
  final String name;
  final String neighborhood;
  final String phone;
  final double latitude;
  final double longitude;

  const Hospital({
    this.id,
    required this.name,
    required this.neighborhood,
    required this.phone,
    required this.latitude,
    required this.longitude,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'neighborhood': neighborhood,
      'phone': phone,
      'latitude': latitude,
      'longitude': longitude,
    };
  }

  factory Hospital.fromMap(Map<String, dynamic> map) {
    return Hospital(
      id: map['id'] as int?,
      name: map['name'] as String,
      neighborhood: map['neighborhood'] as String,
      phone: map['phone'] as String,
      latitude: (map['latitude'] as num).toDouble(),
      longitude: (map['longitude'] as num).toDouble(),
    );
  }
}
