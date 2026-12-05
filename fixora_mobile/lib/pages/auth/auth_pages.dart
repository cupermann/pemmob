import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../state/sesi.dart';
import '../../widgets/common.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.orange,
            AppTheme.secondary,
            AppTheme.primary,
            Color(0xFF123B92),
            AppTheme.orange,
          ],
          stops: [0, .25, .5, .78, 1],
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(flex: 2),
              const IconBox(
                Icons.home_repair_service_rounded,
                background: Colors.white,
                size: 94,
              ),
              const SizedBox(height: 20),
              const Text(
                'Fixora.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 38,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Pelaporan & Pemantauan Perbaikan\nFasilitas Kampus',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontSize: 15),
              ),
              const SizedBox(height: 20),
              const Text(
                '●  KAMPUS AKTIF TERINTEGRASI',
                style: TextStyle(color: Colors.white, fontSize: 11),
              ),
              const Spacer(flex: 3),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.orange,
                ),
                onPressed: () => Navigator.pushNamed(context, '/login'),
                child: const Text('Masuk'),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppTheme.primary,
                ),
                onPressed: () => Navigator.pushNamed(context, '/register'),
                child: const Text('Daftar'),
              ),
              const SizedBox(height: 22),
              const Text(
                'Sistem Sarana & Prasarana Kampus',
                style: TextStyle(color: Colors.white70, fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class AuthHeader extends StatelessWidget {
  final String title, subtitle;
  final IconData icon;
  const AuthHeader(this.title, this.subtitle, this.icon, {super.key});
  @override
  Widget build(BuildContext context) => Column(
    children: [
      IconBox(icon, size: 68),
      const SizedBox(height: 16),
      Text(
        title,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 8),
      Text(
        subtitle,
        textAlign: TextAlign.center,
        style: const TextStyle(color: AppTheme.muted, height: 1.4),
      ),
      const SizedBox(height: 25),
    ],
  );
}

String? requiredField(String? v) =>
    v == null || v.trim().isEmpty ? 'Wajib diisi' : null;
String? emailValidator(String? v) =>
    RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v?.trim() ?? '')
    ? null
    : 'Email tidak valid';
String? passwordValidator(String? v) =>
    (v ?? '').length >= 8 ? null : 'Minimal 8 karakter';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final form = GlobalKey<FormState>();
  final email = TextEditingController(), password = TextEditingController();
  bool hidden = true, busy = false;
  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> login({bool google = false}) async {
    if (!google && !form.currentState!.validate()) return;
    setState(() => busy = true);
    try {
      final sesi = context.read<Sesi>();
      if (google) {
        await sesi.googleLogin();
      } else {
        await sesi.authenticate('/auth/login', {
          'email': email.text.trim(),
          'password': password.text,
        });
      }
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    } catch (e) {
      if (mounted) pesan(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AuthHeader(
                'Selamat Datang Kembali',
                'Masuk ke akun Fixora untuk melapor dan memantau perbaikan fasilitas kampus.',
                Icons.lock_person_rounded,
              ),
              const Text(
                'Email',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                validator: emailValidator,
                decoration: const InputDecoration(
                  hintText: 'nama@kampus.ac.id',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Password',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: password,
                obscureText: hidden,
                validator: requiredField,
                decoration: InputDecoration(
                  hintText: 'Masukkan password',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => hidden = !hidden),
                    icon: Icon(
                      hidden
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: busy
                      ? null
                      : () => Navigator.pushNamed(context, '/forgot-password'),
                  child: const Text(
                    'Lupa Password?',
                    style: TextStyle(color: AppTheme.orange),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: busy ? null : () => login(),
                child: Text(busy ? 'Memproses...' : 'Masuk  →'),
              ),
              const SizedBox(height: 15),
              const Row(
                children: [
                  Expanded(child: Divider()),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: Text('atau'),
                  ),
                  Expanded(child: Divider()),
                ],
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: busy ? null : () => login(google: true),
                child: const Text('G   Masuk dengan Google'),
              ),
              const SizedBox(height: 5),
              const Text(
                'Google Sign-In khusus mahasiswa',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.muted, fontSize: 11),
              ),
              TextButton(
                onPressed: busy
                    ? null
                    : () => Navigator.pushNamed(context, '/register'),
                child: const Text('Belum punya akun? Daftar'),
              ),
              const SizedBox(height: 20),
              const Text(
                'Sistem Sarana & Prasarana Kampus',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.muted, fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});
  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController(),
      nim = TextEditingController(),
      email = TextEditingController(),
      password = TextEditingController(),
      confirm = TextEditingController(),
      faculty = TextEditingController(),
      prodi = TextEditingController();
  bool busy = false, hidden = true;
  @override
  void dispose() {
    for (final c in [name, nim, email, password, confirm, faculty, prodi]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    setState(() => busy = true);
    try {
      await context.read<Sesi>().authenticate('/auth/register', {
        'name': name.text.trim(),
        'nim': nim.text.trim(),
        'email': email.text.trim(),
        'password': password.text,
        'fakultas': faculty.text.trim(),
        'program_studi': prodi.text.trim(),
      });
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    } catch (e) {
      if (mounted) pesan(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget field(
    TextEditingController c,
    String label,
    IconData icon, {
    String? Function(String?)? validator,
    TextInputType? keyboard,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      controller: c,
      keyboardType: keyboard,
      validator: validator,
      decoration: InputDecoration(hintText: label, prefixIcon: Icon(icon)),
    ),
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AuthHeader(
              'Daftar Akun',
              'Buat akun mahasiswa untuk melapor kerusakan fasilitas.',
              Icons.person_add_alt_1,
            ),
            field(
              name,
              'Nama Lengkap',
              Icons.person_outline,
              validator: requiredField,
            ),
            field(
              nim,
              'NIM',
              Icons.school_outlined,
              keyboard: TextInputType.number,
              validator: (v) => RegExp(r'^[0-9]{5,30}$').hasMatch(v ?? '')
                  ? null
                  : 'NIM harus 5–30 digit',
            ),
            field(
              email,
              'Email Mahasiswa',
              Icons.email_outlined,
              keyboard: TextInputType.emailAddress,
              validator: emailValidator,
            ),
            field(faculty, 'Fakultas (opsional)', Icons.apartment),
            field(prodi, 'Program Studi (opsional)', Icons.school),
            TextFormField(
              controller: password,
              obscureText: hidden,
              validator: passwordValidator,
              decoration: InputDecoration(
                hintText: 'Password',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  onPressed: () => setState(() => hidden = !hidden),
                  icon: Icon(hidden ? Icons.visibility : Icons.visibility_off),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: confirm,
              obscureText: hidden,
              validator: (v) =>
                  v == password.text ? null : 'Password tidak sama',
              decoration: const InputDecoration(
                hintText: 'Konfirmasi Password',
                prefixIcon: Icon(Icons.lock_outline),
              ),
            ),
            const SizedBox(height: 14),
            const Panel(
              child: Text(
                'Gunakan identitas akademik yang benar. NIM belum diverifikasi ke sistem kampus.',
                style: TextStyle(fontSize: 12, color: AppTheme.muted),
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: busy ? null : submit,
              child: Text(busy ? 'Memproses...' : 'Daftar  →'),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.pushReplacementNamed(context, '/login'),
              child: const Text('Sudah punya akun? Masuk'),
            ),
          ],
        ),
      ),
    ),
  );
}

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});
  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final form = GlobalKey<FormState>();
  final email = TextEditingController(),
      code = TextEditingController(),
      password = TextEditingController();
  bool sent = false, busy = false;
  @override
  void dispose() {
    email.dispose();
    code.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    setState(() => busy = true);
    try {
      final api = context.read<Sesi>().api;
      if (sent) {
        await api.send('POST', '/auth/reset', {
          'email': email.text.trim(),
          'code': code.text.trim(),
          'password': password.text,
        });
        if (mounted) {
          pesan(context, 'Password diubah. Silakan login.');
          Navigator.pop(context);
        }
      } else {
        await api.send('POST', '/auth/forgot', {'email': email.text.trim()});
        if (mounted) {
          setState(() => sent = true);
          pesan(context, 'Jika akun terdaftar, kode dikirim.');
        }
      }
    } catch (e) {
      if (mounted) pesan(context, e);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AuthHeader(
              'Lupa Password?',
              'Masukkan email terdaftar untuk mengatur ulang password akun Fixora.',
              Icons.lock_reset,
            ),
            TextFormField(
              controller: email,
              enabled: !sent,
              validator: emailValidator,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                hintText: 'Email terdaftar',
                prefixIcon: Icon(Icons.email_outlined),
              ),
            ),
            if (sent) ...[
              const SizedBox(height: 12),
              TextFormField(
                controller: code,
                validator: requiredField,
                decoration: const InputDecoration(hintText: 'Kode dari email'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: password,
                validator: passwordValidator,
                obscureText: true,
                decoration: const InputDecoration(hintText: 'Password baru'),
              ),
            ],
            const SizedBox(height: 14),
            const Panel(
              child: Text(
                'Kode reset berlaku 15 menit. Jika layanan email belum tersedia, hubungi admin.',
                style: TextStyle(color: AppTheme.muted, fontSize: 12),
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: busy ? null : submit,
              child: Text(
                busy
                    ? 'Memproses...'
                    : sent
                    ? 'Simpan password'
                    : 'Kirim kode reset',
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('← Kembali ke Login'),
            ),
          ],
        ),
      ),
    ),
  );
}

class ProfileForm extends StatefulWidget {
  final bool requiredCompletion;
  const ProfileForm({super.key, this.requiredCompletion = false});
  @override
  State<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<ProfileForm> {
  final form = GlobalKey<FormState>();
  late final TextEditingController nim, faculty, prodi, phone;
  bool busy = false;
  @override
  void initState() {
    super.initState();
    final u = context.read<Sesi>().user!;
    nim = TextEditingController(text: u.nim);
    faculty = TextEditingController(text: u.fakultas);
    prodi = TextEditingController(text: u.prodi);
    phone = TextEditingController(text: u.phone);
  }

  @override
  void dispose() {
    for (final c in [nim, faculty, prodi, phone]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    setState(() => busy = true);
    try {
      await context.read<Sesi>().saveProfile({
        'nim': nim.text.trim(),
        'fakultas': faculty.text.trim(),
        'program_studi': prodi.text.trim(),
        'phone': phone.text.trim(),
      });
      if (mounted && !widget.requiredCompletion) Navigator.pop(context);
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
        widget.requiredCompletion ? 'Lengkapi Profil' : 'Edit Profil',
      ),
    ),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AuthHeader(
              'Identitas Mahasiswa',
              'Lengkapi identitas sebelum membuat laporan.',
              Icons.school_outlined,
            ),
            TextFormField(
              controller: nim,
              keyboardType: TextInputType.number,
              validator: (v) => RegExp(r'^[0-9]{5,30}$').hasMatch(v ?? '')
                  ? null
                  : 'NIM harus 5–30 digit',
              decoration: const InputDecoration(labelText: 'NIM'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: faculty,
              decoration: const InputDecoration(
                labelText: 'Fakultas (opsional)',
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: prodi,
              decoration: const InputDecoration(
                labelText: 'Program Studi (opsional)',
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: phone,
              keyboardType: TextInputType.phone,
              validator: (v) => RegExp(r'^([0-9]{5,15})?$').hasMatch(v ?? '')
                  ? null
                  : 'Nomor telepon 5–15 digit',
              decoration: const InputDecoration(
                labelText: 'Nomor telepon (opsional)',
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: busy ? null : save,
              child: const Text('Simpan Profil'),
            ),
            if (widget.requiredCompletion)
              TextButton(
                onPressed: () => context.read<Sesi>().logout(),
                child: const Text('Keluar'),
              ),
          ],
        ),
      ),
    ),
  );
}
