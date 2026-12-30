import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/donor.dart';
import '../models/hospital.dart';
import '../services/blood_matching_service.dart';
import '../theme/app_theme.dart';
import '../widgets/damascus_map_widget.dart';

class HospitalsScreen extends StatefulWidget {
  const HospitalsScreen({super.key});

  @override
  State<HospitalsScreen> createState() => _HospitalsScreenState();
}

class _HospitalsScreenState extends State<HospitalsScreen> {
  List<Hospital> _hospitals = [];
  List<Donor> _donors = [];
  Hospital? _selectedHospital;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final hospitals = await DatabaseHelper.instance.getHospitals();
    final donors = await DatabaseHelper.instance.getDonors();
    if (!mounted) return;
    setState(() {
      _hospitals = hospitals;
      _donors = donors;
      _selectedHospital = hospitals.isNotEmpty ? hospitals.first : null;
      _loading = false;
    });
  }

  int _nearbyEligibleCount(Hospital h, double radiusKm) {
    return _donors.where((d) {
      if (!d.isAvailable) return false;
      final elig = BloodMatchingService.calculateEligibility(
        lastDonationDate: d.lastDonationDate,
        gender: d.gender,
      );
      if (!elig.isEligible) return false;
      final dist = BloodMatchingService.calculateDistanceKm(
        h.latitude,
        h.longitude,
        d.latitude,
        d.longitude,
      );
      return dist <= radiusKm;
    }).length;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('مشافي دمشق والخريطة الجغرافية')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(14),
              children: [
                DamascusMapWidget(
                  hospitals: _hospitals,
                  donors: _donors,
                  selectedHospital: _selectedHospital,
                ),
                const SizedBox(height: 14),
                const Text(
                  'اختر مشفى لعرض نطاق التغطية على الخريطة:',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 8),
                ..._hospitals.map((h) {
                  final selected = _selectedHospital?.id == h.id;
                  final nearby5 = _nearbyEligibleCount(h, 5.0);
                  return Card(
                    color: selected ? AppTheme.softRose : Colors.white,
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      onTap: () => setState(() => _selectedHospital = h),
                      leading: CircleAvatar(
                        backgroundColor: selected
                            ? AppTheme.primaryRed
                            : const Color(0xFFFFEBEE),
                        child: Icon(
                          Icons.local_hospital,
                          color: selected ? Colors.white : AppTheme.primaryRed,
                        ),
                      ),
                      title: Text(
                        h.name,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        '${h.neighborhood} • هاتف: ${h.phone}\nإحداثيات: ${h.latitude.toStringAsFixed(4)}, ${h.longitude.toStringAsFixed(4)}',
                      ),
                      isThreeLine: true,
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$nearby5',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.successGreen,
                            ),
                          ),
                          const Text(
                            'ضمن 5 كم',
                            style: TextStyle(fontSize: 10.5),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
    );
  }
}
