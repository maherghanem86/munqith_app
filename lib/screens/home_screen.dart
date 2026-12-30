import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../database/database_helper.dart';
import '../models/app_user.dart';
import '../models/blood_request.dart';
import '../models/donor.dart';
import '../models/hospital.dart';
import '../services/blood_matching_service.dart';
import '../theme/app_theme.dart';
import '../widgets/blood_type_badge.dart';
import 'create_request_screen.dart';

class HomeScreen extends StatefulWidget {
  final AppUser currentUser;
  final VoidCallback onDataChanged;
  final VoidCallback onLogout;

  const HomeScreen({
    super.key,
    required this.currentUser,
    required this.onDataChanged,
    required this.onLogout,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, int> _stats = {};
  List<BloodRequest> _requests = [];
  List<Donor> _donors = [];
  String _filterUrgency = 'all';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final stats = await DatabaseHelper.instance.getDashboardStats();
    final requests = await DatabaseHelper.instance.getBloodRequests();
    final donors = await DatabaseHelper.instance.getDonors();
    if (!mounted) return;
    setState(() {
      _stats = stats;
      _requests = requests;
      _donors = donors;
      _loading = false;
    });
  }

  Future<void> _openCreateRequest() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const CreateRequestScreen()),
    );
    if (created == true) {
      await _loadData();
      widget.onDataChanged();
    }
  }

  void _showMatchedDonorsSheet(BloodRequest req) {
    final isAdmin = widget.currentUser.isAdmin;
    final hospital = Hospital(
      id: req.hospitalId,
      name: req.hospitalName ?? 'مشفى',
      neighborhood: req.hospitalNeighborhood ?? 'دمشق',
      phone: '',
      latitude: req.hospitalLat ?? 33.5138,
      longitude: req.hospitalLng ?? 36.2633,
    );

    final matched = BloodMatchingService.findMatchingDonors(
      allDonors: _donors,
      hospital: hospital,
      recipientBloodType: req.bloodType,
      maxRadiusKm: 20.0,
      onlyEligible: true,
    );

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        maxChildSize: 0.9,
        builder: (_, scrollController) => Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  BloodTypeBadge(bloodType: req.bloodType, size: 44),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'المتبرعون المطابقون (${matched.length})',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '${req.hospitalName} • ${req.patientName}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (isAdmin && req.status == 'open')
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await DatabaseHelper.instance
                          .updateRequestStatus(req.id!, 'fulfilled');
                      if (ctx.mounted) Navigator.of(ctx).pop();
                      await _loadData();
                      widget.onDataChanged();
                    },
                    icon: const Icon(Icons.check_circle,
                        color: AppTheme.successGreen),
                    label: const Text('تأكيد تأمين الوحدات وإغلاق الطلب (صلاحية الإدارة)'),
                  ),
                )
              else if (!isAdmin)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.softRose,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'رقم التواصل مع الحالة: ${req.contactPhone} • توثيق التبرع وإغلاق الطلب يتم عبر حساب المشفى/الأدمن.',
                    style: const TextStyle(fontSize: 12, color: AppTheme.darkRed),
                  ),
                ),
              const Divider(height: 20),
              Expanded(
                child: matched.isEmpty
                    ? const Center(
                        child: Text(
                          'لا يوجد متبرعون مؤهلون حالياً ضمن نطاق 20 كم.',
                          style: TextStyle(color: Colors.black54),
                        ),
                      )
                    : ListView.builder(
                        controller: scrollController,
                        itemCount: matched.length,
                        itemBuilder: (_, idx) {
                          final m = matched[idx];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: BloodTypeBadge(
                                bloodType: m.donor.bloodType,
                                size: 40,
                                highlighted:
                                    m.donor.bloodType == req.bloodType,
                              ),
                              title: Text(
                                m.donor.fullName,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold),
                              ),
                              subtitle: Text(
                                '${m.donor.neighborhood} • يبعد ${m.distanceKm} كم\nهاتف: ${m.donor.phone}',
                              ),
                              isThreeLine: true,
                              trailing: isAdmin
                                  ? FilledButton(
                                      onPressed: () async {
                                        await DatabaseHelper.instance
                                            .recordDonation(
                                          donorId: m.donor.id!,
                                          hospitalId: req.hospitalId,
                                          requestId: req.id,
                                          notes:
                                              'تبرع لحالة ${req.patientName} في ${req.hospitalName}',
                                        );
                                        if (ctx.mounted) {
                                          Navigator.of(ctx).pop();
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'تم توثيق تبرع ${m.donor.fullName} وتحديث عدّاد الأهلية تلقائياً',
                                              ),
                                            ),
                                          );
                                        }
                                        await _loadData();
                                        widget.onDataChanged();
                                      },
                                      style: FilledButton.styleFrom(
                                        backgroundColor: AppTheme.successGreen,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 10),
                                      ),
                                      child: const Text('توثيق تبرع'),
                                    )
                                  : const Chip(
                                      label: Text('مؤهل',
                                          style: TextStyle(fontSize: 11)),
                                    ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _urgencyColor(String urgency) {
    switch (urgency) {
      case 'critical':
        return AppTheme.primaryRed;
      case 'urgent':
        return AppTheme.warningAmber;
      default:
        return Colors.blueGrey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = widget.currentUser.isAdmin;
    final filtered = _requests.where((r) {
      if (_filterUrgency == 'all') return true;
      return r.urgency == _filterUrgency;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(isAdmin ? 'مُنقذ • لوحة الإدارة والمشفى' : 'مُنقذ • الطوارئ'),
        actions: [
          IconButton(
            tooltip: 'تحديث البيانات',
            onPressed: _loadData,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'تسجيل الخروج',
            onPressed: widget.onLogout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: ListView(
                padding: const EdgeInsets.all(14),
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppTheme.primaryRed, AppTheme.darkRed],
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                      ),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'مرحباً، ${widget.currentUser.fullName}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0x33FFFFFF),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                isAdmin ? 'حساب أدمن / مشفى' : 'حساب متبرع',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'شبكة الإنقاذ السريع للتبرع بالدم في مدينة دمشق',
                          style:
                              TextStyle(color: Color(0xE6FFFFFF), fontSize: 13),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            _StatPill(
                              label: 'حالات حرجة',
                              value: '${_stats['criticalRequests'] ?? 0}',
                            ),
                            const SizedBox(width: 8),
                            _StatPill(
                              label: 'متبرع مؤهل',
                              value: '${_stats['eligibleDonors'] ?? 0}',
                            ),
                            const SizedBox(width: 8),
                            _StatPill(
                              label: 'تبرعات موثّقة',
                              value: '${_stats['totalDonations'] ?? 0}',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _FilterChipItem(
                          label: 'الكل (${_requests.length})',
                          selected: _filterUrgency == 'all',
                          onTap: () => setState(() => _filterUrgency = 'all'),
                        ),
                        const SizedBox(width: 8),
                        _FilterChipItem(
                          label: 'حرج جداً',
                          selected: _filterUrgency == 'critical',
                          onTap: () =>
                              setState(() => _filterUrgency = 'critical'),
                        ),
                        const SizedBox(width: 8),
                        _FilterChipItem(
                          label: 'عاجل',
                          selected: _filterUrgency == 'urgent',
                          onTap: () =>
                              setState(() => _filterUrgency = 'urgent'),
                        ),
                        const SizedBox(width: 8),
                        _FilterChipItem(
                          label: 'عادي',
                          selected: _filterUrgency == 'normal',
                          onTap: () =>
                              setState(() => _filterUrgency = 'normal'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'نداءات التبرع بالدم النشطة',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  if (filtered.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(
                          child: Text('لا توجد طلبات ضمن هذا التصنيف حالياً'),
                        ),
                      ),
                    )
                  else
                    ...filtered.map((req) {
                      final isFulfilled = req.status == 'fulfilled';
                      final uColor = isFulfilled
                          ? AppTheme.successGreen
                          : _urgencyColor(req.urgency);
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => _showMatchedDonorsSheet(req),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                BloodTypeBadge(
                                  bloodType: req.bloodType,
                                  size: 52,
                                  highlighted: !isFulfilled,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: uColor.withAlpha(30),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              isFulfilled
                                                  ? 'تم التأمين'
                                                  : BloodMatchingService
                                                      .urgencyLabel(
                                                          req.urgency),
                                              style: TextStyle(
                                                color: uColor,
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                          const Spacer(),
                                          Text(
                                            DateFormat('HH:mm')
                                                .format(req.createdAt),
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: Colors.black45,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        req.hospitalName ?? 'مشفى',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                        ),
                                      ),
                                      Text(
                                        'المريض: ${req.patientName} • المطلوب: ${req.unitsNeeded} وحدة',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: Colors.black87,
                                        ),
                                      ),
                                      if (req.notes.isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          req.notes,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.black54,
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.location_on_outlined,
                                            size: 14,
                                            color: Colors.black54,
                                          ),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: Text(
                                              req.hospitalNeighborhood ?? 'دمشق',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: Colors.black54,
                                              ),
                                            ),
                                          ),
                                          Text(
                                            isAdmin
                                                ? 'إدارة وتوثيق ←'
                                                : 'عرض المطابقين ←',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppTheme.primaryRed,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  const SizedBox(height: 70),
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreateRequest,
        icon: const Icon(Icons.emergency_share),
        label: const Text('نداء استغاثة'),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final String label;
  final String value;

  const _StatPill({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: const Color(0x26FFFFFF),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(color: Color(0xE6FFFFFF), fontSize: 11.5),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterChipItem extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChipItem({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          color: selected ? Colors.white : Colors.black87,
          fontWeight: selected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      selected: selected,
      selectedColor: AppTheme.primaryRed,
      onSelected: (_) => onTap(),
    );
  }
}
