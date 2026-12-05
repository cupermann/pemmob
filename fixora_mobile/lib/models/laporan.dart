class Laporan {
  final Map<String, dynamic> data;
  const Laporan(this.data);
  int get id => data['id'] as int;
  int get assignmentId => data['assignment_id'] as int;
  String get kode => data['kode_permintaan']?.toString() ?? '-';
  String get judul => data['judul']?.toString() ?? '-';
  String get status => data['status']?.toString() ?? '';
  String get prioritas => data['prioritas']?.toString() ?? '';
  String get lokasi =>
      '${data['nama_gedung'] ?? '-'} • ${data['kode_ruangan'] ?? data['nama_ruangan'] ?? '-'}';
  String get tanggal => (data['tanggal_laporan']?.toString() ?? '')
      .split('T')
      .first
      .split(' ')
      .first;
  String? get foto => data['foto_url'] as String?;
}
