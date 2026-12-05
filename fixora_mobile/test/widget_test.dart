import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:fixora_mobile/main.dart';
import 'package:fixora_mobile/state/sesi.dart';
import 'package:fixora_mobile/models/pengguna.dart';

void main() {
  Widget app(Sesi sesi) =>
      ChangeNotifierProvider.value(value: sesi, child: const FixoraApp());
  testWidgets('Welcome dan navigasi login', (tester) async {
    final sesi = Sesi()..loading = false;
    addTearDown(sesi.dispose);
    await tester.pumpWidget(app(sesi));
    expect(find.text('Masuk'), findsOneWidget);
    expect(find.text('Daftar'), findsOneWidget);
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();
    expect(find.text('Selamat Datang Kembali'), findsOneWidget);
    final button = find.widgetWithText(ElevatedButton, 'Masuk  →');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('Email tidak valid'), findsOneWidget);
  });
  test('Nama pengguna berasal dari response, bukan hardcoded', () {
    final u = Pengguna.fromJson({
      'id': 1,
      'name': 'Budi Uji',
      'role': 'user',
      'profile_complete': true,
    });
    expect(u.name, 'Budi Uji');
    expect(u.profileComplete, true);
  });
}
