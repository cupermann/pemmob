import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../config/app_theme.dart';
import '../state/sesi.dart';
import '../models/laporan.dart';

void pesan(BuildContext context, Object e) {
  ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(e.toString())));
}

String titleCase(String s) =>
    s.isEmpty ? '—' : s[0].toUpperCase() + s.substring(1).replaceAll('_', ' ');

class IconBox extends StatelessWidget {
  final IconData icon;
  final Color color, background;
  final double size;
  const IconBox(
    this.icon, {
    super.key,
    this.color = AppTheme.primary,
    this.background = const Color(0xFFE0E5FC),
    this.size = 42,
  });
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Icon(icon, color: color, size: size * .55),
  );
}

class Brand extends StatelessWidget {
  const Brand({super.key});
  @override
  Widget build(BuildContext context) => const Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      IconBox(
        Icons.build_circle_outlined,
        color: Colors.white,
        background: AppTheme.primary,
        size: 36,
      ),
      SizedBox(width: 8),
      Text(
        'Fixora',
        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 20),
      ),
    ],
  );
}

class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
    ),
    child: child,
  );
}

class StatusBadge extends StatelessWidget {
  final String status;
  const StatusBadge(this.status, {super.key});
  @override
  Widget build(BuildContext context) {
    final c = switch (status) {
      'selesai' => const Color(0xFF008561),
      'ditolak' => Colors.red,
      'diproses' => Colors.deepOrange,
      'ditugaskan' => Colors.purple,
      _ => AppTheme.primary,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: c.withAlpha(25),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        titleCase(status),
        style: TextStyle(color: c, fontSize: 11, fontWeight: FontWeight.bold),
      ),
    );
  }
}

class ReportCard extends StatelessWidget {
  final Laporan report;
  final VoidCallback onTap;
  const ReportCard(this.report, {super.key, required this.onTap});
  @override
  Widget build(BuildContext context) => Card(
    elevation: 0,
    color: Colors.white,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    margin: const EdgeInsets.only(bottom: 10),
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const IconBox(
              Icons.handyman_outlined,
              color: AppTheme.orange,
              background: Color(0xFFFFE6D5),
              size: 44,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          report.kode,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      StatusBadge(report.status),
                    ],
                  ),
                  Text(report.judul, style: const TextStyle(fontSize: 13)),
                  const SizedBox(height: 5),
                  Text(
                    report.lokasi,
                    style: const TextStyle(color: AppTheme.muted, fontSize: 11),
                  ),
                  Text(
                    report.tanggal,
                    style: const TextStyle(color: AppTheme.muted, fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class EmptyPanel extends StatelessWidget {
  final String title, description;
  final IconData icon;
  const EmptyPanel(
    this.title,
    this.description, {
    super.key,
    this.icon = Icons.inbox_outlined,
  });
  @override
  Widget build(BuildContext context) => Panel(
    child: Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: const Color(0xFFADB5CC)),
            const SizedBox(height: 10),
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text(
              description,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: AppTheme.muted),
            ),
          ],
        ),
      ),
    ),
  );
}

class RemotePhoto extends StatelessWidget {
  final String? path;
  final double height;
  const RemotePhoto(this.path, {super.key, this.height = 170});
  @override
  Widget build(BuildContext context) {
    if (path == null) return const SizedBox.shrink();
    final api = context.read<Sesi>().api;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.network(
        api.uri(path!).toString(),
        headers: api.headers,
        height: height,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stack) => SizedBox(
          height: height,
          child: const Center(child: Text('Foto belum dapat dimuat')),
        ),
        loadingBuilder: (context, child, progress) => progress == null
            ? child
            : SizedBox(
                height: height,
                child: const Center(child: CircularProgressIndicator()),
              ),
      ),
    );
  }
}

Future<XFile?> pilihFoto(BuildContext context) async {
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    builder: (c) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.camera_alt),
            title: const Text('Kamera'),
            onTap: () => Navigator.pop(c, ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library),
            title: const Text('Galeri'),
            onTap: () => Navigator.pop(c, ImageSource.gallery),
          ),
        ],
      ),
    ),
  );
  if (source == null) return null;
  final photo = await ImagePicker().pickImage(
    source: source,
    maxWidth: 1800,
    maxHeight: 1800,
    imageQuality: 85,
  );
  if (photo != null && await photo.length() > 5 * 1024 * 1024)
    throw Exception('Foto maksimal 5 MB.');
  return photo;
}

class FotoPicker extends StatelessWidget {
  final XFile? photo;
  final VoidCallback onTap;
  const FotoPicker({super.key, required this.photo, required this.onTap});
  @override
  Widget build(BuildContext context) => Panel(
    child: InkWell(
      onTap: onTap,
      child: Column(
        children: [
          if (photo != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(
                File(photo!.path),
                height: 160,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            )
          else
            const Padding(
              padding: EdgeInsets.all(22),
              child: IconBox(Icons.add_a_photo_outlined, size: 52),
            ),
          const SizedBox(height: 8),
          Text(
            photo == null ? 'Unggah Foto Kerusakan / Progres' : 'Ganti Foto',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const Text(
            'Pilih dari Galeri atau Kamera • maks. 5 MB',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: AppTheme.muted),
          ),
        ],
      ),
    ),
  );
}

class ErrorPanel extends StatelessWidget {
  final Object error;
  final VoidCallback retry;
  const ErrorPanel(this.error, this.retry, {super.key});
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off, size: 40),
          const SizedBox(height: 8),
          Text(error.toString(), textAlign: TextAlign.center),
          TextButton(onPressed: retry, child: const Text('Coba lagi')),
          if (context.read<Sesi>().user != null)
            TextButton(
              onPressed: () {
                final sesi = context.read<Sesi>();
                Navigator.of(context).popUntil((r) => r.isFirst);
                sesi.logout();
              },
              child: const Text('Keluar / login ulang'),
            ),
        ],
      ),
    ),
  );
}
