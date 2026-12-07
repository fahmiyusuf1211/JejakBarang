import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../data/notification_api_service.dart';

/// Halaman Notifikasi — menampilkan riwayat notifikasi sistem
class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  List<dynamic> _notifs = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchNotifications();
  }

  Future<void> _fetchNotifications() async {
    setState(() => _isLoading = true);
    try {
      final notifs = await NotificationApiService.getNotifications();
      if (mounted) {
        setState(() {
          _notifs = notifs;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memuat notifikasi: ${e.toString()}'), backgroundColor: AppTheme.error),
        );
      }
    }
  }

  int get _unreadCount => _notifs.where((n) => n['status_dibaca'] == 0).length;

  Future<void> _markAllRead() async {
    for (var n in _notifs) {
      if (n['status_dibaca'] == 0) {
        await _markAsRead(_notifs.indexOf(n), n['id_notifikasi']);
      }
    }
  }

  Future<void> _markAsRead(int index, int idNotifikasi) async {
    if (_notifs[index]['status_dibaca'] == 1) return;

    try {
      await NotificationApiService.markAsRead(idNotifikasi);
      setState(() {
        _notifs[index]['status_dibaca'] = 1;
      });
    } catch (e) {
      // Abaikan error sunyi
    }
  }

  IconData _getIconData(String jenis) {
    switch (jenis) {
      case 'Pencocokan':
        return Icons.compare_arrows_outlined;
      case 'Klaim':
        return Icons.verified_user_outlined;
      default:
        return Icons.notifications_none_outlined;
    }
  }

  Color _getIconColor(String jenis) {
    if (jenis == 'Pencocokan') return AppTheme.primary;
    if (jenis == 'Klaim') return AppTheme.secondary;
    return AppTheme.onSurfaceVariant;
  }

  Color _getIconBg(String jenis) {
    if (jenis == 'Pencocokan') return AppTheme.surfaceContainerHigh;
    if (jenis == 'Klaim') return AppTheme.statusFoundBg;
    return AppTheme.surfaceContainerLow;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        titleSpacing: 16,
        title: Row(
          children: [
            const Text('Notifikasi',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            if (_unreadCount > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.error,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$_unreadCount',
                  style: const TextStyle(
                      fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
                ),
              ),
            ],
          ],
        ),
        actions: [
          if (_unreadCount > 0)
            TextButton(
              onPressed: _markAllRead,
              child: const Text('Tandai semua dibaca',
                  style: TextStyle(fontSize: 12)),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: _notifs.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.notifications_none_outlined,
                      size: 64, color: AppTheme.outline),
                  const SizedBox(height: 12),
                  const Text('Belum ada notifikasi',
                      style: TextStyle(
                          fontSize: 14, color: AppTheme.onSurfaceVariant)),
                ],
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: _notifs.length,
              separatorBuilder: (_, __) => const Divider(
                  height: 1, indent: 72, endIndent: 16),
              itemBuilder: (context, index) {
                final notif = _notifs[index];
                return _NotifTile(
                  notif: notif,
                  icon: _getIconData(notif['jenis_notifikasi']),
                  iconColor: _getIconColor(notif['jenis_notifikasi']),
                  iconBg: _getIconBg(notif['jenis_notifikasi']),
                  onTap: () => _markAsRead(index, notif['id_notifikasi']),
                );
              },
            ),
    );
  }
}

class _NotifTile extends StatelessWidget {
  final dynamic notif;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final VoidCallback onTap;

  const _NotifTile({
    required this.notif,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDibaca = notif['status_dibaca'] == 1;
    
    return InkWell(
      onTap: onTap,
      child: Container(
        color: isDibaca ? Colors.transparent : AppTheme.primary.withOpacity(0.03),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: iconBg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 22, color: iconColor),
                ),
                if (!isDibaca)
                  Positioned(
                    top: 0,
                    right: 0,
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: AppTheme.error,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        notif['jenis_notifikasi'],
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: isDibaca ? FontWeight.w600 : FontWeight.w700,
                          color: isDibaca ? AppTheme.onSurface : AppTheme.primary,
                        ),
                      ),
                      Text(
                        _timeAgo(DateTime.parse(notif['waktu_kirim'])),
                        style: TextStyle(
                          fontSize: 11,
                          color: isDibaca ? AppTheme.onSurfaceVariant : AppTheme.primary,
                          fontWeight: isDibaca ? FontWeight.w500 : FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    notif['pesan_notifikasi'],
                    style: TextStyle(
                      fontSize: 13,
                      color: isDibaca ? AppTheme.onSurfaceVariant : AppTheme.onSurface,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _timeAgo(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inDays > 0) return '${diff.inDays}h lalu';
    if (diff.inHours > 0) return '${diff.inHours}j lalu';
    if (diff.inMinutes > 0) return '${diff.inMinutes}m lalu';
    return 'Baru saja';
  }
}
