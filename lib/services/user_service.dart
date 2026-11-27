import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config.dart';
import '../models/user.dart';

class UserService {
  static const Map<String, String> _headers = {
    'Content-Type': 'application/json',
  };

  final String _url = '$baseUrl/users';

  /// Helper untuk mengekstrak payload jika API membungkus respons dalam key 'data'
  dynamic _extractData(String body) {
    final decoded = jsonDecode(body);
    if (decoded is Map<String, dynamic> && decoded.containsKey('data')) {
      return decoded['data'];
    }
    return decoded;
  }

  /// GET: Mengambil seluruh daftar User
  Future<List<User>> getUsers() async {
    final response = await http.get(Uri.parse(_url));
    if (response.statusCode == 200) {
      final List<dynamic> data = _extractData(response.body) as List<dynamic>;
      return data.map((json) => User.fromJson(json)).toList();
    } else {
      throw Exception('Gagal mengambil daftar User (${response.statusCode})');
    }
  }

  /// GET: Mengambil satu data User berdasarkan ID
  Future<User> getUser(int id) async {
    final response = await http.get(Uri.parse('$_url/$id'));
    if (response.statusCode == 200) {
      final Map<String, dynamic> data =
          _extractData(response.body) as Map<String, dynamic>;
      return User.fromJson(data);
    } else {
      throw Exception('User dengan ID $id tidak ditemukan (${response.statusCode})');
    }
  }

  /// POST: Menambahkan User baru berdasarkan ID dari NIM
  Future<User> createUser(User user) async {
    final response = await http.post(
      Uri.parse(_url),
      headers: _headers,
      body: jsonEncode(user.toJson()),
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      final Map<String, dynamic> data =
          _extractData(response.body) as Map<String, dynamic>;
      return User.fromJson(data);
    } else {
      throw Exception('Gagal menambahkan User (${response.statusCode})');
    }
  }

  /// PUT: Memperbarui nama dan email User berdasarkan ID
  Future<User> updateUser(int id, String name, String email, {String? city}) async {
    final payload = <String, dynamic>{
      'name': name,
      'email': email,
      if (city != null) 'city': city,
    };
    final response = await http.put(
      Uri.parse('$_url/$id'),
      headers: _headers,
      body: jsonEncode(payload),
    );
    if (response.statusCode == 200) {
      final Map<String, dynamic> data =
          _extractData(response.body) as Map<String, dynamic>;
      return User.fromJson(data);
    } else {
      throw Exception('Gagal memperbarui (PUT) User $id (${response.statusCode})');
    }
  }

  /// PATCH: Memperbarui nama User dengan menambahkan teks " - Flutter Developer"
  Future<User> patchUserName(int id, {String? currentName}) async {
    final baseName = currentName ?? (await getUser(id)).name;
    final updatedName = baseName.endsWith(' - Flutter Developer')
        ? baseName
        : '$baseName - Flutter Developer';

    final response = await http.patch(
      Uri.parse('$_url/$id'),
      headers: _headers,
      body: jsonEncode({'name': updatedName}),
    );
    if (response.statusCode == 200) {
      final Map<String, dynamic> data =
          _extractData(response.body) as Map<String, dynamic>;
      return User.fromJson(data);
    } else {
      throw Exception('Gagal memperbarui (PATCH) nama User $id (${response.statusCode})');
    }
  }

  /// DELETE: Menghapus User berdasarkan ID
  Future<void> deleteUser(int id) async {
    final response = await http.delete(Uri.parse('$_url/$id'));
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Gagal menghapus User $id (${response.statusCode})');
    }
  }
}
