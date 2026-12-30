class BloodRequest {
  final int? id;
  final String patientName;
  final String bloodType;
  final int unitsNeeded;
  final String urgency; // 'critical' | 'urgent' | 'normal'
  final int hospitalId;
  final String contactPhone;
  final String notes;
  final String status; // 'open' | 'fulfilled' | 'cancelled'
  final DateTime createdAt;

  // Joined convenience fields
  final String? hospitalName;
  final String? hospitalNeighborhood;
  final double? hospitalLat;
  final double? hospitalLng;

  const BloodRequest({
    this.id,
    required this.patientName,
    required this.bloodType,
    required this.unitsNeeded,
    required this.urgency,
    required this.hospitalId,
    required this.contactPhone,
    this.notes = '',
    this.status = 'open',
    required this.createdAt,
    this.hospitalName,
    this.hospitalNeighborhood,
    this.hospitalLat,
    this.hospitalLng,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'patient_name': patientName,
      'blood_type': bloodType,
      'units_needed': unitsNeeded,
      'urgency': urgency,
      'hospital_id': hospitalId,
      'contact_phone': contactPhone,
      'notes': notes,
      'status': status,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory BloodRequest.fromMap(Map<String, dynamic> map) {
    return BloodRequest(
      id: map['id'] as int?,
      patientName: map['patient_name'] as String,
      bloodType: map['blood_type'] as String,
      unitsNeeded: map['units_needed'] as int? ?? 1,
      urgency: map['urgency'] as String,
      hospitalId: map['hospital_id'] as int,
      contactPhone: map['contact_phone'] as String,
      notes: map['notes'] as String? ?? '',
      status: map['status'] as String? ?? 'open',
      createdAt: DateTime.parse(map['created_at'] as String),
      hospitalName: map['hospital_name'] as String?,
      hospitalNeighborhood: map['hospital_neighborhood'] as String?,
      hospitalLat: map['hospital_lat'] != null
          ? (map['hospital_lat'] as num).toDouble()
          : null,
      hospitalLng: map['hospital_lng'] != null
          ? (map['hospital_lng'] as num).toDouble()
          : null,
    );
  }
}
