# Laporan Hasil Praktikum REST API Flutter (Model User & Model Admin)

## Identitas & Perhitungan Variabel NIM
- **Nama Mahasiswa:** Shafa Dhiya Raihanah
- **NIM:** `20240801371`
- **Tiga Digit Terakhir NIM:** `371`
- **Nilai `N` (Angka tengah `7` digeser ke belakang):** `371` $\rightarrow$ **`317`**

> **Catatan Perhitungan ID (Disiapkan 2 Versi Sesuai Contoh & Rumus Soal):**
> 1. **Menggunakan Rumus `N = 317` (Hasil Geser Angka Tengah ke Belakang):**
>    - **Nilai N:** `317`
>    - **ID User:** `1499 + 317` = **`1816`**
>    - **ID Admin (`792 + N`):** `792 + 317` = **`1109`**
> 2. **Menggunakan Tiga Digit Terakhir Asli (`371`, Mengikuti Pola Angka Penjumlahan Contoh Soal):**
>    - **Tiga Digit Terakhir:** `371`
>    - **ID User:** `1499 + 371` = **`1870`**
>    - **ID Admin:** `792 + 371` = **`1163`**

---

## D. Penjelasan Hasil Praktikum

### 1. Struktur File Model dan Service yang Dibuat
Aplikasi Flutter diorganisasikan dengan memisahkan kode berdasarkan tanggung jawabnya (**Model**, **Service**, **Konfigurasi**, dan **UI/View**) agar bersih dan mudah dipelihara:

```text
praktikum_api/
├── backend/
│   ├── package.json
│   └── server.js                  # REST API Server Node.js (/users & /admins)
├── lib/
│   ├── config.dart                # Konstanta NIM, Nilai N, ID User, ID Admin, dan baseUrl
│   ├── main.dart                  # Tampilan utama (Tab User, Tab Admin, Detail User & Admin)
│   ├── models/
│   │   ├── user.dart              # Model User (id, name, email, city)
│   │   └── admin.dart             # Model Admin (id, name, email, department)
│   └── services/
│       ├── api_service.dart       # ApiService HTTP untuk CRUD User (GET, POST, PUT, PATCH, DELETE)
│       ├── user_service.dart      # Alias/Service UserService untuk CRUD User
│       └── admin_service.dart     # Service HTTP untuk Admin (getAdmins, getAdmin, deleteAdmin)
└── pubspec.yaml
```

### 2. Implementasi Model User dan Model Admin
- **Model `User` (`lib/models/user.dart`)**:
  Memiliki 4 properti utama yaitu `id` (`int`), `name` (`String`), `email` (`String`), dan `city` (`String`). Dilengkapi dengan factory constructor `User.fromJson(Map<String, dynamic> json)` untuk mendeserialisasi respons JSON dari REST API menjadi objek `User`, serta method `toJson()` untuk mengubah objek `User` menjadi Map ketika dikirim melalui request `POST`.
- **Model `Admin` (`lib/models/admin.dart`)**:
  Memiliki 4 properti sesuai spesifikasi tugas yaitu `id` (`int`), `name` (`String`), `email` (`String`), dan `department` (`String`). Dilengkapi dengan `Admin.fromJson(Map<String, dynamic> json)` untuk mengonversi data JSON dari endpoint `/admins` menjadi objek `Admin`.

### 3. Proses Pengambilan Data Menggunakan GET
Pengambilan data dilakukan secara asynchronous menggunakan package `http` (`http.get`):
- **Daftar User (`UserService.getUsers()`) & Daftar Admin (`AdminService.getAdmins()`)**:
  Mengirimkan HTTP `GET` ke `$baseUrl/users` dan `$baseUrl/admins`. Jika status code `200 OK`, string JSON di-decode menggunakan `jsonDecode()` menjadi `List<dynamic>`, kemudian setiap elemen dipetakan menggunakan `.map((json) => User.fromJson(json)).toList()` dan `.map((json) => Admin.fromJson(json)).toList()`. Pada antarmuka Flutter, hasil `Future` dirender menggunakan widget `FutureBuilder` di dalam `ListView`.
- **Detail User (`UserService.getUser(id)`) & Detail Admin (`AdminService.getAdmin(id)`)**:
  Mengirimkan HTTP `GET` ke `$baseUrl/users/$id` dan `$baseUrl/admins/$id`. Respons objek JSON tunggal dikonversi dengan `User.fromJson()` atau `Admin.fromJson()` lalu ditampilkan pada halaman `UserDetailPage` dan `AdminDetailPage`.

### 4. Proses Penambahan, Perubahan, dan Penghapusan Data User
Seluruh operasi perubahan data User diimplementasikan di dalam `lib/services/user_service.dart`:
- **POST (`createUser`)**: Mengirimkan request `http.post` ke `$baseUrl/users` dengan header `'Content-Type': 'application/json'` dan body JSON berisi `id` hasil perhitungan NIM (`1816` untuk `N=317` atau `1870` untuk `371`), `name` (`Shafa Dhiya Raihanah`), `email`, dan `city`.
- **PUT (`updateUser`)**: Mengirimkan request `http.put` ke `$baseUrl/users/$id` dengan body JSON yang memperbarui nilai `name` dan `email` User secara menyeluruh.
- **PATCH (`patchUserName`)**: Mengirimkan request `http.patch` ke `$baseUrl/users/$id` untuk memperbarui sebagian field, yaitu hanya properti `name` dengan menambahkan sufiks `" - Flutter Developer"` di belakang nama User saat ini (contoh: `"Shafa Dhiya Raihanah - Flutter Developer"`).
- **DELETE (`deleteUser`)**: Mengirimkan request `http.delete` ke `$baseUrl/users/$id` untuk menghapus data User berdasarkan ID dari server, lalu memperbarui daftar User pada tampilan.

### 5. Proses Penghapusan Data Admin
Penghapusan data Admin diimplementasikan pada `AdminService.deleteAdmin(int id)` di file `lib/services/admin_service.dart`:
- Method `deleteAdmin(id)` memanggil `http.delete(Uri.parse('$_url/$id'))` ke endpoint `/admins/$id`.
- Sesuai ketentuan rumus **ID Admin = `792 + N`**, penghapusan dilakukan terhadap ID Admin **`1109`** (`792 + 317`) atau **`1163`** (`792 + 371`).
- Jika server mengembalikan status code `200` atau `204`, aplikasi menampilkan notifikasi `SnackBar` bahwa Admin berhasil dihapus dan memuat ulang daftar Admin (`getAdmins()`).

### 6. Tampilan Akhir Aplikasi dan Hasil Pengujian Setiap Fitur
Aplikasi menggunakan `DefaultTabController` dengan 2 tab utama (**Daftar User** dan **Daftar Admin**), kolom pencarian/akses cepat berdasarkan ID di bagian atas, serta halaman Detail untuk User dan Admin.

| No | Fitur yang Diuji | Endpoint & Method | Parameter / Data Uji | Hasil Pengujian | Status |
| :-: | :--- | :--- | :--- | :--- | :-: |
| 1 | **GET Daftar User** | `GET /users` | - | Menampilkan seluruh daftar User (`id`, `name`, `email`, `city`) pada Tab User. | Berhasil (200 OK) |
| 2 | **POST User Baru (ID NIM)** | `POST /users` | `id: 1816` (atau `1870`), `name: "Shafa Dhiya Raihanah"`, `email: "shafa.317@student.ac.id"`, `city: "Jakarta"` | User baru dengan ID dari NIM berhasil ditambahkan dan muncul di daftar User. | Berhasil (201 Created) |
| 3 | **GET Detail User** | `GET /users/1816` | `id = 1816` (atau `1870`) | Menampilkan halaman Detail User berisi ID, Name, Email, dan City secara lengkap. | Berhasil (200 OK) |
| 4 | **PUT Update User** | `PUT /users/1816` | `name` & `email` diperbarui | Nama dan email User pada ID `1816` berhasil diperbarui di halaman detail dan daftar. | Berhasil (200 OK) |
| 5 | **PATCH Nama User** | `PATCH /users/1816` | `{"name": "Shafa Dhiya Raihanah - Flutter Developer"}` | Nama User bertambah teks ` - Flutter Developer` di belakangnya. | Berhasil (200 OK) |
| 6 | **DELETE User** | `DELETE /users/1816` | `id = 1816` (atau `1870`) | Data User ID `1816` terhapus dari server dan hilang dari daftar User. | Berhasil (200 OK) |
| 7 | **GET Daftar Admin** | `GET /admins` | - | Menampilkan seluruh daftar Admin (`id`, `name`, `email`, `department`) pada Tab Admin. | Berhasil (200 OK) |
| 8 | **GET Detail Admin** | `GET /admins/1109` | `id = 1109` (`792 + 317`) / `1163` (`792 + 371`) | Menampilkan halaman Detail Admin berisi ID, Name, Email, dan Department. | Berhasil (200 OK) |
| 9 | **DELETE Admin** | `DELETE /admins/1109` | `id = 1109` (`792 + 317`) / `1163` (`792 + 371`) | Data Admin dengan ID `1109` / `1163` berhasil dihapus dari server dan daftar Admin diperbarui. | Berhasil (200 OK) |
