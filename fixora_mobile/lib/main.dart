import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'config/app_theme.dart';
import 'state/sesi.dart';
import 'pages/auth/auth_pages.dart';
import 'pages/mahasiswa/beranda_page.dart';
import 'pages/mahasiswa/laporan_pages.dart';
import 'pages/teknisi/teknisi_pages.dart';
import 'widgets/common.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ChangeNotifierProvider(
      create: (_) => Sesi()..restore(),
      child: const FixoraApp(),
    ),
  );
}

class FixoraApp extends StatelessWidget {
  const FixoraApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Fixora',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.lightTheme,
    home: const SessionGate(),
    routes: {
      '/login': (_) => const LoginPage(),
      '/register': (_) => const RegisterPage(),
      '/forgot-password': (_) => const ForgotPasswordPage(),
    },
  );
}

class SessionGate extends StatelessWidget {
  const SessionGate({super.key});
  @override
  Widget build(BuildContext context) {
    final sesi = context.watch<Sesi>();
    if (sesi.loading)
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (sesi.startupError != null)
      return Scaffold(
        body: SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ErrorPanel(sesi.startupError!, sesi.restore),
              TextButton(
                onPressed: sesi.logout,
                child: const Text('Kembali ke Login'),
              ),
            ],
          ),
        ),
      );
    final u = sesi.user;
    if (u == null) return const WelcomePage();
    if (!u.profileComplete) return const ProfileForm(requiredCompletion: true);
    return HomeShell(key: ValueKey(u.id), technician: u.role == 'teknisi');
  }
}

class HomeShell extends StatefulWidget {
  final bool technician;
  const HomeShell({super.key, required this.technician});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int index = 0;
  @override
  Widget build(BuildContext context) {
    final tech = widget.technician;
    final page = index == 0
        ? (tech
              ? const TugasPage()
              : BerandaPage(onHistory: () => setState(() => index = 1)))
        : (!tech && index == 1 ? const RiwayatPage() : const ProfilPage());
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: !tech && index == 1
            ? const Text('Riwayat Laporan')
            : const Brand(),
        actions: [
          IconButton(
            tooltip: 'Pemberitahuan',
            onPressed: () => pesan(context, 'Belum ada pemberitahuan baru.'),
            icon: const Icon(Icons.notifications_none),
          ),
          IconButton(
            tooltip: 'Profil',
            onPressed: () => setState(() => index = tech ? 1 : 2),
            icon: const CircleAvatar(
              radius: 16,
              backgroundColor: AppTheme.primary,
              child: Icon(Icons.person_outline, color: Colors.white, size: 20),
            ),
          ),
          const SizedBox(width: 9),
        ],
      ),
      body: SafeArea(top: false, child: page),
      bottomNavigationBar: NavigationBar(
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFE4EAFF),
        selectedIndex: index,
        onDestinationSelected: (v) => setState(() => index = v),
        destinations: [
          NavigationDestination(
            icon: Icon(tech ? Icons.handyman_outlined : Icons.home_outlined),
            label: tech ? 'Tugas' : 'Beranda',
          ),
          if (!tech)
            const NavigationDestination(
              icon: Icon(Icons.description_outlined),
              label: 'Riwayat',
            ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
