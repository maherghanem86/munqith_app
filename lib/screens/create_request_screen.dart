import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/blood_request.dart';
import '../models/hospital.dart';
import '../services/blood_matching_service.dart';
import '../theme/app_theme.dart';
import '../widgets/blood_type_badge.dart';

class CreateRequestScreen extends StatefulWidget {
  const CreateRequestScreen({super.key});

  @override
  State<CreateRequestScreen> createState() => _CreateRequestScreenState();
}

class _CreateRequestScreenState extends State<CreateRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _patientController = TextEditingController();
  final _phoneController = TextEditingController();
  final _notesController = TextEditingController();

  String _selectedBloodType = 'O-';
  String _selectedUrgency = 'critical';
  int _unitsNeeded = 1;
  double _searchRadiusKm = 15.0;
  List<Hospital> _hospitals = [];
  Hospital? _selectedHospital;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadHospitals();
  }

  Future<void> _loadHospitals() async {
    final list = await DatabaseHelper.instance.getHospitals();
    if (!mounted) return;
    setState(() {
      _hospitals = list;
      if (list.isNotEmpty) _selectedHospital = list.first;
    });
  }

  @override
  void dispose() {
    _patientController.dispose();
    _phoneController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _selectedHospital == null) return;
    setState(() => _isSaving = true);

    final request = BloodRequest(
      patientName: _patientController.text.trim(),
      bloodType: _selectedBloodType,
      unitsNeeded: _unitsNeeded,
      urgency: _selectedUrgency,
      hospitalId: _selectedHospital!.id!,
      contactPhone: _phoneController.text.trim(),
      notes: _notesController.text.trim(),
      createdAt: DateTime.now(),
    );

    final matched = await DatabaseHelper.instance.createBloodRequestAndNotify(
      request: request,
      radiusKm: _searchRadiusKm,
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.notifications_active, color: AppTheme.primaryRed),
            SizedBox(width: 8),
            Expanded(child: Text('تم إرسال نداء الاستغاثة')),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                matched.isEmpty
                    ? 'تم حفظ الطلب، لكن لا يوجد متبرعون مؤهلون حالياً ضمن نطاق ${_searchRadiusKm.toInt()} كم.'
                    : 'تم إرسال إشعارات فورية إلى ${matched.length} متبرع مطابق ومؤهل جغرافياً:',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              if (matched.isNotEmpty)
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 220),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: matched.length,
                    separatorBuilder: (_, __) => const Divider(height: 10),
                    itemBuilder: (_, index) {
                      final m = matched[index];
                      return Row(
                        children: [
                          BloodTypeBadge(
                            bloodType: m.donor.bloodType,
                            size: 36,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  m.donor.fullName,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  '${m.donor.neighborhood} • ${m.distanceKm} كم',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.black54,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('حسناً'),
          ),
        ],
      ),
    );

    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final compatibleList =
        BloodMatchingService.getCompatibleDonorTypes(_selectedBloodType);

    return Scaffold(
      appBar: AppBar(title: const Text('إطلاق نداء استغاثة جديد')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'الزمرة الدموية المطلوبة',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: BloodMatchingService.allBloodTypes.map((type) {
                final selected = type == _selectedBloodType;
                return ChoiceChip(
                  label: Text(
                    type,
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: selected ? Colors.white : Colors.black87,
                    ),
                  ),
                  selected: selected,
                  selectedColor: AppTheme.primaryRed,
                  onSelected: (_) => setState(() => _selectedBloodType = type),
                );
              }).toList(),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.softRose,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'الزمر المتوافقة طبياً للتبرع: ${compatibleList.join(' ، ')}',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppTheme.darkRed,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _patientController,
              decoration: const InputDecoration(
                labelText: 'اسم المريض أو الحالة',
                prefixIcon: Icon(Icons.person_outline),
              ),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'يرجى إدخال اسم المريض' : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<Hospital>(
              value: _selectedHospital,
              decoration: const InputDecoration(
                labelText: 'المشفى (دمشق)',
                prefixIcon: Icon(Icons.local_hospital_outlined),
              ),
              items: _hospitals
                  .map(
                    (h) => DropdownMenuItem(
                      value: h,
                      child: Text('${h.name} - ${h.neighborhood}'),
                    ),
                  )
                  .toList(),
              onChanged: (v) => setState(() => _selectedHospital = v),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _selectedUrgency,
                    decoration: const InputDecoration(
                      labelText: 'درجة الاستعجال',
                    ),
                    items: const [
                      DropdownMenuItem(
                          value: 'critical', child: Text('حالة حرجة جداً')),
                      DropdownMenuItem(value: 'urgent', child: Text('عاجل')),
                      DropdownMenuItem(value: 'normal', child: Text('عادي')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _selectedUrgency = v);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    value: _unitsNeeded,
                    decoration: const InputDecoration(
                      labelText: 'عدد الوحدات',
                    ),
                    items: [1, 2, 3, 4, 5]
                        .map(
                          (u) => DropdownMenuItem(
                            value: u,
                            child: Text('$u وحدة'),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _unitsNeeded = v);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'رقم التواصل المرافق',
                hintText: '09XXXXXXXX',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
              validator: (v) =>
                  v == null || v.trim().length < 7 ? 'أدخل رقم هاتف صحيحاً' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notesController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'ملاحظات طبية إضافية (القسم / الغرفة)',
                prefixIcon: Icon(Icons.notes_outlined),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'نطاق البحث الجغرافي عن المتبرعين: ${_searchRadiusKm.toInt()} كم',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            Slider(
              value: _searchRadiusKm,
              min: 3,
              max: 25,
              divisions: 22,
              label: '${_searchRadiusKm.toInt()} كم',
              activeColor: AppTheme.primaryRed,
              onChanged: (v) => setState(() => _searchRadiusKm = v),
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: _isSaving ? null : _submit,
                icon: const Icon(Icons.campaign_rounded),
                label: Text(
                  _isSaving
                      ? 'جارٍ مطابقة المتبرعين...'
                      : 'نشر الطلب وإرسال إشعارات فورية',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
