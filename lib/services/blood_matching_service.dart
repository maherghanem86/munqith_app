import 'dart:math';
import '../models/donor.dart';
import '../models/hospital.dart';

enum DonationProtocol {
  whoStandard,   // 56 days (8 weeks) for whole blood
  localProtocol, // 90 days for males, 120 days for females
}

class EligibilityResult {
  final bool isEligible;
  final int requiredWaitDays;
  final int daysElapsed;
  final int daysRemaining;
  final DateTime? nextEligibleDate;
  final double progress; // 0.0 to 1.0

  const EligibilityResult({
    required this.isEligible,
    required this.requiredWaitDays,
    required this.daysElapsed,
    required this.daysRemaining,
    required this.nextEligibleDate,
    required this.progress,
  });
}

class MatchedDonor {
  final Donor donor;
  final double distanceKm;
  final EligibilityResult eligibility;

  const MatchedDonor({
    required this.donor,
    required this.distanceKm,
    required this.eligibility,
  });
}

class BloodMatchingService {
  static const List<String> allBloodTypes = [
    'O-',
    'O+',
    'A-',
    'A+',
    'B-',
    'B+',
    'AB-',
    'AB+',
  ];

  /// خريطة التوافق الطبي للدم الكامل (المستقبِل -> الزمر المانحة المتوافقة)
  static const Map<String, List<String>> compatibleDonorsForRecipient = {
    'O-': ['O-'],
    'O+': ['O-', 'O+'],
    'A-': ['O-', 'A-'],
    'A+': ['O-', 'O+', 'A-', 'A+'],
    'B-': ['O-', 'B-'],
    'B+': ['O-', 'O+', 'B-', 'B+'],
    'AB-': ['O-', 'A-', 'B-', 'AB-'],
    'AB+': ['O-', 'O+', 'A-', 'A+', 'B-', 'B+', 'AB-', 'AB+'],
  };

  /// أحياء دمشق مع إحداثيات GPS حقيقية
  static const Map<String, List<double>> damascusNeighborhoods = {
    'المزة': [33.5082, 36.2580],
    'أبو رمانة': [33.5198, 36.2835],
    'المالكي': [33.5210, 36.2750],
    'المهاجرين': [33.5270, 36.2790],
    'البرامكة': [33.5105, 36.2865],
    'الميدان': [33.4975, 36.2980],
    'كفرسوسة': [33.4990, 36.2695],
    'ركن الدين': [33.5380, 36.2980],
    'برزة': [33.5535, 36.3110],
    'مشروع دمر': [33.5345, 36.2240],
    'جرمانا': [33.4865, 36.3480],
  };

  static bool isBloodCompatible({
    required String donorBloodType,
    required String recipientBloodType,
  }) {
    final allowed = compatibleDonorsForRecipient[recipientBloodType] ?? [];
    return allowed.contains(donorBloodType);
  }

  static List<String> getCompatibleDonorTypes(String recipientBloodType) {
    return compatibleDonorsForRecipient[recipientBloodType] ?? [recipientBloodType];
  }

  /// حساب المسافة الجغرافية بالكيلومتر باستخدام صيغة Haversine
  static double calculateDistanceKm(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const double earthRadiusKm = 6371.0;
    final double dLat = _degreesToRadians(lat2 - lat1);
    final double dLon = _degreesToRadians(lon2 - lon1);

    final double a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_degreesToRadians(lat1)) *
            cos(_degreesToRadians(lat2)) *
            sin(dLon / 2) *
            sin(dLon / 2);

    final double c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return double.parse((earthRadiusKm * c).toStringAsFixed(2));
  }

  static double _degreesToRadians(double degrees) => degrees * pi / 180.0;

  /// حساب الفترة الزمنية المسموحة للتبرع القادم
  static EligibilityResult calculateEligibility({
    required DateTime? lastDonationDate,
    required String gender,
    DonationProtocol protocol = DonationProtocol.localProtocol,
    DateTime? referenceDate,
  }) {
    final now = referenceDate ?? DateTime.now();
    final int waitDays = protocol == DonationProtocol.whoStandard
        ? 56
        : (gender == 'female' ? 120 : 90);

    if (lastDonationDate == null) {
      return EligibilityResult(
        isEligible: true,
        requiredWaitDays: waitDays,
        daysElapsed: waitDays,
        daysRemaining: 0,
        nextEligibleDate: now,
        progress: 1.0,
      );
    }

    final DateTime cleanLast = DateTime(
      lastDonationDate.year,
      lastDonationDate.month,
      lastDonationDate.day,
    );
    final DateTime cleanNow = DateTime(now.year, now.month, now.day);
    final int elapsed = cleanNow.difference(cleanLast).inDays;
    final DateTime nextDate = cleanLast.add(Duration(days: waitDays));
    final int remaining = (waitDays - elapsed).clamp(0, waitDays);
    final bool eligible = elapsed >= waitDays;
    final double progress = (elapsed / waitDays).clamp(0.0, 1.0);

    return EligibilityResult(
      isEligible: eligible,
      requiredWaitDays: waitDays,
      daysElapsed: elapsed < 0 ? 0 : elapsed,
      daysRemaining: remaining,
      nextEligibleDate: nextDate,
      progress: progress,
    );
  }

  static List<MatchedDonor> findMatchingDonors({
    required List<Donor> allDonors,
    required Hospital hospital,
    required String recipientBloodType,
    double maxRadiusKm = 15.0,
    bool onlyEligible = true,
    DonationProtocol protocol = DonationProtocol.localProtocol,
  }) {
    final List<MatchedDonor> results = [];

    for (final donor in allDonors) {
      if (!donor.isAvailable) continue;
      if (!isBloodCompatible(
        donorBloodType: donor.bloodType,
        recipientBloodType: recipientBloodType,
      )) {
        continue;
      }

      final eligibility = calculateEligibility(
        lastDonationDate: donor.lastDonationDate,
        gender: donor.gender,
        protocol: protocol,
      );

      if (onlyEligible && !eligibility.isEligible) continue;

      final distance = calculateDistanceKm(
        hospital.latitude,
        hospital.longitude,
        donor.latitude,
        donor.longitude,
      );

      if (distance <= maxRadiusKm) {
        results.add(
          MatchedDonor(
            donor: donor,
            distanceKm: distance,
            eligibility: eligibility,
          ),
        );
      }
    }

    results.sort((a, b) {
      final bool aExact = a.donor.bloodType == recipientBloodType;
      final bool bExact = b.donor.bloodType == recipientBloodType;
      if (aExact != bExact) return aExact ? -1 : 1;
      return a.distanceKm.compareTo(b.distanceKm);
    });

    return results;
  }

  static String urgencyLabel(String urgency) {
    switch (urgency) {
      case 'critical':
        return 'حالة حرجة';
      case 'urgent':
        return 'عاجل';
      default:
        return 'عادي';
    }
  }
}
