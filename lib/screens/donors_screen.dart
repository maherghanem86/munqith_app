import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../database/database_helper.dart';
import '../models/app_user.dart';
import '../models/donor.dart';
import '../models/hospital.dart';
import '../services/blood_matching_service.dart';
import '../theme/app_theme.dart';
import '../widgets/blood_type_badge.dart';
import 'add_donor_screen.dart';

class DonorsScreen extends StatefulWidget {
  final AppUser currentUser;
  final VoidCallback onDataChanged;

  const DonorsScreen({
    super.key,
    required this.currentUser,
    required this.onDataChanged,
  });

  @override
  State<DonorsScreen> createState() => _DonorsScreenState();
}

class _DonorsScreenState extends State<DonorsScreen> {
  List<Donor> _donors = [];
  List<Hospital> _hospitals = [];
  Hospital? _referenceHospital;
  String _selectedBloodType = 'الكل';
  bool _onlyEligible = false;
  bool _useMedicalCompatibility = true;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final donors = await DatabaseHelper.instance.getDonors();
    final hospitals = await DatabaseHelper.instance.getHospitals();
    if (!mounted) return;
    setState(() {
      _donors = donors;
      _hospitals = hospitals;
      _referenceHospital ??= hospitals.isNotEmpty ? hospitals.first : null;
      _loading = false;
    });
  }

  Future<void> _openAddDonor() async {
    final added = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const AddDonorScreen()),
    );
    if (added == true) {
      await _loadData();
      widget.onDataChanged();
    }
  }

  Future<void> _recordQuickDonation(Donor donor) async {
    if (_referenceHospital == null) return;
    await DatabaseHelper.instance.recordDonation(
      donorId: donor.id!,
      hospitalId: _referenceHospital!.id!,
      notes: 'تبرع موثّق عبر لوحة الإدارة في ${_referenceHospital!.name}',
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'تم توثيق تبرع ${donor.fullName} وإعادة ضبط فترة الانتظار بنجاح',
        ),
      ),
    );
    await _loadData();
    widget.onDataChanged();
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = widget.currentUser.isAdmin;
    final filteredDonors = _donors.where((d) {
      if (_selectedBloodType != 'الكل') {
        if (_useMedicalCompatibility) {
          if (!BloodMatchingService.isBloodCompatible(
            donorBloodType: d.bloodType,
            recipientBloodType: _selectedBloodType,
          )) {
            return false;
          }
        } else if (d.bloodType != _selectedBloodType) {
          return false;
        }
      }
      if (_onlyEligible) {
        final elig = BloodMatchingService.calculateEligibility(
          lastDonationDate: d.lastDonationDate,
          gender: d.gender,
        );
        if (!elig.isEligible || !d.isAvailable) return false;
      }
      return true;
    }).toList();

    if (_referenceHospital != null) {
      filteredDonors.sort((a, b) {
        final da = BloodMatchingService.calculateDistanceKm(
          _referenceHospital!.latitude,
          _referenceHospital!.longitude,
          a.latitude,
          a.longitude,
        );
        final db = BloodMatchingService.calculateDistanceKm(
          _referenceHospital!.latitude,
          _referenceHospital!.longitude,
          b.latitude,
          b.longitude,
        );
        return da.compareTo(db);
      });
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isAdmin ? 'إدارة سجل المتبرعين' : 'البحث الجغرافي عن متبرعين',
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_hospitals.isNotEmpty)
                        DropdownButtonFormField<Hospital>(
                          value: _referenceHospital,
                          decoration: const InputDecoration(
                            labelText: 'حساب المسافة من مشفى:',
                            prefixIcon: Icon(Icons.my_location,
                                color: AppTheme.primaryRed),
                          ),
                          items: _hospitals
                              .map(
                                (h) => DropdownMenuItem(
                                  value: h,
                                  child: Text(h.name),
                                ),
                              )
                              .toList(),
                          onChanged: (v) =>
                              setState(() => _referenceHospital = v),
                        ),
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            'الكل',
                            ...BloodMatchingService.allBloodTypes
                          ].map((bt) {
                            final selected = _selectedBloodType == bt;
                            return Padding(
                              padding: const EdgeInsets.only(left: 6),
                              child: ChoiceChip(
                                label: Text(
                                  bt,
                                  style: TextStyle(
                                    color: selected
                                        ? Colors.white
                                        : Colors.black87,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                selected: selected,
                                selectedColor: AppTheme.primaryRed,
                                onSelected: (_) =>
                                    setState(() => _selectedBloodType = bt),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      Row(
                        children: [
                          FilterChip(
                            label: const Text('المؤهلون الآن فقط'),
                            selected: _onlyEligible,
                            onSelected: (v) =>
                                setState(() => _onlyEligible = v),
                          ),
                          const SizedBox(width: 8),
                          FilterChip(
                            label: const Text('توافق طبي للزمر'),
                            selected: _useMedicalCompatibility,
                            onSelected: (v) =>
                                setState(() => _useMedicalCompatibility = v),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(14),
                    itemCount: filteredDonors.length,
                    itemBuilder: (_, idx) {
                      final donor = filteredDonors[idx];
                      final isMe = widget.currentUser.donorId == donor.id;
                      final elig = BloodMatchingService.calculateEligibility(
                        lastDonationDate: donor.lastDonationDate,
                        gender: donor.gender,
                      );
                      final dist = _referenceHospital == null
                          ? 0.0
                          : BloodMatchingService.calculateDistanceKm(
                              _referenceHospital!.latitude,
                              _referenceHospital!.longitude,
                              donor.latitude,
                              donor.longitude,
                            );

                      return Card(
                        color: isMe ? AppTheme.softRose : Colors.white,
                        margin: const EdgeInsets.only(bottom: 10),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              BloodTypeBadge(
                                bloodType: donor.bloodType,
                                size: 48,
                                highlighted: elig.isEligible,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isMe
                                          ? '${donor.fullName} (حسابي)'
                                          : donor.fullName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                      ),
                                    ),
                                    Text(
                                      '${donor.neighborhood} • يبعد $dist كم • ${donor.phone}',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: Colors.black54,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    if (elig.isEligible)
                                      const Text(
                                        '✓ مؤهل للتبرع الآن',
                                        style: TextStyle(
                                          color: AppTheme.successGreen,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12.5,
                                        ),
                                      )
                                    else
                                      Text(
                                        '⏳ متبقي ${elig.daysRemaining} يوماً (متاح في ${DateFormat('yyyy-MM-dd').format(elig.nextEligibleDate!)})',
                                        style: const TextStyle(
                                          color: AppTheme.warningAmber,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 12,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              if (isAdmin && elig.isEligible)
                                IconButton(
                                  tooltip: 'توثيق تبرع جديد (صلاحية الإدارة)',
                                  onPressed: () => _recordQuickDonation(donor),
                                  icon: const Icon(
                                    Icons.volunteer_activism,
                                    color: AppTheme.primaryRed,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              onPressed: _openAddDonor,
              icon: const Icon(Icons.person_add_alt_1),
              label: const Text('متبرع جديد'),
            )
          : null,
    );
  }
}
