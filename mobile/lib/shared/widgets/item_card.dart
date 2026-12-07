import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/item_model.dart';
import 'status_badge.dart';

/// Kartu barang temuan — digunakan di feed beranda dan halaman cari (2-column grid)
class ItemCard extends StatelessWidget {
  final ItemModel item;
  final VoidCallback? onTap;
  final VoidCallback? onClaim;

  const ItemCard({
    super.key,
    required this.item,
    this.onTap,
    this.onClaim,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        clipBehavior: Clip.hardEdge,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image area
            AspectRatio(
              aspectRatio: 4 / 3,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Placeholder or image
                  _buildImage(),
                  // Status badge top-right
                  Positioned(
                    top: 8,
                    right: 8,
                    child:
                        StatusBadge.fromString(item.statusLaporan, small: true),
                  ),
                  // Storage label bottom-left
                  if (item.storageLabel != null)
                    Positioned(
                      bottom: 8,
                      left: 8,
                      child: StorageBadge(label: item.storageLabel!),
                    ),
                ],
              ),
            ),
            // Content area
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.namaBarang,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.onSurface,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 13,
                        color: AppTheme.primary,
                      ),
                      const SizedBox(width: 2),
                      Expanded(
                        child: Text(
                          item.namaLokasi,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppTheme.onSurfaceVariant,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      const Icon(
                        Icons.schedule_outlined,
                        size: 13,
                        color: AppTheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        item.relativeTime,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Tampilkan klaim hanya jika ada ID pencocokan valid dari server.
                  if (onClaim != null)
                    SizedBox(
                      width: double.infinity,
                      child: TextButton(
                        onPressed: onClaim,
                        style: TextButton.styleFrom(
                          backgroundColor: AppTheme.surfaceContainer,
                          foregroundColor: AppTheme.primary,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          minimumSize: const Size(0, 34),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text(
                          'Klaim Barang',
                          style: TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w600),
                        ),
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

  Widget _buildImage() {
    if (item.fotoUrl != null && item.fotoUrl!.isNotEmpty) {
      return Image.network(
        item.fotoUrl!,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _buildPlaceholder(),
      );
    }
    return _buildPlaceholder();
  }

  Widget _buildPlaceholder() {
    // Icon based on category
    IconData icon;
    final cat = item.kategori.toLowerCase();
    if (cat.contains('elektronik') || cat.contains('laptop')) {
      icon = Icons.laptop_mac_outlined;
    } else if (cat.contains('dompet') || cat.contains('tas')) {
      icon = Icons.wallet_outlined;
    } else if (cat.contains('kunci')) {
      icon = Icons.vpn_key_outlined;
    } else if (cat.contains('ktm') || cat.contains('dokumen')) {
      icon = Icons.badge_outlined;
    } else if (cat.contains('aksesori') || cat.contains('helm')) {
      icon = Icons.watch_outlined;
    } else if (cat.contains('tulis')) {
      icon = Icons.edit_note_outlined;
    } else {
      icon = Icons.inventory_2_outlined;
    }

    return Container(
      color: AppTheme.surfaceContainer,
      child: Center(
        child: Icon(icon, size: 40, color: AppTheme.outline),
      ),
    );
  }
}
