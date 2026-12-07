import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

enum ItemStatus { ditemukan, hilang, terverifikasi, cocok, diklaim, diterima, ditolak, selesai, menunggu }

/// Badge status barang (Ditemukan/Hilang/Selesai/Menunggu)
class StatusBadge extends StatelessWidget {
  final ItemStatus status;
  final bool small;

  const StatusBadge({super.key, required this.status, this.small = false});

  factory StatusBadge.fromString(String statusStr, {bool small = false}) {
    final status = statusStr.toLowerCase();
    final itemStatus = status.contains('ditolak')
        ? ItemStatus.ditolak
        : status.contains('selesai') || status.contains('dikembalikan')
            ? ItemStatus.selesai
            : status.contains('diterima')
                ? ItemStatus.diterima
                : status.contains('sedang diklaim')
                    ? ItemStatus.diklaim
                    : status.contains('cocok')
                        ? ItemStatus.cocok
                        : status.contains('terverifikasi')
                            ? ItemStatus.terverifikasi
                            : status.contains('ditemukan')
                                ? ItemStatus.ditemukan
                                : status.contains('hilang')
                                    ? ItemStatus.hilang
                                    : ItemStatus.menunggu;
    return StatusBadge(status: itemStatus, small: small);
  }

  @override
  Widget build(BuildContext context) {
    final config = _getConfig();
    final fontSize = small ? 10.0 : 11.0;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: small ? 6 : 8,
        vertical: small ? 2 : 3,
      ),
      decoration: BoxDecoration(
        color: config.backgroundColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: config.borderColor, width: 0.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: config.dotColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            config.label,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w600,
              color: config.textColor,
            ),
          ),
        ],
      ),
    );
  }

  _BadgeConfig _getConfig() {
    switch (status) {
      case ItemStatus.ditemukan:
        return _BadgeConfig(
          label: 'Ditemukan',
          backgroundColor: AppTheme.statusFoundBg,
          borderColor: const Color(0xFFD1FAE5),
          dotColor: AppTheme.statusFound,
          textColor: AppTheme.statusFound,
        );
      case ItemStatus.terverifikasi:
        return _BadgeConfig(
          label: 'Terverifikasi',
          backgroundColor: AppTheme.surfaceContainer,
          borderColor: AppTheme.outline.withOpacity(0.4),
          dotColor: AppTheme.primary,
          textColor: AppTheme.primary,
        );
      case ItemStatus.cocok:
        return _BadgeConfig(
          label: 'Cocok',
          backgroundColor: AppTheme.surfaceContainer,
          borderColor: AppTheme.outline.withOpacity(0.4),
          dotColor: AppTheme.primary,
          textColor: AppTheme.primary,
        );
      case ItemStatus.diklaim:
        return _BadgeConfig(
          label: 'Sedang Diklaim',
          backgroundColor: AppTheme.statusPendingBg,
          borderColor: const Color(0xFFFDE68A),
          dotColor: AppTheme.statusPending,
          textColor: AppTheme.statusPending,
        );
      case ItemStatus.diterima:
        return _BadgeConfig(
          label: 'Diterima',
          backgroundColor: AppTheme.statusFoundBg,
          borderColor: const Color(0xFFD1FAE5),
          dotColor: AppTheme.statusFound,
          textColor: AppTheme.statusFound,
        );
      case ItemStatus.ditolak:
        return _BadgeConfig(
          label: 'Ditolak',
          backgroundColor: AppTheme.statusLostBg,
          borderColor: const Color(0xFFFEE2E2),
          dotColor: AppTheme.statusLost,
          textColor: AppTheme.statusLost,
        );
      case ItemStatus.hilang:
        return _BadgeConfig(
          label: 'Hilang',
          backgroundColor: AppTheme.statusLostBg,
          borderColor: const Color(0xFFFEE2E2),
          dotColor: AppTheme.statusLost,
          textColor: AppTheme.statusLost,
        );
      case ItemStatus.selesai:
        return _BadgeConfig(
          label: 'Selesai',
          backgroundColor: AppTheme.statusResolvedBg,
          borderColor: const Color(0xFFE2E8F0),
          dotColor: AppTheme.statusResolved,
          textColor: AppTheme.statusResolved,
        );
      case ItemStatus.menunggu:
        return _BadgeConfig(
          label: 'Menunggu',
          backgroundColor: AppTheme.statusPendingBg,
          borderColor: const Color(0xFFFDE68A),
          dotColor: AppTheme.statusPending,
          textColor: AppTheme.statusPending,
        );
    }
  }
}

class _BadgeConfig {
  final String label;
  final Color backgroundColor;
  final Color borderColor;
  final Color dotColor;
  final Color textColor;

  const _BadgeConfig({
    required this.label,
    required this.backgroundColor,
    required this.borderColor,
    required this.dotColor,
    required this.textColor,
  });
}

/// Storage label pill ("Pos Satpam", "Pegang Pelapor", "Data Terverifikasi")
class StorageBadge extends StatelessWidget {
  final String label;

  const StorageBadge({super.key, required this.label});

  @override
  Widget build(BuildContext context) {
    IconData icon;
    if (label.toLowerCase().contains('satpam')) {
      icon = Icons.shield_outlined;
    } else if (label.toLowerCase().contains('verifikasi')) {
      icon = Icons.verified_user_outlined;
    } else {
      icon = Icons.person_outline;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: AppTheme.inverseSurface.withOpacity(0.8),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppTheme.inverseOnSurface),
          const SizedBox(width: 3),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: AppTheme.inverseOnSurface,
            ),
          ),
        ],
      ),
    );
  }
}
