import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/petugas_api.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/item_model.dart';
import '../../../shared/widgets/status_badge.dart';

/// Detail barang + linimasa jejak.
/// Petugas melihat panel tindakan (verifikasi/tolak dan pencocokan);
/// pengguna lain melihat tombol klaim untuk barang temuan.
class ItemDetailScreen extends StatefulWidget {
  final String itemId;

  /// Item yang diketuk dari daftar (data asli dari API). Jika null
  /// (misalnya dibuka lewat deep link), dicari dari data dummy.
  final ItemModel? item;
  const ItemDetailScreen({super.key, required this.itemId, this.item});

  @override
  State<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _TimelineEvent {
  final String status;
  final String keterangan;
  final String waktu;
  final bool done;
  const _TimelineEvent(this.status, this.keterangan, this.waktu, this.done);
}

class _ItemDetailScreenState extends State<ItemDetailScreen> {
  late final ItemModel _item;
  Map<String, dynamic>? _detail; // data terbaru dari server (status + jejak)
  bool _busy = false;

  bool get _isPetugas => AuthService.user?.isPetugas ?? false;
  String get _status => (_detail?['status_laporan'] ?? _item.statusLaporan).toString();
  String? get _fotoUrl {
    final url = (_detail?['foto_url'] ?? _item.fotoUrl)?.toString();
    return (url == null || url.isEmpty) ? null : url;
  }

  @override
  void initState() {
    super.initState();
    final allItems = DummyData.foundItems;
    _item = widget.item ??
        allItems.firstWhere(
          (i) => i.id == widget.itemId,
          orElse: () => allItems.first,
        );
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    final data = await PetugasApi.getDetail(_item.jenis, _item.id);
    if (!mounted || data == null) return;
    setState(() => _detail = data);
  }

  void _snack(String message, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? AppTheme.error : AppTheme.secondary,
      ),
    );
  }

  // ─── Aksi Petugas ──────────────────────────────────────────────────────────

  Future<String?> _mintaCatatan({
    required String judul,
    required String isi,
    required String tombol,
    Color? warna,
  }) {
    final ctrl = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(judul),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(isi),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              maxLines: 2,
              decoration: const InputDecoration(hintText: 'Catatan (opsional)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, ctrl.text),
            style: warna != null ? FilledButton.styleFrom(backgroundColor: warna) : null,
            child: Text(tombol),
          ),
        ],
      ),
    );
  }

  Future<void> _ubahStatus(String status) async {
    final diterima = status == 'Terverifikasi';
    final catatan = await _mintaCatatan(
      judul: diterima ? 'Verifikasi laporan' : 'Tolak laporan',
      isi: diterima
          ? "Verifikasi laporan '${_item.namaBarang}'?"
          : "Tolak laporan '${_item.namaBarang}'?",
      tombol: diterima ? 'Verifikasi' : 'Tolak',
      warna: diterima ? null : AppTheme.error,
    );
    if (catatan == null || !mounted) return; // dibatalkan

    setState(() => _busy = true);
    final error = await PetugasApi.ubahStatus(
      jenis: _item.jenis,
      id: _item.id,
      status: status,
      catatan: catatan,
    );
    if (!mounted) return;
    setState(() => _busy = false);

    if (error != null) {
      _snack(error, error: true);
      return;
    }
    _snack(diterima ? 'Laporan berhasil diverifikasi' : 'Laporan ditolak');
    await _loadDetail();
  }

  Future<void> _mulaiPencocokan() async {
    final pilihan = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _KandidatSheet(idPenemuan: _item.id),
    );
    if (pilihan == null || !mounted) return;

    final skor = (pilihan['skor_kemiripan'] as num?)?.toStringAsFixed(0) ?? '-';
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Setujui pencocokan'),
        content: Text(
          "Cocokkan temuan '${_item.namaBarang}' dengan laporan kehilangan "
          "'${pilihan['nama_barang']}' milik ${pilihan['pelapor'] ?? '-'} "
          "(kemiripan $skor%)?\n\nPemilik dan penemu akan menerima notifikasi.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Setujui'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _busy = true);
    final error = await PetugasApi.setujuiPencocokan(
      idPenemuan: _item.id,
      idKehilangan: pilihan['id_asli'].toString(),
    );
    if (!mounted) return;
    setState(() => _busy = false);

    if (error != null) {
      _snack(error, error: true);
      return;
    }
    _snack('Pencocokan berhasil disetujui');
    await _loadDetail();
  }

  // ─── Tampilan ──────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final item = _item;
    final foto = _fotoUrl;

    return Scaffold(
      backgroundColor: AppTheme.surface,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 240,
            pinned: true,
            leading: IconButton(
              icon: Container(
                decoration: const BoxDecoration(
                  color: Colors.black38,
                  shape: BoxShape.circle,
                ),
                padding: const EdgeInsets.all(4),
                child: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
              ),
              onPressed: () => Navigator.of(context).pop(),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    color: AppTheme.surfaceContainer,
                    child: Icon(
                      Icons.inventory_2_outlined,
                      size: 80,
                      color: AppTheme.outline,
                    ),
                  ),
                  // Foto barang (jika ada); bila gagal dimuat, ikon di atas tetap terlihat
                  if (foto != null)
                    Image.network(
                      foto,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  Positioned(
                    top: 80,
                    right: 16,
                    child: StatusBadge.fromString(_status),
                  ),
                  if (item.storageLabel != null)
                    Positioned(
                      bottom: 16,
                      left: 16,
                      child: StorageBadge(label: item.storageLabel!),
                    ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.namaBarang,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppTheme.onSurface),
                  ),
                  const SizedBox(height: 4),
                  Text(item.kategori, style: const TextStyle(fontSize: 13, color: AppTheme.onSurfaceVariant)),
                  const SizedBox(height: 16),
                  _InfoRow(icon: Icons.location_on_outlined, label: 'Lokasi', value: item.displayLocation),
                  _InfoRow(
                    icon: Icons.schedule_outlined,
                    label: item.jenis == 'kehilangan' ? 'Waktu kehilangan' : 'Waktu ditemukan',
                    value: item.relativeTime,
                  ),
                  if (item.warna != null)
                    _InfoRow(icon: Icons.palette_outlined, label: 'Warna', value: item.warna!),
                  if (item.merek != null)
                    _InfoRow(icon: Icons.label_outlined, label: 'Merek', value: item.merek!),
                  if (item.ciriTerlihat != null)
                    _InfoRow(icon: Icons.visibility_outlined, label: 'Ciri terlihat', value: item.ciriTerlihat!),
                  if (item.jenis == 'penemuan')
                    _InfoRow(icon: Icons.check_circle_outline, label: 'Kondisi', value: item.kondisiBarang),
                  const SizedBox(height: 20),
                  if (_isPetugas) ...[
                    _buildPetugasPanel(),
                    const SizedBox(height: 20),
                  ],
                  const Text('Jejak Barang', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  _buildTimeline(),
                  const SizedBox(height: 24),
                  // Klaim hanya untuk pengguna biasa dan barang temuan
                  if (!_isPetugas && item.jenis == 'penemuan' && _status == 'Cocok' && _detail?['id_pencocokan'] != null)
                    FilledButton.icon(
                      onPressed: () => context.push('/klaim/${_detail!['id_pencocokan']}'),
                      icon: const Icon(Icons.lock_open_outlined),
                      label: const Text('Ajukan Klaim Kepemilikan'),
                    ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPetugasPanel() {
    final status = _status;
    final isPenemuan = _item.jenis == 'penemuan';

    Widget content;
    if (status == 'Menunggu') {
      content = Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _busy ? null : () => _ubahStatus('Ditolak'),
              icon: const Icon(Icons.close, size: 18),
              label: const Text('Tolak'),
              style: OutlinedButton.styleFrom(foregroundColor: AppTheme.error),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton.icon(
              onPressed: _busy ? null : () => _ubahStatus('Terverifikasi'),
              icon: const Icon(Icons.verified_outlined, size: 18),
              label: const Text('Verifikasi'),
            ),
          ),
        ],
      );
    } else if (status == 'Terverifikasi' && isPenemuan) {
      content = SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: _busy ? null : _mulaiPencocokan,
          icon: const Icon(Icons.compare_arrows),
          label: const Text('Cocokkan dengan laporan kehilangan'),
        ),
      );
    } else {
      final pesan = switch (status) {
        'Terverifikasi' => 'Laporan sudah diverifikasi. Pencocokan dilakukan dari halaman barang temuan.',
        'Cocok' => 'Laporan ini sudah dicocokkan. Menunggu pemilik mengajukan klaim.',
        'Ditolak' => 'Laporan ini sudah ditolak.',
        'Selesai' => 'Laporan ini sudah selesai.',
        _ => 'Tidak ada tindakan untuk status "$status".',
      };
      content = Text(pesan, style: const TextStyle(fontSize: 12, color: AppTheme.onSurfaceVariant, height: 1.4));
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.primary.withOpacity(0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.admin_panel_settings_outlined, size: 18, color: AppTheme.primary),
              const SizedBox(width: 8),
              const Text('Tindakan Petugas',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.primary)),
              const Spacer(),
              if (_busy)
                const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
            ],
          ),
          const SizedBox(height: 12),
          content,
        ],
      ),
    );
  }

  // ─── Linimasa ──────────────────────────────────────────────────────────────

  String _fmt(DateTime d) {
    final l = d.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${l.day}/${l.month}/${l.year} ${two(l.hour)}:${two(l.minute)}';
  }

  String _fmtIso(dynamic iso) {
    final parsed = DateTime.tryParse(iso?.toString() ?? '');
    return parsed == null ? '' : _fmt(parsed);
  }

  /// Peristiwa nyata dari server (selesai) + langkah berikutnya (menunggu) sesuai status.
  List<_TimelineEvent> _buildEvents() {
    final events = <_TimelineEvent>[];
    final status = _status;
    final jejak = (_detail?['jejak_linimasa'] as List<dynamic>?) ?? [];

    if (_item.jenis == 'penemuan') {
      if (jejak.isEmpty) {
        events.add(_TimelineEvent('Barang ditemukan', 'Laporan temuan dicatat oleh penemu',
            _fmt(_item.waktuDitemukan), true));
      } else {
        for (final j in jejak) {
          final m = j as Map<String, dynamic>;
          events.add(_TimelineEvent(
            m['aktivitas']?.toString() ?? '-',
            m['keterangan']?.toString() ?? '',
            _fmtIso(m['waktu']),
            true,
          ));
        }
      }
    } else {
      // Laporan kehilangan tidak punya tabel jejak: linimasa disusun dari status
      events.add(_TimelineEvent('Laporan kehilangan dibuat', 'Laporan dicatat oleh pemilik',
          _fmt(_item.waktuDitemukan), true));
      if (status == 'Terverifikasi' || status == 'Cocok' || status == 'Selesai') {
        events.add(const _TimelineEvent('Laporan diverifikasi', 'Telah diverifikasi oleh petugas', '', true));
      }
      if (status == 'Ditolak') {
        events.add(const _TimelineEvent('Laporan ditolak', 'Laporan ditolak oleh petugas', '', true));
      }
      if (status == 'Cocok' || status == 'Selesai') {
        events.add(const _TimelineEvent('Dicocokkan', 'Cocok dengan barang temuan', '', true));
      }
    }

    if (status == 'Menunggu') {
      events.add(const _TimelineEvent('Verifikasi petugas', 'Menunggu konfirmasi dari petugas', 'Menunggu', false));
    }
    if (status == 'Menunggu' || status == 'Terverifikasi') {
      events.add(const _TimelineEvent('Pencocokan barang',
          'Petugas mencocokkan dengan laporan kehilangan/temuan', '-', false));
    }
    return events;
  }

  Widget _buildTimeline() {
    final events = _buildEvents();

    return Column(
      children: events.asMap().entries.map((entry) {
        final i = entry.key;
        final e = entry.value;
        final isLast = i == events.length - 1;

        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: e.done ? AppTheme.secondary : AppTheme.surfaceContainer,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: e.done ? AppTheme.secondary : AppTheme.outline,
                        width: 2,
                      ),
                    ),
                    child: e.done ? const Icon(Icons.check, size: 12, color: Colors.white) : null,
                  ),
                  if (!isLast)
                    Expanded(
                      child: Container(
                        width: 2,
                        color: e.done ? AppTheme.secondary : AppTheme.surfaceContainerHigh,
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        e.status,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: e.done ? AppTheme.onSurface : AppTheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        e.keterangan,
                        style: const TextStyle(fontSize: 11, color: AppTheme.onSurfaceVariant, height: 1.4),
                      ),
                      if (e.waktu.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(e.waktu, style: TextStyle(fontSize: 10, color: AppTheme.outline)),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

/// Bottom sheet daftar laporan kehilangan yang berpotensi cocok (urut skor tertinggi).
class _KandidatSheet extends StatefulWidget {
  final String idPenemuan;
  const _KandidatSheet({required this.idPenemuan});

  @override
  State<_KandidatSheet> createState() => _KandidatSheetState();
}

class _KandidatSheetState extends State<_KandidatSheet> {
  late Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _future = PetugasApi.getKandidat(widget.idPenemuan);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.7,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 20, 20, 4),
              child: Text('Pilih laporan kehilangan',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Diurutkan dari kemiripan tertinggi. Periksa ciri-cirinya sebelum menyetujui.',
                style: TextStyle(fontSize: 12, color: AppTheme.onSurfaceVariant),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: FutureBuilder<List<Map<String, dynamic>>>(
                future: _future,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    final msg = snapshot.error.toString().replaceFirst('Exception: ', '');
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(msg, textAlign: TextAlign.center),
                      ),
                    );
                  }
                  final list = snapshot.data ?? [];
                  if (list.isEmpty) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'Belum ada laporan kehilangan yang bisa dicocokkan.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppTheme.onSurfaceVariant),
                        ),
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, i) {
                      final c = list[i];
                      final skor = (c['skor_kemiripan'] as num?)?.toDouble() ?? 0;
                      final detail = [c['kategori'], c['warna'], c['merek']]
                          .where((e) => e != null && e.toString().isNotEmpty && e.toString() != '-')
                          .join(' • ');
                      return InkWell(
                        onTap: () => Navigator.pop(context, c),
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(c['nama_barang']?.toString() ?? '-',
                                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                                    if (detail.isNotEmpty)
                                      Text(detail,
                                          style: const TextStyle(fontSize: 12, color: AppTheme.onSurfaceVariant)),
                                    if ((c['ciri']?.toString() ?? '').isNotEmpty)
                                      Text('Ciri: ${c['ciri']}',
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontSize: 11, color: AppTheme.onSurfaceVariant)),
                                    Text('Pelapor: ${c['pelapor'] ?? '-'}',
                                        style: TextStyle(fontSize: 11, color: AppTheme.outline)),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: (skor >= 70 ? AppTheme.secondary : AppTheme.outline).withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '${skor.toStringAsFixed(0)}%',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: skor >= 70 ? AppTheme.secondary : AppTheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoRow({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppTheme.primary),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 11, color: AppTheme.onSurfaceVariant)),
              Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.onSurface)),
            ],
          ),
        ],
      ),
    );
  }
}
