import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../../config/app_theme.dart';
import '../../state/sesi.dart';
import '../../models/laporan.dart';
import '../../widgets/common.dart';
import '../teknisi/teknisi_pages.dart';

class BuatLaporanPage extends StatefulWidget {
  const BuatLaporanPage({super.key});
  @override
  State<BuatLaporanPage> createState() => _BuatLaporanPageState();
}

class _BuatLaporanPageState extends State<BuatLaporanPage> {
  final form = GlobalKey<FormState>();
  final title = TextEditingController(), desc = TextEditingController();
  late final TextEditingController phone;
  int? building, room, category;
  String priority = 'sedang';
  XFile? photo;
  bool loading = true, busy = false, roomsLoading = false;
  Object? error;
  List<Map<String, dynamic>> buildings = [], rooms = [], categories = [];
  @override
  void initState() {
    super.initState();
    phone = TextEditingController(text: context.read<Sesi>().user?.phone ?? '');
    load();
  }

  @override
  void dispose() {
    title.dispose();
    desc.dispose();
    phone.dispose();
    super.dispose();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final repo = context.read<Sesi>().repository;
      final g = await repo.options('/locations/buildings');
      final k = await repo.options('/categories');
      if (mounted)
        setState(() {
          buildings = g;
          categories = k;
        });
    } catch (e) {
      if (mounted) setState(() => error = e);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> selectBuilding(int? id) async {
    setState(() {
      building = id;
      room = null;
      rooms = [];
      roomsLoading = id != null;
    });
    if (id == null) return;
    try {
      final result = await context.read<Sesi>().repository.options(
        '/locations/rooms?gedung_id=$id',
      );
      if (mounted && building == id) setState(() => rooms = result);
    } catch (e) {
      if (mounted) pesan(context, e);
    } finally {
      if (mounted && building == id) setState(() => roomsLoading = false);
    }
  }

  Future<void> pick() async {
    try {
      final p = await pilihFoto(context);
      if (mounted && p != null) setState(() => photo = p);
    } catch (e) {
      if (mounted) pesan(context, e);
    }
  }

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    if (photo == null) {
      pesan(context, 'Foto kerusakan wajib diunggah.');
      return;
    }
    setState(() => busy = true);
    try {
      final result = await context.read<Sesi>().repository.create({
        'gedung_id': '$building',
        'ruangan_id': '$room',
        'kategori_kerusakan_id': '$category',
        'judul': title.text.trim(),
        'deskripsi': desc.text.trim(),
        'prioritas': priority,
        'phone': phone.text.trim(),
      }, photo!.path);
      if (mounted) {
        await showDialog<void>(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text('Laporan berhasil dikirim'),
            content: Text('Kode laporan: ${result['kode_permintaan']}'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c),
                child: const Text('OK'),
              ),
            ],
          ),
        );
        if (mounted) Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) pesan(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget dropdown(
    String label,
    IconData icon,
    int? value,
    List<Map<String, dynamic>> options,
    String key,
    ValueChanged<int?>? changed,
  ) => DropdownButtonFormField<int>(
    key: ValueKey('$label-$value-${options.length}'),
    initialValue: value,
    isExpanded: true,
    decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
    items: options
        .map(
          (x) => DropdownMenuItem<int>(
            value: x['id'] as int,
            child: Text(
              x[key]?.toString() ?? '-',
              overflow: TextOverflow.ellipsis,
            ),
          ),
        )
        .toList(),
    onChanged: changed,
    validator: (v) => v == null ? '$label wajib dipilih' : null,
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Buat Laporan')),
    body: loading
        ? const Center(child: CircularProgressIndicator())
        : error != null
        ? ErrorPanel(error!, load)
        : SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  dropdown(
                    'Pilih Gedung',
                    Icons.apartment,
                    building,
                    buildings,
                    'nama_gedung',
                    busy ? null : selectBuilding,
                  ),
                  const SizedBox(height: 12),
                  dropdown(
                    roomsLoading ? 'Memuat ruangan...' : 'Pilih Ruangan',
                    Icons.meeting_room_outlined,
                    room,
                    rooms,
                    'nama_ruangan',
                    busy || building == null || roomsLoading
                        ? null
                        : (v) => setState(() => room = v),
                  ),
                  if (building != null && !roomsLoading && rooms.isEmpty)
                    TextButton(
                      onPressed: () => selectBuilding(building),
                      child: const Text('Ruangan kosong / muat ulang'),
                    ),
                  const SizedBox(height: 12),
                  dropdown(
                    'Kategori Kerusakan',
                    Icons.layers_outlined,
                    category,
                    categories,
                    'nama_kategori',
                    busy ? null : (v) => setState(() => category = v),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: title,
                    enabled: !busy,
                    decoration: const InputDecoration(
                      labelText: 'Judul Laporan',
                      prefixIcon: Icon(Icons.title),
                    ),
                    validator: (v) => (v ?? '').trim().length < 3
                        ? 'Judul minimal 3 karakter'
                        : null,
                    maxLength: 200,
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: desc,
                    enabled: !busy,
                    minLines: 4,
                    maxLines: 6,
                    maxLength: 5000,
                    decoration: const InputDecoration(
                      labelText: 'Deskripsi Kerusakan',
                      alignLabelWithHint: true,
                    ),
                    validator: (v) => (v ?? '').trim().length < 5
                        ? 'Deskripsi minimal 5 karakter'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: phone,
                    enabled: !busy,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Nomor telepon',
                    ),
                    validator: (v) => RegExp(r'^[0-9]{5,15}$').hasMatch(v ?? '')
                        ? null
                        : 'Nomor telepon 5–15 digit',
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Prioritas',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 7,
                    children: ['rendah', 'sedang', 'tinggi', 'darurat']
                        .map(
                          (v) => ChoiceChip(
                            label: Text(titleCase(v)),
                            selected: priority == v,
                            selectedColor: v == 'tinggi' || v == 'darurat'
                                ? const Color(0xFFFFDACA)
                                : const Color(0xFFDFE3FF),
                            onSelected: busy
                                ? null
                                : (_) => setState(() => priority = v),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Foto Bukti',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  FotoPicker(photo: photo, onTap: busy ? () {} : pick),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    onPressed: busy ? null : submit,
                    icon: const Icon(Icons.send_outlined),
                    label: Text(busy ? 'Mengirim...' : 'Kirim Laporan'),
                  ),
                ],
              ),
            ),
          ),
  );
}

class RiwayatPage extends StatefulWidget {
  const RiwayatPage({super.key});
  @override
  State<RiwayatPage> createState() => _RiwayatPageState();
}

class _RiwayatPageState extends State<RiwayatPage> {
  String status = '';
  final search = TextEditingController();
  late Future<List<Laporan>> data;
  int offset = 0;
  @override
  void initState() {
    super.initState();
    data = fetch();
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<List<Laporan>> fetch() => context.read<Sesi>().repository.reports(
    status: status,
    query: search.text.trim(),
    offset: offset,
  );
  Future<void> load({bool reset = true}) async {
    if (reset) offset = 0;
    setState(() => data = fetch());
    try {
      await data;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 8),
        child: TextField(
          controller: search,
          onSubmitted: (_) => load(),
          decoration: InputDecoration(
            hintText: 'Cari kode atau judul laporan',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: IconButton(
              onPressed: () => load(),
              icon: const Icon(Icons.arrow_forward),
            ),
          ),
        ),
      ),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: Row(
          children:
              [
                    '',
                    'diajukan',
                    'diverifikasi',
                    'ditugaskan',
                    'diproses',
                    'selesai',
                    'ditolak',
                  ]
                  .map(
                    (v) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(v.isEmpty ? 'Semua' : titleCase(v)),
                        selected: status == v,
                        onSelected: (_) {
                          status = v;
                          load();
                        },
                      ),
                    ),
                  )
                  .toList(),
        ),
      ),
      Expanded(
        child: FutureBuilder<List<Laporan>>(
          future: data,
          builder: (c, s) {
            if (s.connectionState != ConnectionState.done)
              return const Center(child: CircularProgressIndicator());
            if (s.hasError) return ErrorPanel(s.error!, () => load());
            final items = s.data!;
            return RefreshIndicator(
              onRefresh: () => load(),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(18),
                children: [
                  if (items.isEmpty)
                    const EmptyPanel(
                      'Belum ada laporan',
                      'Laporan sesuai filter belum tersedia.',
                    ),
                  ...items.map(
                    (r) => ReportCard(
                      r,
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => DetailLaporanPage(
                              path: '/student/reports/${r.id}',
                            ),
                          ),
                        );
                        if (mounted) load();
                      },
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      TextButton(
                        onPressed: offset == 0
                            ? null
                            : () {
                                offset -= 50;
                                load(reset: false);
                              },
                        child: const Text('Sebelumnya'),
                      ),
                      TextButton(
                        onPressed: items.length < 50
                            ? null
                            : () {
                                offset += 50;
                                load(reset: false);
                              },
                        child: const Text('Berikutnya'),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    ],
  );
}

class DetailLaporanPage extends StatefulWidget {
  final String path;
  final bool technician;
  const DetailLaporanPage({
    super.key,
    required this.path,
    this.technician = false,
  });
  @override
  State<DetailLaporanPage> createState() => _DetailLaporanPageState();
}

class _DetailLaporanPageState extends State<DetailLaporanPage> {
  late Future<Laporan> data;
  @override
  void initState() {
    super.initState();
    data = context.read<Sesi>().repository.detail(widget.path);
  }

  Future<void> load() async {
    setState(() => data = context.read<Sesi>().repository.detail(widget.path));
    try {
      await data;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.technician ? 'Detail Tugas' : 'Detail Laporan'),
    ),
    body: FutureBuilder<Laporan>(
      future: data,
      builder: (c, s) {
        if (s.connectionState != ConnectionState.done)
          return const Center(child: CircularProgressIndicator());
        if (s.hasError) return ErrorPanel(s.error!, load);
        final r = s.data!;
        final d = r.data;
        final progress = (d['progress'] as List? ?? []);
        final steps = [
          'diajukan',
          'diverifikasi',
          'ditugaskan',
          'diproses',
          'selesai',
        ];
        final idx = steps.indexOf(r.status);
        return RefreshIndicator(
          onRefresh: load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(18),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppTheme.primary,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'NOMOR LAPORAN',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.white70,
                            ),
                          ),
                          Text(
                            r.kode,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 17,
                            ),
                          ),
                        ],
                      ),
                    ),
                    StatusBadge(r.status),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.judul,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 19,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text('Gedung: ${d['nama_gedung'] ?? '-'}'),
                    Text('Ruangan: ${d['nama_ruangan'] ?? '-'}'),
                    Text('Kategori: ${d['nama_kategori'] ?? '-'}'),
                    Text('Prioritas: ${titleCase(r.prioritas)}'),
                    const Divider(),
                    Text(d['deskripsi']?.toString() ?? '-'),
                    if (d['nama_teknisi'] != null) ...[
                      const Divider(),
                      Text('Teknisi: ${d['nama_teknisi']}'),
                      if (d['catatan_penugasan'] != null)
                        Text('Catatan tugas: ${d['catatan_penugasan']}'),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 15),
              const Text(
                'Foto Kerusakan',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 8),
              if (r.foto != null)
                RemotePhoto(r.foto, height: 200)
              else
                const EmptyPanel(
                  'Tidak ada foto',
                  'Data laporan lama tidak memiliki foto.',
                ),
              const SizedBox(height: 20),
              const Text(
                'Progres Perbaikan',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 8),
              Panel(
                child: Column(
                  children: [
                    if (r.status == 'ditolak')
                      const ListTile(
                        leading: Icon(Icons.cancel, color: Colors.red),
                        title: Text('Ditolak'),
                      )
                    else
                      ...steps.asMap().entries.map(
                        (e) => ListTile(
                          dense: true,
                          leading: Icon(
                            e.key <= idx
                                ? Icons.check_circle
                                : Icons.circle_outlined,
                            color: e.key <= idx
                                ? AppTheme.primary
                                : Colors.grey,
                          ),
                          title: Text(titleCase(e.value)),
                          subtitle: e.key == idx
                              ? const Text('Status saat ini')
                              : null,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (progress.isEmpty)
                const EmptyPanel(
                  'Belum ada progres',
                  'Teknisi belum mengunggah dokumentasi.',
                )
              else
                ...progress.map((x) {
                  final p = x as Map;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Panel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            titleCase(p['status_progres']?.toString() ?? ''),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Text(
                            '${p['nama_teknisi'] ?? '-'} • ${p['tanggal_progres'] ?? ''}',
                            style: const TextStyle(
                              color: AppTheme.muted,
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(p['deskripsi_progres']?.toString() ?? ''),
                          const SizedBox(height: 8),
                          RemotePhoto(p['foto_url'] as String?),
                        ],
                      ),
                    ),
                  );
                }),
              if (d['catatan_admin'] != null &&
                  d['catatan_admin'].toString().trim().isNotEmpty)
                Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        r.status == 'ditolak'
                            ? 'Alasan penolakan'
                            : 'Catatan admin',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(d['catatan_admin'].toString()),
                    ],
                  ),
                ),
              if (widget.technician &&
                  ['ditugaskan', 'diproses'].contains(r.status)) ...[
                const SizedBox(height: 18),
                ElevatedButton(
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            ProgresPage(assignmentId: r.assignmentId),
                      ),
                    );
                    if (mounted) load();
                  },
                  child: Text(
                    r.status == 'ditugaskan'
                        ? 'Mulai Pekerjaan'
                        : 'Unggah Progres',
                  ),
                ),
                if (r.status == 'diproses')
                  OutlinedButton(
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ProgresPage(
                            assignmentId: r.assignmentId,
                            complete: true,
                          ),
                        ),
                      );
                      if (mounted) load();
                    },
                    child: const Text('Tandai Selesai'),
                  ),
              ],
            ],
          ),
        );
      },
    ),
  );
}
