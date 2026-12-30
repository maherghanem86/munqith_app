import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/app_user.dart';
import '../models/donor.dart';
import '../models/hospital.dart';
import '../services/blood_matching_service.dart';
import '../theme/app_theme.dart';
import '../widgets/damascus_map_widget.dart';

class HospitalsScreen extends StatefulWidget {
  final AppUser currentUser;

  const HospitalsScreen({super.key, required this.currentUser});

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

  Future<void> _showAddHospitalDialog() async {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    String selectedHood = 'المزة';

    final added = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('إضافة مشفى جديد (صلاحية الإدارة)'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'اسم المشفى'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'رقم الهاتف'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: selectedHood,
                decoration: const InputDecoration(labelText: 'المنطقة في دمشق'),
                items: BloodMatchingService.damascusNeighborhoods.keys
                    .map((n) => DropdownMenuItem(value: n, child: Text(n)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDialogState(() => selectedHood = v);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                final coords =
                    BloodMatchingService.damascusNeighborhoods[selectedHood]!;
                await DatabaseHelper.instance.insertHospital(
                  Hospital(
                    name: nameCtrl.text.trim(),
                    neighborhood: selectedHood,
                    phone: phoneCtrl.text.trim().isEmpty
                        ? '011-0000000'
                        : phoneCtrl.text.trim(),
                    latitude: coords[0],
                    longitude: coords[1],
                  ),
                );
                if (ctx.mounted) Navigator.of(ctx).pop(true);
              },
              child: const Text('إضافة'),
            ),
          ],
        ),
      ),
    );

    if (added == true) {
      await _load();
    }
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
    final isAdmin = widget.currentUser.isAdmin;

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
                const SizedBox(height: 60),
              ],
            ),
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              onPressed: _showAddHospitalDialog,
              icon: const Icon(Icons.add_business),
              label: const Text('إضافة مشفى'),
            )
          : null,
    );
  }
}
