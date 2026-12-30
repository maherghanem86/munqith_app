class DonationRecord {
  final int? id;
  final int donorId;
  final int hospitalId;
  final int? requestId;
  final DateTime donationDate;
  final String notes;

  const DonationRecord({
    this.id,
    required this.donorId,
    required this.hospitalId,
    this.requestId,
    required this.donationDate,
    this.notes = '',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'donor_id': donorId,
      'hospital_id': hospitalId,
      'request_id': requestId,
      'donation_date': donationDate.toIso8601String(),
      'notes': notes,
    };
  }
}
