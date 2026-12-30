import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../database/database_helper.dart';
import '../models/donor.dart';
import '../services/blood_matching_service.dart';
import '../theme/app_theme.dart';

class AddDonorScreen extends StatefulWidget {
  const AddDonorScreen({super.key});

  @override
  State<AddDonorScreen> createState() => _AddDonorScreenState();
}

class _AddDonorScreenState extends State<AddDonorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();

  String _bloodType = 'O+';
  String _gender = 'male';
  DateTime? _lastDonationDate;

  // أحياء دمشق مع إحداثيات GPS حقيقية لتسهيل التسجيل
  static const Map<String, List<double>> _damascusNeighborhoods = {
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

  String _selectedNeighborhood = 'المزة';

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _lastDonationDate ??
          DateTime.now().subtract(const Duration(days: 100)),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _lastDonationDate = picked);
    }
  }

  Future<void> _saveDonor() async {
    if (!_formKey.currentState!.validate()) return;
    final coords = _damascusNeighborhoods[_selectedNeighborhood]!;
    final donor = Donor(
      fullName: _nameController.text.trim(),
      bloodType: _bloodType,
      gender: _gender,
      phone: _phoneController.text.trim(),
      neighborhood: _selectedNeighborhood,
      latitude: coords[0],
      longitude: coords[1],
      lastDonationDate: _lastDonationDate,
      isAvailable: true,
      totalDonations: _lastDonationDate != null ? 1 : 0,
    );

    await DatabaseHelper.instance.insertDonor(donor);
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final dateLabel = _lastDonationDate == null
        ? 'لم أتبرع من قبل (مؤهل فوراً)'
        : DateFormat('yyyy-MM-dd').format(_lastDonationDate!);

    return Scaffold(
      appBar: AppBar(title: const Text('تسجيل متبرع جديد')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'الاسم الكامل',
                prefixIcon: Icon(Icons.person_outline),
              ),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'يرجى إدخال الاسم' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'رقم الموبايل',
                hintText: '09XXXXXXXX',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
              validator: (v) =>
                  v == null || v.trim().length < 7 ? 'أدخل رقم هاتف صحيحاً' : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _bloodType,
                    decoration:
                        const InputDecoration(labelText: 'الزمرة الدموية'),
                    items: BloodMatchingService.allBloodTypes
                        .map(
                          (b) => DropdownMenuItem(
                            value: b,
                            child: Text(b),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _bloodType = v);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _gender,
                    decoration: const InputDecoration(labelText: 'الجنس'),
                    items: const [
                      DropdownMenuItem(value: 'male', child: Text('ذكر')),
                      DropdownMenuItem(value: 'female', child: Text('أنثى')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _gender = v);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _selectedNeighborhood,
              decoration: const InputDecoration(
                labelText: 'المنطقة السكنية في دمشق',
                prefixIcon: Icon(Icons.location_on_outlined),
              ),
              items: _damascusNeighborhoods.keys
                  .map(
                    (n) => DropdownMenuItem(value: n, child: Text(n)),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _selectedNeighborhood = v);
              },
            ),
            const SizedBox(height: 14),
            Card(
              child: ListTile(
                leading: const Icon(Icons.calendar_today,
                    color: AppTheme.primaryRed),
                title: const Text('تاريخ آخر تبرع بالدم'),
                subtitle: Text(dateLabel),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_lastDonationDate != null)
                      IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () =>
                            setState(() => _lastDonationDate = null),
                      ),
                    TextButton(
                      onPressed: _pickDate,
                      child: const Text('تحديد'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),
            SizedBox(
              height: 50,
              child: FilledButton.icon(
                onPressed: _saveDonor,
                icon: const Icon(Icons.check_circle_outline),
                label: const Text(
                  'حفظ بيانات المتبرع',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
