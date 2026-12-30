import 'package:flutter/material.dart';
import '../models/donor.dart';
import '../models/hospital.dart';
import '../services/blood_matching_service.dart';
import '../theme/app_theme.dart';

/// خريطة تفاعلية محلية لمدينة دمشق (تعمل بدون إنترنت أو مفاتيح API)
/// تعرض مواقع المشافي والمتبرعين ونطاق التغطية الجغرافية
class DamascusMapWidget extends StatelessWidget {
  final List<Hospital> hospitals;
  final List<Donor> donors;
  final Hospital? selectedHospital;

  const DamascusMapWidget({
    super.key,
    required this.hospitals,
    required this.donors,
    this.selectedHospital,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 250,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFCBD5E1)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          CustomPaint(
            size: Size.infinite,
            painter: _DamascusMapPainter(
              hospitals: hospitals,
              donors: donors,
              selectedHospital: selectedHospital,
            ),
          ),
          Positioned(
            top: 10,
            right: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xEBFFFFFF),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.local_hospital, size: 14, color: AppTheme.primaryRed),
                  SizedBox(width: 4),
                  Text('مشفى', style: TextStyle(fontSize: 11)),
                  SizedBox(width: 10),
                  Icon(Icons.circle, size: 10, color: AppTheme.successGreen),
                  SizedBox(width: 4),
                  Text('متبرع مؤهل', style: TextStyle(fontSize: 11)),
                  SizedBox(width: 10),
                  Icon(Icons.circle, size: 10, color: Colors.grey),
                  SizedBox(width: 4),
                  Text('فترة انتظار', style: TextStyle(fontSize: 11)),
                ],
              ),
            ),
          ),
          Positioned(
            bottom: 8,
            left: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xCCFFFFFF),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'خريطة التغطية الجغرافية - دمشق (إحداثيات GPS حقيقية)',
                style: TextStyle(fontSize: 10, color: Colors.black54),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DamascusMapPainter extends CustomPainter {
  final List<Hospital> hospitals;
  final List<Donor> donors;
  final Hospital? selectedHospital;

  // حدود جغرافية تقريبية لدمشق الكبرى
  static const double minLat = 33.478;
  static const double maxLat = 33.565;
  static const double minLng = 36.215;
  static const double maxLng = 36.360;

  _DamascusMapPainter({
    required this.hospitals,
    required this.donors,
    required this.selectedHospital,
  });

  Offset _project(double lat, double lng, Size size) {
    final double xNorm = ((lng - minLng) / (maxLng - minLng)).clamp(0.05, 0.95);
    final double yNorm =
        (1.0 - ((lat - minLat) / (maxLat - minLat))).clamp(0.08, 0.92);
    return Offset(xNorm * size.width, yNorm * size.height);
  }

  @override
  void paint(Canvas canvas, Size size) {
    // شبكة خطوط خلفية للخريطة
    final gridPaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..strokeWidth = 1;

    for (int i = 1; i < 6; i++) {
      final dx = size.width * i / 6;
      canvas.drawLine(Offset(dx, 0), Offset(dx, size.height), gridPaint);
    }
    for (int i = 1; i < 4; i++) {
      final dy = size.height * i / 4;
      canvas.drawLine(Offset(0, dy), Offset(size.width, dy), gridPaint);
    }

    // رسم دوائر نطاق البحث حول المشفى المحدد (5 كم و 10 كم)
    if (selectedHospital != null) {
      final center = _project(
        selectedHospital!.latitude,
        selectedHospital!.longitude,
        size,
      );
      final ringFill = Paint()..color = const Color(0x18C62828);
      final ringStroke = Paint()
        ..color = const Color(0x66C62828)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4;

      canvas.drawCircle(center, size.width * 0.24, ringFill);
      canvas.drawCircle(center, size.width * 0.24, ringStroke);
      canvas.drawCircle(center, size.width * 0.13, ringStroke);
    }

    // رسم المتبرعين
    for (final donor in donors) {
      final pos = _project(donor.latitude, donor.longitude, size);
      final eligible = BloodMatchingService.calculateEligibility(
        lastDonationDate: donor.lastDonationDate,
        gender: donor.gender,
      ).isEligible;

      final paint = Paint()
        ..color = (eligible && donor.isAvailable)
            ? AppTheme.successGreen
            : Colors.grey;
      canvas.drawCircle(pos, 5.5, paint);
      canvas.drawCircle(
        pos,
        5.5,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }

    // رسم المشافي
    for (final h in hospitals) {
      final pos = _project(h.latitude, h.longitude, size);
      final isSelected = selectedHospital?.id == h.id;
      final radius = isSelected ? 9.5 : 7.0;

      canvas.drawCircle(
        pos,
        radius,
        Paint()..color = AppTheme.primaryRed,
      );
      canvas.drawCircle(
        pos,
        radius,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );

      // إشارة الصليب الطبي داخل نقطة المشفى
      final crossPaint = Paint()
        ..color = Colors.white
        ..strokeWidth = 1.8;
      canvas.drawLine(
        Offset(pos.dx - 3.5, pos.dy),
        Offset(pos.dx + 3.5, pos.dy),
        crossPaint,
      );
      canvas.drawLine(
        Offset(pos.dx, pos.dy - 3.5),
        Offset(pos.dx, pos.dy + 3.5),
        crossPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DamascusMapPainter oldDelegate) => true;
}
