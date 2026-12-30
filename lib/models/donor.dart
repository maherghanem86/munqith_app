class Donor {
  final int? id;
  final String fullName;
  final String bloodType;
  final String gender; // 'male' or 'female'
  final String phone;
  final String neighborhood;
  final double latitude;
  final double longitude;
  final DateTime? lastDonationDate;
  final bool isAvailable;
  final int totalDonations;

  const Donor({
    this.id,
    required this.fullName,
    required this.bloodType,
    required this.gender,
    required this.phone,
    required this.neighborhood,
    required this.latitude,
    required this.longitude,
    this.lastDonationDate,
    this.isAvailable = true,
    this.totalDonations = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'full_name': fullName,
      'blood_type': bloodType,
      'gender': gender,
      'phone': phone,
      'neighborhood': neighborhood,
      'latitude': latitude,
      'longitude': longitude,
      'last_donation_date': lastDonationDate?.toIso8601String(),
      'is_available': isAvailable ? 1 : 0,
      'total_donations': totalDonations,
    };
  }

  factory Donor.fromMap(Map<String, dynamic> map) {
    final rawDate = map['last_donation_date'] as String?;
    return Donor(
      id: map['id'] as int?,
      fullName: map['full_name'] as String,
      bloodType: map['blood_type'] as String,
      gender: map['gender'] as String,
      phone: map['phone'] as String,
      neighborhood: map['neighborhood'] as String,
      latitude: (map['latitude'] as num).toDouble(),
      longitude: (map['longitude'] as num).toDouble(),
      lastDonationDate:
          rawDate != null && rawDate.isNotEmpty ? DateTime.tryParse(rawDate) : null,
      isAvailable: (map['is_available'] as int? ?? 1) == 1,
      totalDonations: map['total_donations'] as int? ?? 0,
    );
  }

  Donor copyWith({
    int? id,
    String? fullName,
    String? bloodType,
    String? gender,
    String? phone,
    String? neighborhood,
    double? latitude,
    double? longitude,
    DateTime? lastDonationDate,
    bool? isAvailable,
    int? totalDonations,
  }) {
    return Donor(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      bloodType: bloodType ?? this.bloodType,
      gender: gender ?? this.gender,
      phone: phone ?? this.phone,
      neighborhood: neighborhood ?? this.neighborhood,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      lastDonationDate: lastDonationDate ?? this.lastDonationDate,
      isAvailable: isAvailable ?? this.isAvailable,
      totalDonations: totalDonations ?? this.totalDonations,
    );
  }
}
