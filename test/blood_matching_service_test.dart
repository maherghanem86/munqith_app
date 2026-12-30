import 'package:flutter_test/flutter_test.dart';
import 'package:munqith_app/models/donor.dart';
import 'package:munqith_app/models/hospital.dart';
import 'package:munqith_app/services/blood_matching_service.dart';

void main() {
  group('BloodMatchingService - التوافق الطبي والموقع الجغرافي والأهلية', () {
    test('O- معطٍ عام لجميع الزمر الدموية', () {
      for (final recipient in BloodMatchingService.allBloodTypes) {
        expect(
          BloodMatchingService.isBloodCompatible(
            donorBloodType: 'O-',
            recipientBloodType: recipient,
          ),
          isTrue,
        );
      }
    });

    test('AB+ مستقبل عام لجميع الزمر الدموية', () {
      for (final donor in BloodMatchingService.allBloodTypes) {
        expect(
          BloodMatchingService.isBloodCompatible(
            donorBloodType: donor,
            recipientBloodType: 'AB+',
          ),
          isTrue,
        );
      }
    });

    test('حساب المسافة الجغرافية بين مشفى المواساة ومشفى المجتهد بدمشق', () {
      final dist = BloodMatchingService.calculateDistanceKm(
        33.5138, 36.2633, // المواساة
        33.5015, 36.2921, // المجتهد
      );
      expect(dist, greaterThan(2.5));
      expect(dist, lessThan(3.5));
    });

    test('حساب الأهلية الزمنية وفق المعيار المحلي (90 ذكر / 120 أنثى)', () {
      final ref = DateTime(2026, 6, 1);
      final maleRecent = BloodMatchingService.calculateEligibility(
        lastDonationDate: DateTime(2026, 4, 15),
        gender: 'male',
        protocol: DonationProtocol.localProtocol,
        referenceDate: ref,
      );
      expect(maleRecent.isEligible, isFalse);
      expect(maleRecent.daysRemaining, equals(43));

      final femaleEligible = BloodMatchingService.calculateEligibility(
        lastDonationDate: DateTime(2026, 1, 1),
        gender: 'female',
        protocol: DonationProtocol.localProtocol,
        referenceDate: ref,
      );
      expect(femaleEligible.isEligible, isTrue);
      expect(femaleEligible.daysRemaining, equals(0));
    });

    test('مطابقة المتبرعين المؤهلين فقط وترتيبهم حسب الأقرب جغرافياً', () {
      const hospital = Hospital(
        id: 1,
        name: 'مشفى المواساة الجامعي',
        neighborhood: 'المزة',
        phone: '011-2126500',
        latitude: 33.5138,
        longitude: 36.2633,
      );

      final donors = [
        Donor(
          id: 1,
          fullName: 'متبرع بعيد مؤهل',
          bloodType: 'O-',
          gender: 'male',
          phone: '0933000001',
          neighborhood: 'جرمانا',
          latitude: 33.4865,
          longitude: 36.3480,
          lastDonationDate: DateTime.now().subtract(const Duration(days: 100)),
        ),
        Donor(
          id: 2,
          fullName: 'متبرع قريب مؤهل',
          bloodType: 'O-',
          gender: 'male',
          phone: '0933000002',
          neighborhood: 'المزة',
          latitude: 33.5082,
          longitude: 36.2580,
          lastDonationDate: DateTime.now().subtract(const Duration(days: 100)),
        ),
        Donor(
          id: 3,
          fullName: 'متبرع قريب غير مؤهل زمنياً',
          bloodType: 'O-',
          gender: 'male',
          phone: '0933000003',
          neighborhood: 'المزة',
          latitude: 33.5120,
          longitude: 36.2620,
          lastDonationDate: DateTime.now().subtract(const Duration(days: 20)),
        ),
      ];

      final matched = BloodMatchingService.findMatchingDonors(
        allDonors: donors,
        hospital: hospital,
        recipientBloodType: 'O-',
        maxRadiusKm: 15.0,
      );

      expect(matched.length, equals(2));
      expect(matched.first.donor.id, equals(2));
    });
  });
}
