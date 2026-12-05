class Pengguna {
  final int id;
  final String name, email, role, nim, phone, fakultas, prodi;
  final bool profileComplete, googleLinked;
  const Pengguna({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.nim,
    required this.phone,
    required this.fakultas,
    required this.prodi,
    required this.profileComplete,
    required this.googleLinked,
  });
  factory Pengguna.fromJson(Map<String, dynamic> j) => Pengguna(
    id: j['id'] as int,
    name: j['name'] as String? ?? 'Mahasiswa',
    email: j['email'] as String? ?? '',
    role: j['role'] as String? ?? '',
    nim: j['nim'] as String? ?? '',
    phone: j['phone'] as String? ?? '',
    fakultas: j['fakultas'] as String? ?? '',
    prodi: j['program_studi'] as String? ?? '',
    profileComplete: j['profile_complete'] == true,
    googleLinked: j['google_linked'] == true,
  );
}
