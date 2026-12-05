import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../config/app_theme.dart';
import '../../config/api_config.dart';
import '../../state/sesi.dart';
import '../../models/laporan.dart';
import '../../widgets/common.dart';
import '../auth/auth_pages.dart';
import 'laporan_pages.dart';

class BerandaPage extends StatefulWidget {
  final VoidCallback onHistory;
  const BerandaPage({super.key, required this.onHistory});
  @override
  State<BerandaPage> createState() => _BerandaPageState();
}

class _BerandaPageState extends State<BerandaPage> {
  late Future<Map<String, dynamic>> data;
  @override
  void initState() {
    super.initState();
    data = context.read<Sesi>().repository.dashboard();
  }

  Future<void> reload() async {
    setState(() => data = context.read<Sesi>().repository.dashboard());
    try {
      await data;
    } catch (_) {}
  }

  Future<void> create() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const BuatLaporanPage()),
    );
    if (mounted) await reload();
  }

  Future<void> openReport(Laporan report) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            DetailLaporanPage(path: '/student/reports/${report.id}'),
      ),
    );
    if (mounted) await reload();
  }

  void contact() => showModalBottomSheet<void>(
    context: context,
    builder: (c) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Kontak Layanan',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
            if (ApiConfig.contactPhone.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.chat),
                title: Text(ApiConfig.contactPhone),
                onTap: () async {
                  try {
                    if (!await launchUrl(
                          Uri.https('wa.me', '/${ApiConfig.contactPhone}'),
                          mode: LaunchMode.externalApplication,
                        ) &&
                        c.mounted)
                      pesan(c, 'WhatsApp tidak tersedia.');
                  } catch (e) {
                    if (c.mounted) pesan(c, e);
                  }
                },
              ),
            if (ApiConfig.contactEmail.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.email_outlined),
                title: Text(ApiConfig.contactEmail),
                onTap: () async {
                  try {
                    if (!await launchUrl(
                          Uri(scheme: 'mailto', path: ApiConfig.contactEmail),
                        ) &&
                        c.mounted)
                      pesan(c, 'Aplikasi email tidak tersedia.');
                  } catch (e) {
                    if (c.mounted) pesan(c, e);
                  }
                },
              ),
            if (ApiConfig.contactEmail.isEmpty &&
                ApiConfig.contactPhone.isEmpty)
              const Padding(
                padding: EdgeInsets.all(15),
                child: Text('Kontak resmi belum dikonfigurasi.'),
              ),
          ],
        ),
      ),
    ),
  );
  @override
  Widget build(BuildContext context) {
    final user = context.watch<Sesi>().user!;
    return RefreshIndicator(
      onRefresh: reload,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          Stack(
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 26),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 31),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF234AD5), Color(0xFF064CC8)],
                    ),
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(28),
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Halo,\n${user.name}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 23,
                                    fontWeight: FontWeight.bold,
                                    height: 1.2,
                                  ),
                                ),
                                const Text(
                                  '👋',
                                  style: TextStyle(fontSize: 21),
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Laporkan kerusakan fasilitas kampus dengan mudah dan pantau progresnya.',
                                  style: TextStyle(
                                    color: Color(0xFFE1E8FF),
                                    fontSize: 12,
                                    height: 1.45,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 108,
                            height: 138,
                            child: Image.asset(
                              'assets/images/ilustrasi_kampus.png',
                              fit: BoxFit.contain,
                              errorBuilder: (_, e, s) => const Icon(
                                Icons.apartment,
                                color: Colors.white,
                                size: 76,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Divider(color: Color(0x40FFFFFF)),
                      Row(
                        children: [
                          const Icon(
                            Icons.shield_outlined,
                            color: Colors.white,
                            size: 16,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              user.fakultas.isEmpty
                                  ? 'Mahasiswa'
                                  : user.fakultas,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.circle,
                            color: Color(0xFF37D9A4),
                            size: 8,
                          ),
                          const SizedBox(width: 5),
                          const Text(
                            'Fixora Mobile',
                            style: TextStyle(color: Colors.white, fontSize: 11),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 18,
                right: 18,
                bottom: 0,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.orange,
                  ),
                  onPressed: create,
                  icon: const Icon(Icons.add_circle_outline),
                  label: const Text('Buat Laporan'),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 25),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _menu(
                        Icons.assignment_outlined,
                        'Riwayat\nLaporan',
                        widget.onHistory,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _menu(
                        Icons.support_agent,
                        'Kontak\nLayanan',
                        contact,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Panel(
                  child: Row(
                    children: [
                      IconBox(Icons.bolt),
                      SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Pemberitahuan Tim Sarpras',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              'Belum ada pemberitahuan.',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                FutureBuilder<Map<String, dynamic>>(
                  future: data,
                  builder: (c, s) {
                    if (s.connectionState != ConnectionState.done)
                      return const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    if (s.hasError) return ErrorPanel(s.error!, reload);
                    final value = s.data!;
                    final reports = (value['reports'] as List)
                        .map(
                          (x) => Laporan(Map<String, dynamic>.from(x as Map)),
                        )
                        .toList();
                    final docs = (value['documentation'] as List);
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Laporan Terbaru  ·  ${value['active']} Aktif',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: widget.onHistory,
                              child: const Text('Lihat Semua ›'),
                            ),
                          ],
                        ),
                        if (reports.isEmpty)
                          const EmptyPanel(
                            'Belum ada laporan',
                            'Laporan yang Anda buat akan muncul di sini.',
                          )
                        else
                          ...reports.map(
                            (r) => ReportCard(r, onTap: () => openReport(r)),
                          ),
                        const SizedBox(height: 20),
                        const Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Dokumentasi Perbaikan',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 17,
                                ),
                              ),
                            ),
                            Text(
                              'Update Tim Sarpras',
                              style: TextStyle(
                                fontSize: 10,
                                color: AppTheme.muted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (docs.isEmpty)
                          const EmptyPanel(
                            'Belum ada dokumentasi',
                            'Foto perbaikan akan muncul setelah teknisi memperbarui progres pekerjaan.',
                            icon: Icons.photo_library_outlined,
                          )
                        else
                          SizedBox(
                            height: 165,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: docs.length,
                              separatorBuilder: (_, i) =>
                                  const SizedBox(width: 10),
                              itemBuilder: (c, i) {
                                final doc = docs[i] as Map;
                                return SizedBox(
                                  width: 170,
                                  child: Panel(
                                    padding: const EdgeInsets.all(7),
                                    child: InkWell(
                                      onTap: () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => DetailLaporanPage(
                                            path:
                                                '/student/reports/${doc['permintaan_maintenance_id']}',
                                          ),
                                        ),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          RemotePhoto(
                                            doc['foto_url'] as String?,
                                            height: 105,
                                          ),
                                          const SizedBox(height: 5),
                                          Text(
                                            doc['judul']?.toString() ?? '',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 12,
                                            ),
                                          ),
                                          Text(
                                            doc['deskripsi_progres']
                                                    ?.toString() ??
                                                '',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 11,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 18),
                Panel(
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const IconBox(Icons.help_outline),
                    title: const Text(
                      'Panduan Pelaporan',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: const Text(
                      'Cara membuat dan memantau laporan',
                      style: TextStyle(fontSize: 11),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => showDialog<void>(
                      context: context,
                      builder: (c) => AlertDialog(
                        title: const Text('Panduan Pelaporan'),
                        content: const Text(
                          'Pilih lokasi, kategori dan prioritas, tuliskan deskripsi, lalu unggah foto. Admin memeriksa laporan sebelum menugaskan teknisi. Pantau progres di Riwayat Saya.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(c),
                            child: const Text('Tutup'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _menu(IconData icon, String label, VoidCallback tap) => Panel(
    child: InkWell(
      onTap: tap,
      child: Row(
        children: [
          IconBox(icon),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
          const Icon(Icons.chevron_right, size: 16),
        ],
      ),
    ),
  );
}

class ProfilPage extends StatelessWidget {
  const ProfilPage({super.key});
  @override
  Widget build(BuildContext context) {
    final sesi = context.watch<Sesi>();
    final u = sesi.user!;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Panel(
          child: Column(
            children: [
              const Text(
                'Profil Saya',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              const SizedBox(height: 16),
              const CircleAvatar(
                radius: 42,
                backgroundColor: Color(0xFFE0E5FC),
                child: Icon(Icons.person, size: 45, color: AppTheme.primary),
              ),
              const SizedBox(height: 12),
              Text(
                u.name,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                u.role == 'teknisi' ? 'Teknisi' : 'Mahasiswa',
                style: const TextStyle(color: AppTheme.primary),
              ),
              if (u.nim.isNotEmpty) Text('NIM ${u.nim}'),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Panel(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.email_outlined),
                title: const Text('Email'),
                subtitle: Text(u.email),
              ),
              if (u.role == 'user') ...[
                ListTile(
                  leading: const Icon(Icons.school_outlined),
                  title: const Text('NIM'),
                  subtitle: Text(u.nim),
                ),
                ListTile(
                  leading: const Icon(Icons.apartment),
                  title: const Text('Fakultas'),
                  subtitle: Text(
                    u.fakultas.isEmpty ? 'Belum diisi' : u.fakultas,
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.school),
                  title: const Text('Program Studi'),
                  subtitle: Text(u.prodi.isEmpty ? 'Belum diisi' : u.prodi),
                ),
              ],
              ListTile(
                leading: const Icon(Icons.phone),
                title: const Text('Nomor Telepon'),
                subtitle: Text(u.phone.isEmpty ? 'Belum diisi' : u.phone),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (u.role == 'user') ...[
          OutlinedButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ProfileForm()),
            ),
            child: const Text('Edit Profil'),
          ),
          if (!u.googleLinked)
            OutlinedButton(
              onPressed: () async {
                try {
                  await sesi.linkGoogle();
                  if (context.mounted)
                    pesan(context, 'Google berhasil dihubungkan.');
                } catch (e) {
                  if (context.mounted) pesan(context, e);
                }
              },
              child: const Text('Hubungkan akun Google'),
            )
          else
            const Center(child: Text('Akun Google terhubung')),
        ],
        const SizedBox(height: 12),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(backgroundColor: AppTheme.orange),
          onPressed: () => sesi.logout(),
          icon: const Icon(Icons.logout),
          label: const Text('Keluar'),
        ),
      ],
    );
  }
}
