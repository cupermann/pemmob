import '../services/api_client.dart';
import '../models/laporan.dart';

class FixoraRepository {
  final ApiClient api;
  FixoraRepository(this.api);
  Future<Map<String, dynamic>> dashboard() async =>
      Map<String, dynamic>.from(await api.get('/student/dashboard') as Map);
  Future<List<Laporan>> reports({
    String status = '',
    String query = '',
    int offset = 0,
  }) async {
    final path = Uri(
      path: '/student/reports',
      queryParameters: {
        'offset': '$offset',
        'limit': '50',
        if (status.isNotEmpty) 'status': status,
        if (query.isNotEmpty) 'q': query,
      },
    ).toString();
    return (await api.get(path) as List)
        .map((x) => Laporan(Map<String, dynamic>.from(x as Map)))
        .toList();
  }

  Future<List<Map<String, dynamic>>> options(String path) async =>
      (await api.get(path) as List)
          .map((x) => Map<String, dynamic>.from(x as Map))
          .toList();
  Future<Laporan> detail(String path) async =>
      Laporan(Map<String, dynamic>.from(await api.get(path) as Map));
  Future<Map<String, dynamic>> create(
    Map<String, String> fields,
    String file,
  ) async => Map<String, dynamic>.from(
    await api.upload('/student/reports', fields, file) as Map,
  );
  Future<List<Laporan>> tasks({int offset = 0}) async =>
      (await api.get('/technician/assignments?offset=$offset&limit=50') as List)
          .map((x) => Laporan(Map<String, dynamic>.from(x as Map)))
          .toList();
  Future<void> progress(
    int id,
    String catatan,
    String file,
    bool complete,
  ) async {
    await api.upload(
      '/technician/assignments/$id/${complete ? 'complete' : 'progress'}',
      {'catatan': catatan},
      file,
    );
  }
}
