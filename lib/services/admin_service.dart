import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config.dart';
import '../models/admin.dart';

class AdminService {
  final String _url = '$baseUrl/admins';

  /// Helper untuk mengekstrak payload jika API membungkus respons dalam key 'data'
  dynamic _extractData(String body) {
    final decoded = jsonDecode(body);
    if (decoded is Map<String, dynamic> && decoded.containsKey('data')) {
      return decoded['data'];
    }
    return decoded;
  }

  /// GET: Mengambil seluruh data Admin
  Future<List<Admin>> getAdmins() async {
    final response = await http.get(Uri.parse(_url));
    if (response.statusCode == 200) {
      final List<dynamic> data = _extractData(response.body) as List<dynamic>;
      return data.map((json) => Admin.fromJson(json)).toList();
    } else {
      throw Exception('Gagal mengambil data Admin (${response.statusCode})');
    }
  }

  /// GET: Mengambil satu data Admin berdasarkan ID
  Future<Admin> getAdmin(int id) async {
    final response = await http.get(Uri.parse('$_url/$id'));
    if (response.statusCode == 200) {
      final Map<String, dynamic> data =
          _extractData(response.body) as Map<String, dynamic>;
      return Admin.fromJson(data);
    } else {
      throw Exception('Admin dengan ID $id tidak ditemukan (${response.statusCode})');
    }
  }

  /// DELETE: Menghapus data Admin berdasarkan ID
  Future<void> deleteAdmin(int id) async {
    final response = await http.delete(Uri.parse('$_url/$id'));
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Gagal menghapus Admin $id (${response.statusCode})');
    }
  }
}
