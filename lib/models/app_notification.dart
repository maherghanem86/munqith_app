class AppNotification {
  final int? id;
  final int donorId;
  final int requestId;
  final String title;
  final String body;
  final double distanceKm;
  final bool isRead;
  final String responseStatus; // 'pending' | 'accepted' | 'declined'
  final DateTime createdAt;

  // Joined fields
  final String? donorName;
  final String? donorBloodType;

  const AppNotification({
    this.id,
    required this.donorId,
    required this.requestId,
    required this.title,
    required this.body,
    required this.distanceKm,
    this.isRead = false,
    this.responseStatus = 'pending',
    required this.createdAt,
    this.donorName,
    this.donorBloodType,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'donor_id': donorId,
      'request_id': requestId,
      'title': title,
      'body': body,
      'distance_km': distanceKm,
      'is_read': isRead ? 1 : 0,
      'response_status': responseStatus,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory AppNotification.fromMap(Map<String, dynamic> map) {
    return AppNotification(
      id: map['id'] as int?,
      donorId: map['donor_id'] as int,
      requestId: map['request_id'] as int,
      title: map['title'] as String,
      body: map['body'] as String,
      distanceKm: (map['distance_km'] as num).toDouble(),
      isRead: (map['is_read'] as int? ?? 0) == 1,
      responseStatus: map['response_status'] as String? ?? 'pending',
      createdAt: DateTime.parse(map['created_at'] as String),
      donorName: map['donor_name'] as String?,
      donorBloodType: map['donor_blood_type'] as String?,
    );
  }
}
