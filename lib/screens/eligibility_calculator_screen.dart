import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/blood_matching_service.dart';
import '../theme/app_theme.dart';

class EligibilityCalculatorScreen extends StatefulWidget {
  const EligibilityCalculatorScreen({super.key});

  @override
  State<EligibilityCalculatorScreen> createState() =>
      _EligibilityCalculatorScreenState();
}

class _EligibilityCalculatorScreenState
    extends State<EligibilityCalculatorScreen> {
  String _gender = 'male';
  DonationProtocol _protocol = DonationProtocol.localProtocol;
  DateTime _lastDonationDate =
      DateTime.now().subtract(const Duration(days: 45));

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _lastDonationDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _lastDonationDate = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = BloodMatchingService.calculateEligibility(
      lastDonationDate: _lastDonationDate,
      gender: _gender,
      protocol: _protocol,
    );

    final statusColor =
        result.isEligible ? AppTheme.successGreen : AppTheme.warningAmber;

    return Scaffold(
      appBar: AppBar(title: const Text('حاسبة موعد التبرع القادم')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'إعدادات البروتوكول الطبي',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<DonationProtocol>(
                    segments: const [
                      ButtonSegment(
                        value: DonationProtocol.localProtocol,
                        label: Text('المعيار المحلي (90/120 يوم)'),
                      ),
                      ButtonSegment(
                        value: DonationProtocol.whoStandard,
                        label: Text('معيار WHO (56 يوم)'),
                      ),
                    ],
                    selected: {_protocol},
                    onSelectionChanged: (set) =>
                        setState(() => _protocol = set.first),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const Text(
                        'الجنس:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(width: 12),
                      ChoiceChip(
                        label: const Text('ذكر'),
                        selected: _gender == 'male',
                        onSelected: (_) => setState(() => _gender = 'male'),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('أنثى'),
                        selected: _gender == 'female',
                        onSelected: (_) => setState(() => _gender = 'female'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.event, color: AppTheme.primaryRed),
                    title: const Text('تاريخ آخر تبرع بالدم'),
                    subtitle: Text(
                      DateFormat('yyyy-MM-dd').format(_lastDonationDate),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    trailing: FilledButton.tonal(
                      onPressed: _pickDate,
                      child: const Text('تغيير التاريخ'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          // بطاقة النتيجة
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  SizedBox(
                    width: 120,
                    height: 120,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CircularProgressIndicator(
                          value: result.progress,
                          strokeWidth: 10,
                          backgroundColor: const Color(0xFFEEEEEE),
                          color: statusColor,
                        ),
                        Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                result.isEligible
                                    ? 'جاهز'
                                    : '${result.daysRemaining}',
                                style: TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.bold,
                                  color: statusColor,
                                ),
                              ),
                              if (!result.isEligible)
                                const Text(
                                  'يوماً متبقياً',
                                  style: TextStyle(fontSize: 12),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    result.isEligible
                        ? 'أنت مؤهل طبياً للتبرع بالدم الآن'
                        : 'لا يمكنك التبرع حالياً (ضمن فترة التعافي)',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: statusColor,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'المدة المطلوبة بين تبرعين: ${result.requiredWaitDays} يوماً • انقضى منها ${result.daysElapsed} يوماً',
                    style: const TextStyle(color: Colors.black54),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  if (result.nextEligibleDate != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.softRose,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'تاريخ التبرع المسموح القادم: ${DateFormat('yyyy-MM-dd').format(result.nextEligibleDate!)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppTheme.darkRed,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'شروط الأهلية العامة للتبرع بالدم',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 8),
                  Text('• العمر بين 18 و 65 عاماً.'),
                  Text('• الوزن لا يقل عن 50 كغ.'),
                  Text('• نسبة الهيموغلوبين ضمن الحد الطبيعي.'),
                  Text('• التمتع بصحة جيدة والخلو من الأمراض المعدية.'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
