import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../config/api_config.dart';
import '../models/pengguna.dart';
import '../services/api_client.dart';
import '../data/fixora_repository.dart';

class Sesi extends ChangeNotifier {
  final ApiClient api;
  final FlutterSecureStorage storage;
  late final FixoraRepository repository = FixoraRepository(api);
  Sesi({ApiClient? api, FlutterSecureStorage? storage})
    : api = api ?? ApiClient(),
      storage = storage ?? const FlutterSecureStorage();
  Pengguna? user;
  bool loading = true;
  String? startupError;
  Future<void> restore() async {
    loading = true;
    startupError = null;
    notifyListeners();
    try {
      api.token = await storage.read(key: 'fixora_jwt');
      if (api.token != null)
        user = Pengguna.fromJson(
          Map<String, dynamic>.from(await api.get('/auth/me') as Map),
        );
    } on ApiException catch (e) {
      if (e.status == 401 || e.status == 403) {
        await storage.delete(key: 'fixora_jwt');
        api.token = null;
        user = null;
      } else {
        startupError = e.toString();
      }
    } catch (e) {
      startupError = e.toString();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> authenticate(
    String endpoint,
    Map<String, dynamic> fields,
  ) async {
    final data = Map<String, dynamic>.from(
      await api.send('POST', endpoint, fields) as Map,
    );
    final token = data['access_token'] as String;
    final account = Pengguna.fromJson(
      Map<String, dynamic>.from(data['user'] as Map),
    );
    await storage.write(key: 'fixora_jwt', value: token);
    api.token = token;
    user = account;
    notifyListeners();
  }

  Future<String> _googleToken() async {
    if (ApiConfig.googleClientId.isEmpty)
      throw const ApiException('Google Client ID belum dikonfigurasi.', 503);
    final google = GoogleSignIn(
      serverClientId: ApiConfig.googleClientId,
      scopes: ['email'],
    );
    await google.signOut();
    final account = await google.signIn();
    if (account == null)
      throw const ApiException('Login Google dibatalkan.', 400);
    final auth = await account.authentication;
    if (auth.idToken == null)
      throw const ApiException('Google ID token tidak tersedia.', 400);
    return auth.idToken!;
  }

  Future<void> googleLogin() async =>
      authenticate('/auth/google', {'id_token': await _googleToken()});
  Future<void> linkGoogle() async {
    await api.send('POST', '/auth/google/link', {
      'id_token': await _googleToken(),
    });
    await refresh();
  }

  Future<void> refresh() async {
    user = Pengguna.fromJson(
      Map<String, dynamic>.from(await api.get('/auth/me') as Map),
    );
    notifyListeners();
  }

  Future<void> saveProfile(Map<String, dynamic> fields) async {
    user = Pengguna.fromJson(
      Map<String, dynamic>.from(
        await api.send('PUT', '/auth/profile', fields) as Map,
      ),
    );
    notifyListeners();
  }

  Future<void> logout() async {
    // Local logout always clears the stored JWT; server revocation is attempted.
    try {
      if (api.token != null) await api.send('POST', '/auth/logout', {});
    } catch (_) {
      /* Offline tokens expire server-side. */
    } finally {
      await storage.delete(key: 'fixora_jwt');
      api.token = null;
      user = null;
      startupError = null;
      PaintingBinding.instance.imageCache.clear();
      PaintingBinding.instance.imageCache.clearLiveImages();
      notifyListeners();
    }
  }

  @override
  void dispose() {
    api.client.close();
    super.dispose();
  }
}
