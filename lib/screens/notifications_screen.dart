import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../database/database_helper.dart';
import '../models/app_notification.dart';
import '../models/app_user.dart';
import '../theme/app_theme.dart';
import '../widgets/blood_type_badge.dart';

class NotificationsScreen extends StatefulWidget {
  final AppUser currentUser;
  final VoidCallback onDataChanged;

  const NotificationsScreen({
    super.key,
    required this.currentUser,
    required this.onDataChanged,
  });

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<AppNotification> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final donorFilter =
        widget.currentUser.isAdmin ? null : widget.currentUser.donorId;
    final list =
        await DatabaseHelper.instance.getNotifications(donorId: donorFilter);
    if (!mounted) return;
    setState(() {
      _items = list;
      _loading = false;
    });
  }

  Future<void> _markAllRead() async {
    final donorFilter =
        widget.currentUser.isAdmin ? null : widget.currentUser.donorId;
    await DatabaseHelper.instance.markAllNotificationsRead(donorId: donorFilter);
    await _load();
    widget.onDataChanged();
  }

  Future<void> _respond(AppNotification item, String status) async {
    await DatabaseHelper.instance.respondToNotification(
      notificationId: item.id!,
      status: status,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          status == 'accepted'
              ? 'شكراً لتلبيتك النداء! تم إبلاغ المشفى باستعداد ${item.donorName}.'
              : 'تم تسجيل الاعتذار عن هذا النداء.',
        ),
      ),
    );
    await _load();
    widget.onDataChanged();
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = widget.currentUser.isAdmin;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isAdmin ? 'سجل الإشعارات المرسلة' : 'إشعاراتي الفورية',
        ),
        actions: [
          IconButton(
            tooltip: 'تحديد الكل كمقروء',
            onPressed: _markAllRead,
            icon: const Icon(Icons.done_all),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
              ? const Center(child: Text('لا توجد إشعارات حالياً'))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(14),
                    itemCount: _items.length,
                    itemBuilder: (_, idx) {
                      final n = _items[idx];
                      final isPending = n.responseStatus == 'pending';
                      final isAccepted = n.responseStatus == 'accepted';

                      return Card(
                        color: n.isRead ? Colors.white : AppTheme.softRose,
                        margin: const EdgeInsets.only(bottom: 10),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  BloodTypeBadge(
                                    bloodType: n.donorBloodType ?? 'O+',
                                    size: 40,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          n.title,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14.5,
                                          ),
                                        ),
                                        Text(
                                          'موجّه إلى: ${n.donorName ?? 'متبرع'} • ${DateFormat('HH:mm').format(n.createdAt)}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.black54,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (!n.isRead)
                                    const Icon(
                                      Icons.circle,
                                      size: 10,
                                      color: AppTheme.primaryRed,
                                    ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(n.body,
                                  style: const TextStyle(fontSize: 13.5)),
                              const SizedBox(height: 10),
                              if (isPending && !isAdmin)
                                Row(
                                  children: [
                                    Expanded(
                                      child: FilledButton.icon(
                                        onPressed: () =>
                                            _respond(n, 'accepted'),
                                        style: FilledButton.styleFrom(
                                          backgroundColor:
                                              AppTheme.successGreen,
                                        ),
                                        icon: const Icon(Icons.check, size: 18),
                                        label: const Text('سأتبرع الآن'),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: () =>
                                            _respond(n, 'declined'),
                                        child: const Text('أعتذر حالياً'),
                                      ),
                                    ),
                                  ],
                                )
                              else if (isPending && isAdmin)
                                const Text(
                                  '⏳ بانتظار استجابة المتبرع',
                                  style: TextStyle(
                                    color: AppTheme.warningAmber,
                                    fontWeight: FontWeight.w600,
                                  ),
                                )
                              else
                                Text(
                                  isAccepted
                                      ? '✓ تم تأكيد الاستجابة للتبرع'
                                      : '✗ تم الاعتذار عن الطلب',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: isAccepted
                                        ? AppTheme.successGreen
                                        : Colors.black45,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
