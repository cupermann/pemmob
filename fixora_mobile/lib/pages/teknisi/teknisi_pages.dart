import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../../state/sesi.dart';
import '../../models/laporan.dart';
import '../../config/app_theme.dart';
import '../../widgets/common.dart';
import '../mahasiswa/laporan_pages.dart';

class TugasPage extends StatefulWidget {
  const TugasPage({super.key});
  @override
  State<TugasPage> createState() => _TugasPageState();
}

class _TugasPageState extends State<TugasPage> {
  late Future<List<Laporan>> data;
  int offset = 0;
  bool history = false;
  @override
  void initState() {
    super.initState();
    data = context.read<Sesi>().repository.tasks();
  }

  Future<void> load() async {
    setState(
      () => data = context.read<Sesi>().repository.tasks(offset: offset),
    );
    try {
      await data;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final u = context.watch<Sesi>().user!;
    return RefreshIndicator(
      onRefresh: load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppTheme.primary, AppTheme.secondary],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.handyman, color: Colors.white, size: 34),
                const SizedBox(height: 10),
                Text(
                  'Halo, ${u.name}',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const Text(
                  'Kelola tugas dan unggah bukti perbaikan.',
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Tugas Saya',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          Row(
            children: [
              ChoiceChip(
                label: const Text('Aktif'),
                selected: !history,
                onSelected: (_) => setState(() => history = false),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('Riwayat'),
                selected: history,
                onSelected: (_) => setState(() => history = true),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FutureBuilder<List<Laporan>>(
            future: data,
            builder: (c, s) {
              if (s.connectionState != ConnectionState.done)
                return const Center(child: CircularProgressIndicator());
              if (s.hasError) return ErrorPanel(s.error!, load);
              final all = s.data!;
              final rows = all
                  .where(
                    (r) => history
                        ? ['selesai', 'ditolak'].contains(r.status)
                        : ['ditugaskan', 'diproses'].contains(r.status),
                  )
                  .toList();
              return Column(
                children: [
                  if (rows.isEmpty)
                    const EmptyPanel(
                      'Belum ada tugas',
                      'Tugas dari admin akan tampil di sini.',
                    ),
                  ...rows.map(
                    (r) => ReportCard(
                      r,
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => DetailLaporanPage(
                              path: '/technician/assignments/${r.assignmentId}',
                              technician: true,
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
                                load();
                              },
                        child: const Text('Sebelumnya'),
                      ),
                      TextButton(
                        onPressed: all.length < 50
                            ? null
                            : () {
                                offset += 50;
                                load();
                              },
                        child: const Text('Berikutnya'),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class ProgresPage extends StatefulWidget {
  final int assignmentId;
  final bool complete;
  const ProgresPage({
    super.key,
    required this.assignmentId,
    this.complete = false,
  });
  @override
  State<ProgresPage> createState() => _ProgresPageState();
}

class _ProgresPageState extends State<ProgresPage> {
  final form = GlobalKey<FormState>();
  final note = TextEditingController();
  XFile? photo;
  bool busy = false;
  @override
  void dispose() {
    note.dispose();
    super.dispose();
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
      pesan(context, 'Foto progres wajib diunggah.');
      return;
    }
    if (widget.complete) {
      final yes = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Selesaikan pekerjaan?'),
          content: const Text(
            'Setelah selesai, progres tidak dapat diperbarui melalui aplikasi.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Selesaikan'),
            ),
          ],
        ),
      );
      if (yes != true || !mounted) return;
    }
    setState(() => busy = true);
    try {
      await context.read<Sesi>().repository.progress(
        widget.assignmentId,
        note.text.trim(),
        photo!.path,
        widget.complete,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) pesan(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.complete ? 'Penyelesaian Pekerjaan' : 'Update Progres',
      ),
    ),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Form(
          key: form,
          child: TextFormField(
            controller: note,
            minLines: 4,
            maxLines: 6,
            maxLength: 5000,
            enabled: !busy,
            validator: (v) =>
                (v ?? '').trim().length < 3 ? 'Catatan wajib diisi' : null,
            decoration: InputDecoration(
              labelText: widget.complete
                  ? 'Catatan hasil perbaikan'
                  : 'Catatan progres',
            ),
          ),
        ),
        const SizedBox(height: 15),
        FotoPicker(photo: photo, onTap: busy ? () {} : pick),
        const SizedBox(height: 20),
        ElevatedButton(
          onPressed: busy ? null : submit,
          child: Text(
            busy
                ? 'Mengunggah...'
                : widget.complete
                ? 'Selesaikan Pekerjaan'
                : 'Kirim Progres',
          ),
        ),
      ],
    ),
  );
}
