/// Konfigurasi NIM & Endpoint REST API
/// NIM Mahasiswa: 20240801371
/// Tiga digit terakhir NIM: 371
/// Angka tengah (7) digeser ke belakang: 317

/// Nilai N versi aturan geser angka tengah (371 -> 317)
const int nGeser = 317;
const int userIdGeser = 1499 + nGeser; // 1816
const int adminIdGeser = 792 + nGeser; // 1109

/// Nilai N versi 3 digit terakhir asli (mengikuti pola penjumlahan contoh soal: 371)
const int nAsli = 371;
const int userIdAsli = 1499 + nAsli; // 1870
const int adminIdAsli = 792 + nAsli; // 1163

/// Default yang digunakan (N = 317 sesuai instruksi geser angka tengah ke belakang)
const int n = nGeser; // 317
const int userId = userIdGeser; // 1816
const int adminId = adminIdGeser; // 1109

/// Base URL REST API Node.js (port 3000)
/// - Gunakan 'http://localhost:3000' untuk Flutter Web (Chrome) / Windows Desktop / iOS Simulator
/// - Gunakan 'http://10.0.2.2:3000' untuk Android Emulator
const String baseUrl = 'http://localhost:3000';
