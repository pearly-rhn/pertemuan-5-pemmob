$ErrorActionPreference = "Stop"

Add-Type -AssemblyName System.Drawing

$projDir = "C:\Users\alifi\.gemini\antigravity\scratch\praktikum_api"
$ssDir = "$projDir\screenshots"

$csCode = @'
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;
using System.Globalization;
using System.IO;
using System.Text;

public class PdfReportBuilder2
{
    public const float PageW = 595.28f;
    public const float PageH = 841.89f;
    public const float MarginX = 36f;
    public const float ContentW = PageW - 2 * MarginX;

    private class ImageInfo
    {
        public string Name;
        public byte[] JpegBytes;
        public int Width;
        public int Height;
        public int ObjectId;
    }

    private List<StringBuilder> pages = new List<StringBuilder>();
    private StringBuilder cur;
    private Dictionary<string, ImageInfo> images = new Dictionary<string, ImageInfo>();
    private int imgCounter = 1;

    public void AddImage(string key, string path)
    {
        using (Bitmap bmp = new Bitmap(path))
        using (Bitmap rgb = new Bitmap(bmp.Width, bmp.Height, PixelFormat.Format24bppRgb))
        {
            using (Graphics g = Graphics.FromImage(rgb))
            {
                g.Clear(Color.White);
                g.DrawImage(bmp, 0, 0, bmp.Width, bmp.Height);
            }
            using (MemoryStream ms = new MemoryStream())
            {
                ImageCodecInfo jpgEncoder = GetEncoder(ImageFormat.Jpeg);
                EncoderParameters encParams = new EncoderParameters(1);
                encParams.Param[0] = new EncoderParameter(System.Drawing.Imaging.Encoder.Quality, 95L);
                rgb.Save(ms, jpgEncoder, encParams);
                images[key] = new ImageInfo
                {
                    Name = "/Im" + (imgCounter++),
                    JpegBytes = ms.ToArray(),
                    Width = rgb.Width,
                    Height = rgb.Height
                };
            }
        }
    }

    private static ImageCodecInfo GetEncoder(ImageFormat format)
    {
        foreach (ImageCodecInfo codec in ImageCodecInfo.GetImageDecoders())
        {
            if (codec.FormatID == format.Guid) return codec;
        }
        return null;
    }

    public void NewPage()
    {
        cur = new StringBuilder();
        pages.Add(cur);
    }

    private static string F(float v)
    {
        return v.ToString("0.##", CultureInfo.InvariantCulture);
    }

    private static string Esc(string s)
    {
        if (s == null) return "";
        StringBuilder sb = new StringBuilder();
        foreach (char c in s)
        {
            if (c == '\\') sb.Append("\\\\");
            else if (c == '(') sb.Append("\\(");
            else if (c == ')') sb.Append("\\)");
            else if (c == '\u2022') sb.Append("-");
            else if (c == '\u2192') sb.Append("->");
            else if (c == '\u2014' || c == '\u2013') sb.Append("-");
            else if (c >= 32 && c <= 126) sb.Append(c);
            else if (c >= 160 && c <= 255) sb.Append(c);
            else sb.Append(' ');
        }
        return sb.ToString();
    }

    public void SetFillRgb(int r, int g, int b)
    {
        cur.AppendFormat("{0} {1} {2} rg\n", F(r / 255f), F(g / 255f), F(b / 255f));
    }

    public void SetStrokeRgb(int r, int g, int b)
    {
        cur.AppendFormat("{0} {1} {2} RG\n", F(r / 255f), F(g / 255f), F(b / 255f));
    }

    public void SetLineWidth(float w)
    {
        cur.AppendFormat("{0} w\n", F(w));
    }

    public void FillRect(float x, float yTop, float w, float h, int r, int g, int b)
    {
        SetFillRgb(r, g, b);
        float pdfY = PageH - yTop - h;
        cur.AppendFormat("{0} {1} {2} {3} re f\n", F(x), F(pdfY), F(w), F(h));
    }

    public void StrokeRect(float x, float yTop, float w, float h, int r, int g, int b, float lw = 0.7f)
    {
        SetStrokeRgb(r, g, b);
        SetLineWidth(lw);
        float pdfY = PageH - yTop - h;
        cur.AppendFormat("{0} {1} {2} {3} re S\n", F(x), F(pdfY), F(w), F(h));
    }

    public void FillAndStrokeRect(float x, float yTop, float w, float h, int fr, int fg, int fb, int sr, int sg, int sb, float lw = 0.7f)
    {
        SetFillRgb(fr, fg, fb);
        SetStrokeRgb(sr, sg, sb);
        SetLineWidth(lw);
        float pdfY = PageH - yTop - h;
        cur.AppendFormat("{0} {1} {2} {3} re B\n", F(x), F(pdfY), F(w), F(h));
    }

    public void DrawText(float x, float yTopBaseline, string text, string font = "/F1", float size = 9f, int r = 30, int g = 41, int b = 59)
    {
        SetFillRgb(r, g, b);
        float pdfY = PageH - yTopBaseline;
        cur.AppendFormat("BT {0} {1} Tf {2} {3} Td ({4}) Tj ET\n", font, F(size), F(x), F(pdfY), Esc(text));
    }

    public float ApproxCharWidth(string font, float size)
    {
        if (font == "/F3" || font == "/F4") return size * 0.60f;
        if (font == "/F2") return size * 0.53f;
        return size * 0.50f;
    }

    public List<string> WrapText(string text, float maxWidth, string font = "/F1", float size = 9f)
    {
        List<string> lines = new List<string>();
        float cw = ApproxCharWidth(font, size);
        int maxChars = Math.Max(10, (int)(maxWidth / cw));
        string[] words = text.Split(new char[] { ' ' }, StringSplitOptions.RemoveEmptyEntries);
        StringBuilder line = new StringBuilder();
        foreach (string w in words)
        {
            if (line.Length == 0)
            {
                line.Append(w);
            }
            else if (line.Length + 1 + w.Length <= maxChars)
            {
                line.Append(' ').Append(w);
            }
            else
            {
                lines.Add(line.ToString());
                line.Clear();
                line.Append(w);
            }
        }
        if (line.Length > 0) lines.Add(line.ToString());
        return lines;
    }

    public float DrawParagraph(float x, float yTop, float maxWidth, string text, string font = "/F1", float size = 8.6f, float lineHeight = 11.6f, int r = 30, int g = 41, int b = 59)
    {
        List<string> lines = WrapText(text, maxWidth, font, size);
        float curY = yTop + size;
        foreach (string line in lines)
        {
            DrawText(x, curY, line, font, size, r, g, b);
            curY += lineHeight;
        }
        return curY - size + 3f;
    }

    public float DrawBullet(float x, float yTop, float maxWidth, string label, string body, float size = 8.4f, float lineHeight = 11.2f)
    {
        DrawText(x, yTop + size, "-", "/F2", size, 67, 56, 202);
        string combined = (string.IsNullOrEmpty(label) ? "" : label + " ") + body;
        List<string> lines = WrapText(combined, maxWidth - 12f, "/F1", size);
        float curY = yTop + size;
        for (int i = 0; i < lines.Count; i++)
        {
            DrawText(x + 10f, curY, lines[i], "/F1", size, 30, 41, 59);
            curY += lineHeight;
        }
        return curY - size + 2f;
    }

    public float DrawSectionHeader(float yTop, string title)
    {
        FillRect(MarginX, yTop, ContentW, 19f, 238, 242, 255);
        FillRect(MarginX, yTop, 4f, 19f, 67, 56, 202);
        DrawText(MarginX + 10f, yTop + 13.2f, title, "/F2", 10.0f, 30, 27, 75);
        return yTop + 23f;
    }

    public float DrawCodeBlock(float x, float yTop, float w, string title, string[] codeLines, float fontSize = 7.2f, float lineH = 9.2f)
    {
        float headerH = string.IsNullOrEmpty(title) ? 0f : 14f;
        float bodyH = codeLines.Length * lineH + 8f;
        float totalH = headerH + bodyH;

        if (!string.IsNullOrEmpty(title))
        {
            FillRect(x, yTop, w, headerH, 30, 41, 59);
            DrawText(x + 8f, yTop + 10.0f, title, "/F2", 7.6f, 226, 232, 240);
        }
        FillRect(x, yTop + headerH, w, bodyH, 15, 23, 42);
        StrokeRect(x, yTop, w, totalH, 51, 65, 85, 0.6f);

        float cy = yTop + headerH + 4f + fontSize;
        foreach (string line in codeLines)
        {
            DrawText(x + 8f, cy, line, "/F3", fontSize, 241, 245, 249);
            cy += lineH;
        }
        return yTop + totalH + 5f;
    }

    public float DrawScreenshotCard(float yTop, string title, string methodBadge, int br, int bg, int bb, string imgKey, string caption, float maxBoxH = 152f)
    {
        ImageInfo info = images[imgKey];
        float availW = ContentW - 16f;
        float scale = Math.Min(availW / info.Width, maxBoxH / info.Height);
        float drawW = info.Width * scale;
        float drawH = info.Height * scale;

        List<string> capLines = WrapText(caption, ContentW - 16f, "/F1", 8.0f);
        float capH = capLines.Count * 10.4f + 7f;
        float headerH = 17f;
        float imgAreaH = drawH + 8f;
        float totalH = headerH + imgAreaH + capH;

        FillAndStrokeRect(MarginX, yTop, ContentW, totalH, 255, 255, 255, 203, 213, 225, 0.8f);
        FillRect(MarginX, yTop, ContentW, headerH, 241, 245, 249);
        DrawText(MarginX + 8f, yTop + 12.0f, title, "/F2", 8.2f, 30, 27, 75);

        float badgeW = methodBadge.Length * 4.7f + 12f;
        float badgeX = MarginX + ContentW - badgeW - 6f;
        FillRect(badgeX, yTop + 2.5f, badgeW, 12f, br, bg, bb);
        DrawText(badgeX + 6f, yTop + 11.0f, methodBadge, "/F4", 7.1f, 255, 255, 255);

        float imgX = MarginX + (ContentW - drawW) / 2f;
        float imgYTop = yTop + headerH + 4f;
        float pdfImgY = PageH - imgYTop - drawH;
        cur.AppendFormat("q {0} 0 0 {1} {2} {3} cm {4} Do Q\n", F(drawW), F(drawH), F(imgX), F(pdfImgY), info.Name);
        StrokeRect(imgX, imgYTop, drawW, drawH, 226, 232, 240, 0.5f);

        float capYTop = yTop + headerH + imgAreaH;
        FillRect(MarginX, capYTop, ContentW, capH, 248, 250, 252);
        float ty = capYTop + 10.5f;
        foreach (string cl in capLines)
        {
            DrawText(MarginX + 8f, ty, cl, "/F1", 8.0f, 51, 65, 85);
            ty += 10.4f;
        }

        return yTop + totalH + 7f;
    }

    public void DrawPageFooter(int pageNum, int totalPages)
    {
        float yTop = PageH - 22f;
        FillRect(MarginX, yTop - 4f, ContentW, 0.6f, 203, 213, 225);
        DrawText(MarginX, yTop + 6f, "Laporan Praktikum Pemrograman Mobile - REST API Flutter (NIM: 20240801371 - Shafa Dhiya Raihanah)", "/F1", 7.5f, 100, 116, 139);
        string rightText = "Halaman " + pageNum + " dari " + totalPages;
        DrawText(MarginX + ContentW - 72f, yTop + 6f, rightText, "/F2", 7.5f, 67, 56, 202);
    }

    public void BuildReport(string ssDir, string outputPath)
    {
        AddImage("ss1", Path.Combine(ssDir, "01_get_dan_post_user_1816.png"));
        AddImage("ss2", Path.Combine(ssDir, "02_detail_user_1816.png"));
        AddImage("ss3", Path.Combine(ssDir, "03_put_update_user_1816.png"));
        AddImage("ss4", Path.Combine(ssDir, "04_patch_nama_user_1816.png"));
        AddImage("ss5", Path.Combine(ssDir, "05_delete_user_1816.png"));
        AddImage("ss6", Path.Combine(ssDir, "06_get_daftar_admin.png"));
        AddImage("ss7", Path.Combine(ssDir, "07_detail_admin_1109.png"));
        AddImage("ss8", Path.Combine(ssDir, "08_delete_admin_1109.png"));

        // =====================================================================
        // PAGE 1
        // =====================================================================
        NewPage();
        float y = 28f;

        FillRect(36f, y, 523.28f, 64f, 30, 27, 75);
        FillRect(36f, y + 61f, 523.28f, 3f, 129, 140, 248);
        DrawText(48f, y + 16f, "LAPORAN PRAKTIKUM PEMROGRAMAN MOBILE - PROGRAM STUDI TEKNIK INFORMATIKA", "/F2", 7.8f, 199, 210, 254);
        DrawText(48f, y + 34f, "IMPLEMENTASI REST API FLUTTER: MODEL USER & MODEL ADMIN", "/F2", 13.5f, 255, 255, 255);
        DrawText(48f, y + 50f, "Pengelolaan Data Multi-Model dengan Operasi HTTP (GET, POST, PUT, PATCH, dan DELETE) Berdasarkan NIM", "/F1", 8.8f, 224, 231, 255);
        y += 74f;

        float colW = (523.28f - 12f) / 2f;
        FillAndStrokeRect(36f, y, colW, 74f, 248, 250, 252, 203, 213, 225, 0.8f);
        FillRect(36f, y, 4f, 74f, 67, 56, 202);
        DrawText(48f, y + 14f, "IDENTITAS MAHASISWA", "/F2", 8.8f, 30, 27, 75);
        DrawText(48f, y + 28f, "Nama Mahasiswa : Shafa Dhiya Raihanah", "/F1", 8.4f, 15, 23, 42);
        DrawText(48f, y + 41f, "NIM            : 20240801371", "/F2", 8.4f, 15, 23, 42);
        DrawText(48f, y + 54f, "Program Studi  : Teknik Informatika", "/F1", 8.4f, 15, 23, 42);
        DrawText(48f, y + 67f, "Mata Kuliah    : Pemrograman Mobile", "/F1", 8.4f, 15, 23, 42);

        float rx = 36f + colW + 12f;
        FillAndStrokeRect(rx, y, colW, 74f, 248, 250, 252, 203, 213, 225, 0.8f);
        FillRect(rx, y, 4f, 74f, 67, 56, 202);
        DrawText(rx + 12f, y + 14f, "KETENTUAN ANGKA BERDASARKAN NIM", "/F2", 8.8f, 30, 27, 75);
        DrawText(rx + 12f, y + 28f, "3 Digit Terakhir NIM : 371", "/F1", 8.4f, 15, 23, 42);
        DrawText(rx + 12f, y + 41f, "Nilai N (Geser Tengah): 317 (Angka 7 digeser ke belakang)", "/F2", 8.4f, 67, 56, 202);
        DrawText(rx + 12f, y + 54f, "ID User (1499 + N)   : 1499 + 317 = 1816 (atau 1870)", "/F2", 8.4f, 15, 23, 42);
        DrawText(rx + 12f, y + 67f, "ID Admin (792 + N)   : 792 + 317  = 1109 (atau 1163)", "/F2", 8.4f, 15, 23, 42);
        y += 84f;

        y = DrawSectionHeader(y, "1. Struktur File Model dan Service yang Dibuat");
        y = DrawParagraph(36f, y, 523.28f, "Aplikasi Flutter dikembangkan secara modular dengan memisahkan file Model dan Service antara entitas User dan entitas Admin. Pemisahan ini bertujuan agar kode program terstruktur rapi, mudah dipelihara (maintainable), dan setiap kelas memiliki tanggung jawab tunggal (Single Responsibility Principle).");

        string[] treeLines = new string[] {
            "praktikum_api/",
            "|-- pubspec.yaml                  # Konfigurasi proyek Flutter & dependency package http: ^1.2.0",
            "|-- backend/",
            "|   `-- server_full.js            # REST API Server lokal Node.js (Endpoint /users dan /admins)",
            "`-- lib/",
            "    |-- config.dart               # Konstanta NIM (20240801371), Nilai N (317), ID User (1816), ID Admin (1109)",
            "    |-- main.dart                 # Implementasi UI Flutter (Tab User, Tab Admin, Detail User & Admin)",
            "    |-- models/",
            "    |   |-- user.dart             # A. Model User (properti: id, name, email, city)",
            "    |   `-- admin.dart            # B. Model Admin (properti: id, name, email, department)",
            "    `-- services/",
            "        |-- api_service.dart      # A. Service CRUD User (GET, POST, PUT, PATCH, DELETE)",
            "        |-- user_service.dart     # Alias UserService untuk operasi CRUD User",
            "        `-- admin_service.dart    # B. Service Admin (getAdmins(), getAdmin(id), deleteAdmin(id))"
        };
        y = DrawCodeBlock(36f, y, 523.28f, "Struktur Direktori Proyek Flutter (praktikum_api)", treeLines, 7.3f, 9.6f);
        y += 4f;

        y = DrawSectionHeader(y, "2. Implementasi Model User dan Model Admin");
        y = DrawParagraph(36f, y, 523.28f, "Model User mempertahankan 4 properti dari praktikum sebelumnya (id, name, email, city) beserta factory constructor User.fromJson() dan method toJson(). Model Admin dibuat pada file terpisah (lib/models/admin.dart) dengan 4 properti (id, name, email, department) dan dilengkapi Admin.fromJson() untuk mengonversi data JSON dari REST API menjadi objek Admin.");

        string[] userModelCode = new string[] {
            "class User {",
            "  final int id;",
            "  final String name;",
            "  final String email;",
            "  final String city;",
            "",
            "  User({",
            "    required this.id,",
            "    required this.name,",
            "    required this.email,",
            "    required this.city,",
            "  });",
            "",
            "  factory User.fromJson(Map<String, dynamic> json) {",
            "    return User(",
            "      id: json['id'] is int ? json['id']",
            "          : int.parse(json['id'].toString()),",
            "      name: (json['name'] ?? '').toString(),",
            "      email: (json['email'] ?? '').toString(),",
            "      city: (json['city'] ?? '').toString(),",
            "    );",
            "  }",
            "",
            "  Map<String, dynamic> toJson() => {",
            "    'id': id, 'name': name,",
            "    'email': email, 'city': city,",
            "  };",
            "}"
        };

        string[] adminModelCode = new string[] {
            "class Admin {",
            "  final int id;",
            "  final String name;",
            "  final String email;",
            "  final String department;",
            "",
            "  Admin({",
            "    required this.id,",
            "    required this.name,",
            "    required this.email,",
            "    required this.department,",
            "  });",
            "",
            "  factory Admin.fromJson(Map<String, dynamic> json) {",
            "    return Admin(",
            "      id: json['id'] is int ? json['id']",
            "          : int.parse(json['id'].toString()),",
            "      name: (json['name'] ?? '').toString(),",
            "      email: (json['email'] ?? '').toString(),",
            "      department: (json['department'] ?? '').toString(),",
            "    );",
            "  }",
            "",
            "  Map<String, dynamic> toJson() => {",
            "    'id': id, 'name': name,",
            "    'email': email, 'department': department,",
            "  };",
            "}"
        };

        DrawCodeBlock(36f, y, colW, "A. File: lib/models/user.dart", userModelCode, 7.0f, 9.2f);
        DrawCodeBlock(rx, y, colW, "B. File: lib/models/admin.dart", adminModelCode, 7.0f, 9.2f);

        // =====================================================================
        // PAGE 2
        // =====================================================================
        NewPage();
        y = 22f;

        y = DrawSectionHeader(y, "3. Proses Pengambilan Data Menggunakan GET");
        y = DrawParagraph(36f, y, 523.28f, "Proses pengambilan data dari server dilakukan secara asynchronous menggunakan method http.get() dari package http:", "/F1", 8.4f, 10.8f);
        y = DrawBullet(40f, y, 515f, "1. Mengambil Daftar Data (getUsers & getAdmins):", "Mengirim request HTTP GET ke endpoint /users dan /admins. Respons JSON berstatus 200 OK di-decode dengan jsonDecode() menjadi List<dynamic>, lalu setiap elemen dikonversi menjadi objek User atau Admin menggunakan User.fromJson() dan Admin.fromJson().", 8.2f, 10.4f);
        y = DrawBullet(40f, y, 515f, "2. Mengambil Detail Berdasarkan ID (getUser(id) & getAdmin(id)):", "Mengirim request HTTP GET ke endpoint /users/$id (ID 1816) dan /admins/$id (ID 1109). Objek JSON yang diterima dikonversi menjadi objek tunggal dan dirender menggunakan FutureBuilder pada halaman UserDetailPage dan AdminDetailPage.", 8.2f, 10.4f);

        string[] adminServiceCode = new string[] {
            "class AdminService {",
            "  final String _url = '$baseUrl/admins';",
            "  /// GET: Mengambil seluruh data Admin",
            "  Future<List<Admin>> getAdmins() async {",
            "    final response = await http.get(Uri.parse(_url));",
            "    if (response.statusCode == 200) {",
            "      final List<dynamic> data = jsonDecode(response.body) as List<dynamic>;",
            "      return data.map((json) => Admin.fromJson(json)).toList();",
            "    }",
            "    throw Exception('Gagal mengambil data Admin (${response.statusCode})');",
            "  }",
            "  /// GET: Mengambil satu data Admin berdasarkan ID",
            "  Future<Admin> getAdmin(int id) async {",
            "    final response = await http.get(Uri.parse('$_url/$id'));",
            "    if (response.statusCode == 200) {",
            "      return Admin.fromJson(jsonDecode(response.body) as Map<String, dynamic>);",
            "    }",
            "    throw Exception('Admin dengan ID $id tidak ditemukan (${response.statusCode})');",
            "  }",
            "  /// DELETE: Menghapus data Admin berdasarkan ID (Rumus: 792 + N = 1109)",
            "  Future<void> deleteAdmin(int id) async {",
            "    final response = await http.delete(Uri.parse('$_url/$id'));",
            "    if (response.statusCode != 200 && response.statusCode != 204) {",
            "      throw Exception('Gagal menghapus Admin $id (${response.statusCode})');",
            "    }",
            "  }",
            "}"
        };
        y = DrawCodeBlock(36f, y, 523.28f, "Implementasi AdminService (lib/services/admin_service.dart)", adminServiceCode, 6.7f, 7.8f);

        y = DrawSectionHeader(y, "4. Proses Penambahan, Perubahan, dan Penghapusan Data User");
        y = DrawParagraph(36f, y, 523.28f, "Seluruh operasi CRUD pada Model User dipertahankan di dalam ApiService / UserService (lib/services/api_service.dart):", "/F1", 8.4f, 10.8f);
        y = DrawBullet(40f, y, 515f, "POST (createUser):", "Menambahkan User baru dengan mengirimkan request http.post ke /users berisikan body JSON dari user.toJson() menggunakan ID User hasil perhitungan NIM yaitu 1499 + 317 = 1816 (Nama: Shafa Dhiya Raihanah, Email: shafa.317@student.ac.id, City: bekasi).", 8.2f, 10.4f);
        y = DrawBullet(40f, y, 515f, "PUT (updateUser):", "Memperbarui nama dan email User pada ID 1816 melalui request http.put ke /users/1816 dengan payload JSON {'name': name, 'email': email} (diuji menjadi Name: Shafa Raihanah, Email: Hana@student.ac.id).", 8.2f, 10.4f);
        y = DrawBullet(40f, y, 515f, "PATCH (patchUserName):", "Memperbarui sebagian data (hanya properti name) melalui request http.patch ke /users/1816 dengan menambahkan sufiks ' - Flutter Developer' sehingga nama User menjadi 'Shafa Raihanah - Flutter Developer'.", 8.2f, 10.4f);
        y = DrawBullet(40f, y, 515f, "DELETE (deleteUser):", "Menghapus data User berdasarkan ID melalui request http.delete ke endpoint /users/1816.", 8.2f, 10.4f);

        string[] userServiceCode = new string[] {
            "/// POST: Menambahkan User baru berdasarkan ID dari NIM (1499 + 317 = 1816)",
            "Future<User> createUser(User user) async {",
            "  final response = await http.post(Uri.parse(_url), headers: _headers, body: jsonEncode(user.toJson()));",
            "  if (response.statusCode == 200 || response.statusCode == 201) return User.fromJson(jsonDecode(response.body));",
            "  throw Exception('Gagal menambahkan User (${response.statusCode})');",
            "}",
            "/// PUT: Memperbarui nama dan email User berdasarkan ID",
            "Future<User> updateUser(int id, String name, String email, {String? city}) async {",
            "  final payload = {'name': name, 'email': email, if (city != null) 'city': city};",
            "  final response = await http.put(Uri.parse('$_url/$id'), headers: _headers, body: jsonEncode(payload));",
            "  if (response.statusCode == 200) return User.fromJson(jsonDecode(response.body));",
            "  throw Exception('Gagal memperbarui (PUT) User $id');",
            "}",
            "/// PATCH: Memperbarui nama User dengan menambahkan teks ' - Flutter Developer'",
            "Future<User> patchUserName(int id, {String? currentName}) async {",
            "  final baseName = currentName ?? (await getUser(id)).name;",
            "  final updatedName = baseName.endsWith(' - Flutter Developer') ? baseName : '$baseName - Flutter Developer';",
            "  final response = await http.patch(Uri.parse('$_url/$id'), headers: _headers, body: jsonEncode({'name': updatedName}));",
            "  if (response.statusCode == 200) return User.fromJson(jsonDecode(response.body));",
            "  throw Exception('Gagal memperbarui (PATCH) nama User $id');",
            "}",
            "/// DELETE: Menghapus User berdasarkan ID",
            "Future<void> deleteUser(int id) async {",
            "  final response = await http.delete(Uri.parse('$_url/$id'));",
            "  if (response.statusCode != 200 && response.statusCode != 204) throw Exception('Gagal menghapus User $id');",
            "}"
        };
        y = DrawCodeBlock(36f, y, 523.28f, "Implementasi POST, PUT, PATCH, dan DELETE pada ApiService / UserService", userServiceCode, 6.6f, 7.7f);

        y = DrawSectionHeader(y, "5. Proses Penghapusan Data Admin");
        y = DrawParagraph(36f, y, 523.28f, "Penghapusan data Admin diimplementasikan pada method AdminService.deleteAdmin(int id) di file lib/services/admin_service.dart. Berdasarkan ketentuan rumus ID Admin = 792 + N dengan nilai N = 317 (dari NIM 20240801371), penghapusan dilakukan pada ID Admin 1109. Saat tombol Hapus Admin (ID: 1109) ditekan, aplikasi memanggil http.delete ke endpoint /admins/1109. Setelah server mengembalikan status 200 OK, aplikasi menampilkan SnackBar konfirmasi dan memanggil ulang getAdmins() untuk memperbarui daftar Admin di layar.", "/F1", 8.3f, 10.6f);

        // =====================================================================
        // PAGE 3
        // =====================================================================
        NewPage();
        y = 28f;

        y = DrawSectionHeader(y, "6. Tampilan Akhir Aplikasi dan Hasil Pengujian Setiap Fitur");
        y = DrawParagraph(36f, y, 523.28f, "Seluruh fitur pada tampilan Flutter telah diuji terhadap endpoint REST API lokal (http://localhost:3000) menggunakan perhitungan NIM 20240801371 (N = 317, ID User = 1816, ID Admin = 1109). Berikut adalah tabel ringkasan pengujian beserta dokumentasi screenshot:");

        float thH = 18f;
        FillRect(36f, y, 523.28f, thH, 30, 27, 75);
        DrawText(40f,  y + 12.5f, "No", "/F2", 7.8f, 255, 255, 255);
        DrawText(60f,  y + 12.5f, "Fitur yang Diuji", "/F2", 7.8f, 255, 255, 255);
        DrawText(175f, y + 12.5f, "Method & Endpoint", "/F2", 7.8f, 255, 255, 255);
        DrawText(280f, y + 12.5f, "Data / Parameter Uji (N=317)", "/F2", 7.8f, 255, 255, 255);
        DrawText(445f, y + 12.5f, "Hasil & Status", "/F2", 7.8f, 255, 255, 255);
        y += thH;

        string[][] rows = new string[][] {
            new string[] { "1", "GET & POST User Baru", "GET & POST /users", "id: 1816, Shafa Dhiya Raihanah", "Berhasil (201 Created)" },
            new string[] { "2", "GET Detail User", "GET /users/1816", "id = 1816 (1499 + 317)", "Berhasil (200 OK)" },
            new string[] { "3", "PUT Update User", "PUT /users/1816", "Shafa Raihanah, Hana@student.ac.id", "Berhasil (200 OK)" },
            new string[] { "4", "PATCH Nama User", "PATCH /users/1816", "+ ' - Flutter Developer'", "Berhasil (200 OK)" },
            new string[] { "5", "DELETE User", "DELETE /users/1816", "id = 1816", "Berhasil (200 OK)" },
            new string[] { "6", "GET Daftar Admin", "GET /admins", "getAdmins()", "Berhasil (200 OK)" },
            new string[] { "7", "GET Detail Admin", "GET /admins/1109", "id = 1109 (792 + 317)", "Berhasil (200 OK)" },
            new string[] { "8", "DELETE Admin", "DELETE /admins/1109", "deleteAdmin(1109)", "Berhasil (200 OK)" }
        };

        for (int i = 0; i < rows.Length; i++)
        {
            string[] r = rows[i];
            float rh = 15.5f;
            int bgR = (i % 2 == 0) ? 248 : 255;
            int bgG = (i % 2 == 0) ? 250 : 255;
            int bgB = (i % 2 == 0) ? 252 : 255;
            FillAndStrokeRect(36f, y, 523.28f, rh, bgR, bgG, bgB, 203, 213, 225, 0.5f);
            DrawText(42f,  y + 11f, r[0], "/F2", 7.6f, 30, 41, 59);
            DrawText(60f,  y + 11f, r[1], "/F2", 7.6f, 30, 41, 59);
            DrawText(175f, y + 11f, r[2], "/F3", 7.4f, 67, 56, 202);
            DrawText(280f, y + 11f, r[3], "/F1", 7.5f, 30, 41, 59);
            DrawText(445f, y + 11f, r[4], "/F2", 7.5f, 22, 101, 52);
            y += rh;
        }
        y += 10f;

        y = DrawScreenshotCard(
            y,
            "Gambar 1. Tampilan Daftar User (GET) & Penambahan User Baru Berdasarkan ID NIM (POST ID: 1816)",
            "GET & POST /users", 22, 163, 74,
            "ss1",
            "Penjelasan: Tampilan Tab Daftar User menampilkan seluruh data User hasil pemanggilan getUsers(). Setelah dilakukan operasi POST dengan ID User dari NIM (1499 + 317 = 1816), User baru atas nama Shafa Dhiya Raihanah (shafa.317@student.ac.id - bekasi) berhasil ditambahkan ke daftar dengan SnackBar 'POST Berhasil: User ID 1816 (Shafa Dhiya Raihanah) ditambahkan'.",
            190f
        );

        y = DrawScreenshotCard(
            y,
            "Gambar 2. Tampilan Detail User Berdasarkan ID (GET /users/1816)",
            "GET /users/1816", 2, 132, 199,
            "ss2",
            "Penjelasan: Saat item User ID 1816 dipilih, aplikasi memanggil getUser(1816) ke endpoint GET /users/1816 dan menampilkan halaman Detail User (ID: 1816) yang memuat properti id (1816), name (Shafa Dhiya Raihanah), email (shafa.317@student.ac.id), dan city (bekasi) beserta tombol operasi PUT, PATCH, dan DELETE.",
            190f
        );

        // =====================================================================
        // PAGE 4
        // =====================================================================
        NewPage();
        y = 28f;

        y = DrawSectionHeader(y, "6.1 Dokumentasi Pengujian Perubahan & Penghapusan Data User (PUT, PATCH, DELETE)");

        y = DrawScreenshotCard(
            y,
            "Gambar 3. Hasil Pembaruan Nama dan Email User Menggunakan PUT (PUT /users/1816)",
            "PUT /users/1816", 217, 119, 6,
            "ss3",
            "Penjelasan: Pengujian method updateUser(1816, 'Shafa Raihanah', 'Hana@student.ac.id') mengirimkan request HTTP PUT ke /users/1816. Terlihat pada halaman Detail User (ID: 1816), properti Name berhasil diperbarui menjadi 'Shafa Raihanah' dan Email menjadi 'Hana@student.ac.id' disertai notifikasi 'PUT Berhasil: Nama & email User 1816 diperbarui'.",
            178f
        );

        y = DrawScreenshotCard(
            y,
            "Gambar 4. Hasil Pembaruan Nama User Menggunakan PATCH (+ ' - Flutter Developer')",
            "PATCH /users/1816", 124, 58, 237,
            "ss4",
            "Penjelasan: Pengujian method patchUserName(1816) mengirimkan request HTTP PATCH ke /users/1816 untuk memperbarui nama User dengan menambahkan teks ' - Flutter Developer'. Terlihat properti Name berubah menjadi 'Shafa Raihanah - Flutter Developer' dengan notifikasi SnackBar 'PATCH Berhasil: Nama menjadi Shafa Raihanah - Flutter Developer'.",
            178f
        );

        y = DrawScreenshotCard(
            y,
            "Gambar 5. Hasil Penghapusan Data User Berdasarkan ID (DELETE /users/1816)",
            "DELETE /users/1816", 220, 38, 38,
            "ss5",
            "Penjelasan: Pengujian method deleteUser(1816) mengirimkan request HTTP DELETE ke /users/1816. Data User dengan ID 1816 berhasil dihapus dari server, halaman kembali ke Tab Daftar User dengan notifikasi 'DELETE Berhasil: User ID 1816 telah dihapus', dan item User ID 1816 tidak lagi ditampilkan pada daftar.",
            178f
        );

        // =====================================================================
        // PAGE 5
        // =====================================================================
        NewPage();
        y = 26f;

        y = DrawSectionHeader(y, "6.2 Dokumentasi Pengujian Model & Service Admin (GET List, GET Detail, DELETE)");

        y = DrawScreenshotCard(
            y,
            "Gambar 6. Tampilan Daftar Admin Menggunakan Method getAdmins() (GET /admins)",
            "GET /admins", 2, 132, 199,
            "ss6",
            "Penjelasan: Pada Tab Daftar Admin, method AdminService.getAdmins() mengambil seluruh data Admin dari endpoint GET /admins dan mengonversinya menjadi objek Admin melalui Admin.fromJson(). Terlihat data Admin dengan ID 1109 (rumus 792 + 317 = 1109) atas nama 'Admin NIM 317 (Shafa)' pada departemen 'Sistem Informasi' tampil di dalam daftar.",
            148f
        );

        y = DrawScreenshotCard(
            y,
            "Gambar 7. Tampilan Detail Admin Berdasarkan ID Menggunakan getAdmin(1109) (GET /admins/1109)",
            "GET /admins/1109", 2, 132, 199,
            "ss7",
            "Penjelasan: Pengujian method AdminService.getAdmin(1109) mengambil satu data Admin berdasarkan ID 1109 dari endpoint GET /admins/1109. Halaman Detail Admin (ID: 1109) menampilkan secara lengkap properti id (1109), name (Admin NIM 317 (Shafa)), email (admin317@mail.com), dan department (Sistem Informasi) beserta tombol Hapus Admin (ID: 1109).",
            148f
        );

        y = DrawScreenshotCard(
            y,
            "Gambar 8. Hasil Penghapusan Data Admin Berdasarkan ID Menggunakan deleteAdmin(1109)",
            "DELETE /admins/1109", 220, 38, 38,
            "ss8",
            "Penjelasan: Pengujian method AdminService.deleteAdmin(1109) mengirimkan request HTTP DELETE ke /admins/1109 (sesuai rumus ID Admin = 792 + 317 = 1109). Data Admin ID 1109 berhasil dihapus dari server, daftar Admin diperbarui secara otomatis sehingga Admin ID 1109 hilang dari daftar, dan tampil notifikasi 'DELETE Berhasil: Admin ID 1109 telah dihapus'.",
            148f
        );

        FillAndStrokeRect(36f, y, 523.28f, 48f, 238, 242, 255, 165, 180, 252, 0.8f);
        FillRect(36f, y, 4f, 48f, 67, 56, 202);
        DrawText(46f, y + 12f, "KESIMPULAN PRAKTIKUM", "/F2", 8.5f, 30, 27, 75);
        DrawParagraph(46f, y + 15.5f, 503f, "Seluruh spesifikasi praktikum telah berhasil diimplementasikan dan diuji menggunakan NIM 20240801371 (Nilai N = 317, ID User = 1816, ID Admin = 1109). Pemisahan file Model (user.dart & admin.dart) dan Service (api_service.dart / user_service.dart & admin_service.dart) membuat pengelolaan operasi CRUD User (GET, POST, PUT, PATCH, DELETE) dan pengelolaan data Admin (getAdmins, getAdmin, deleteAdmin) berjalan terstruktur dan sesuai fungsinya.", "/F1", 7.8f, 10.0f, 30, 41, 59);

        Save(outputPath);
    }

    public void Save(string outputPath)
    {
        for (int i = 0; i < pages.Count; i++)
        {
            cur = pages[i];
            DrawPageFooter(i + 1, pages.Count);
        }

        using (FileStream fs = new FileStream(outputPath, FileMode.Create, FileAccess.Write))
        {
            Action<string> writeStr = (s) =>
            {
                byte[] b = Encoding.GetEncoding("ISO-8859-1").GetBytes(s);
                fs.Write(b, 0, b.Length);
            };

            writeStr("%PDF-1.4\n%\xE2\xE3\xCF\xD3\n");

            int nextId = 8;
            foreach (var kv in images)
            {
                kv.Value.ObjectId = nextId++;
            }

            List<int> pageObjIds = new List<int>();
            List<int> contentObjIds = new List<int>();
            for (int i = 0; i < pages.Count; i++)
            {
                pageObjIds.Add(nextId++);
                contentObjIds.Add(nextId++);
            }

            int totalObjects = nextId - 1;
            long[] objOffsets = new long[totalObjects + 1];

            objOffsets[1] = fs.Position;
            writeStr("1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n");

            objOffsets[2] = fs.Position;
            StringBuilder kids = new StringBuilder();
            foreach (int pid in pageObjIds) kids.AppendFormat("{0} 0 R ", pid);
            writeStr(string.Format("2 0 obj\n<< /Type /Pages /Kids [ {0}] /Count {1} >>\nendobj\n", kids.ToString(), pages.Count));

            string[] fontNames = new string[] { "Helvetica", "Helvetica-Bold", "Courier", "Courier-Bold", "Helvetica-Oblique" };
            for (int i = 0; i < 5; i++)
            {
                int fid = 3 + i;
                objOffsets[fid] = fs.Position;
                writeStr(string.Format("{0} 0 obj\n<< /Type /Font /Subtype /Type1 /BaseFont /{1} /Encoding /WinAnsiEncoding >>\nendobj\n", fid, fontNames[i]));
            }

            foreach (var kv in images)
            {
                ImageInfo img = kv.Value;
                objOffsets[img.ObjectId] = fs.Position;
                writeStr(string.Format("{0} 0 obj\n<< /Type /XObject /Subtype /Image /Width {1} /Height {2} /ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /DCTDecode /Length {3} >>\nstream\n",
                    img.ObjectId, img.Width, img.Height, img.JpegBytes.Length));
                fs.Write(img.JpegBytes, 0, img.JpegBytes.Length);
                writeStr("\nendstream\nendobj\n");
            }

            StringBuilder xobjDict = new StringBuilder();
            foreach (var kv in images)
            {
                xobjDict.AppendFormat("{0} {1} 0 R ", kv.Value.Name, kv.Value.ObjectId);
            }
            string resources = string.Format("<< /Font << /F1 3 0 R /F2 4 0 R /F3 5 0 R /F4 6 0 R /F5 7 0 R >> /XObject << {0}>> >>", xobjDict.ToString());

            for (int i = 0; i < pages.Count; i++)
            {
                int pid = pageObjIds[i];
                int cid = contentObjIds[i];
                byte[] contentBytes = Encoding.GetEncoding("ISO-8859-1").GetBytes(pages[i].ToString());

                objOffsets[pid] = fs.Position;
                writeStr(string.Format("{0} 0 obj\n<< /Type /Page /Parent 2 0 R /MediaBox [0 0 {1} {2}] /Resources {3} /Contents {4} 0 R >>\nendobj\n",
                    pid, F(PageW), F(PageH), resources, cid));

                objOffsets[cid] = fs.Position;
                writeStr(string.Format("{0} 0 obj\n<< /Length {1} >>\nstream\n", cid, contentBytes.Length));
                fs.Write(contentBytes, 0, contentBytes.Length);
                writeStr("\nendstream\nendobj\n");
            }

            long xrefPos = fs.Position;
            writeStr(string.Format("xref\n0 {0}\n0000000000 65535 f \n", totalObjects + 1));
            for (int i = 1; i <= totalObjects; i++)
            {
                writeStr(string.Format("{0:0000000000} 00000 n \n", objOffsets[i]));
            }
            writeStr(string.Format("trailer\n<< /Size {0} /Root 1 0 R >>\nstartxref\n{1}\n%%EOF\n", totalObjects + 1, xrefPos));
        }
    }
}
'@

Add-Type -TypeDefinition $csCode -ReferencedAssemblies System.Drawing

$pdfPath1 = "$projDir\20240801371_Shafa Dhiya Raihanah_Laporan_Praktikum_REST_API.pdf"
$pdfPath2 = "$projDir\Laporan_Praktikum_REST_API_20240801371.pdf"
$pdfPath3 = "C:\Users\alifi\.gemini\antigravity\scratch\20240801371_Shafa Dhiya Raihanah_Laporan_Praktikum_REST_API.pdf"

$pdf = New-Object PdfReportBuilder2
$pdf.BuildReport($ssDir, $pdfPath1)

Copy-Item -Path $pdfPath1 -Destination $pdfPath2 -Force
Copy-Item -Path $pdfPath1 -Destination $pdfPath3 -Force

Get-Item $pdfPath1, $pdfPath2, $pdfPath3 | Select-Object FullName, Length
