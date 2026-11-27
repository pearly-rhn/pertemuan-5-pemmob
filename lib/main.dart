import 'package:flutter/material.dart';
import 'config.dart';
import 'models/admin.dart';
import 'models/user.dart';
import 'services/admin_service.dart';
import 'services/user_service.dart';

void main() {
  runApp(const PraktikumApiApp());
}

class PraktikumApiApp extends StatelessWidget {
  const PraktikumApiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Praktikum REST API - NIM 20240801371',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // true = menggunakan N hasil geser angka tengah (317 -> User 1816, Admin 1109)
  // false = menggunakan 3 digit terakhir asli (371 -> User 1870, Admin 1163)
  bool _useShiftedN = true;

  int get _activeN => _useShiftedN ? nGeser : nAsli;
  int get _activeUserId => _useShiftedN ? userIdGeser : userIdAsli;
  int get _activeAdminId => _useShiftedN ? adminIdGeser : adminIdAsli;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Praktikum REST API (NIM: 20240801371)',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              Text(
                'N = $_activeN  |  ID User = $_activeUserId  |  ID Admin = $_activeAdminId',
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ),
          actions: [
            PopupMenuButton<bool>(
              tooltip: 'Pilih perhitungan N',
              icon: const Icon(Icons.calculate_outlined),
              onSelected: (val) => setState(() => _useShiftedN = val),
              itemBuilder: (context) => [
                CheckedPopupMenuItem(
                  value: true,
                  checked: _useShiftedN,
                  child: const Text('N = 317 (Geser Tengah: User 1816, Admin 1109)'),
                ),
                CheckedPopupMenuItem(
                  value: false,
                  checked: !_useShiftedN,
                  child: const Text('N = 371 (3 Digit Asli: User 1870, Admin 1163)'),
                ),
              ],
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.person), text: 'Daftar User'),
              Tab(icon: Icon(Icons.admin_panel_settings), text: 'Daftar Admin'),
            ],
          ),
        ),
        body: Column(
          children: [
            Container(
              width: double.infinity,
              color: Colors.indigo.shade50,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text(
                    'Mode Nilai N:',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
                  ),
                  ChoiceChip(
                    label: const Text(
                      'N = 317 (Geser Tengah: User 1816, Admin 1109)',
                      style: TextStyle(fontSize: 12),
                    ),
                    selected: _useShiftedN,
                    onSelected: (_) => setState(() => _useShiftedN = true),
                  ),
                  ChoiceChip(
                    label: const Text(
                      'N = 371 (3 Digit Asli: User 1870, Admin 1163)',
                      style: TextStyle(fontSize: 12),
                    ),
                    selected: !_useShiftedN,
                    onSelected: (_) => setState(() => _useShiftedN = false),
                  ),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  UserTab(targetUserId: _activeUserId, activeN: _activeN),
                  AdminTab(targetAdminId: _activeAdminId, activeN: _activeN),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void showSnack(BuildContext context, String message, {bool isError = false}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      backgroundColor: isError ? Colors.red.shade700 : Colors.indigo.shade700,
      behavior: SnackBarBehavior.floating,
    ),
  );
}

// ============================================================================
// TAB 1: USER (GET List, GET Detail, POST, PUT, PATCH, DELETE)
// ============================================================================
class UserTab extends StatefulWidget {
  final int targetUserId;
  final int activeN;

  const UserTab({
    super.key,
    required this.targetUserId,
    required this.activeN,
  });

  @override
  State<UserTab> createState() => _UserTabState();
}

class _UserTabState extends State<UserTab> {
  final UserService _userService = UserService();
  final TextEditingController _searchIdController = TextEditingController();
  late Future<List<User>> _usersFuture;

  @override
  void initState() {
    super.initState();
    _usersFuture = _userService.getUsers();
  }

  @override
  void dispose() {
    _searchIdController.dispose();
    super.dispose();
  }

  void _refreshUsers() {
    setState(() {
      _usersFuture = _userService.getUsers();
    });
  }

  Future<void> _handlePostUser() async {
    final nameCtrl = TextEditingController(text: 'Shafa Dhiya Raihanah');
    final emailCtrl = TextEditingController(text: 'shafa.${widget.activeN}@student.ac.id');
    final cityCtrl = TextEditingController(text: 'Jakarta');

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('POST User Baru (ID: ${widget.targetUserId})'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Name'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: emailCtrl,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: cityCtrl,
                decoration: const InputDecoration(labelText: 'City'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Simpan (POST)'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final newUser = User(
        id: widget.targetUserId,
        name: nameCtrl.text.trim(),
        email: emailCtrl.text.trim(),
        city: cityCtrl.text.trim(),
      );
      final created = await _userService.createUser(newUser);
      if (!mounted) return;
      showSnack(context, 'POST Berhasil: User ID ${created.id} (${created.name}) ditambahkan');
      _refreshUsers();
    } catch (e) {
      if (!mounted) return;
      showSnack(context, '$e', isError: true);
    }
  }

  void _openUserDetail(int id) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => UserDetailPage(userId: id)),
    );
    _refreshUsers();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _handlePostUser,
        icon: const Icon(Icons.person_add),
        label: Text('POST User (ID ${widget.targetUserId})'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchIdController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Cari Detail User berdasarkan ID (contoh: ${widget.targetUserId})',
                      isDense: true,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.tonalIcon(
                  onPressed: () {
                    final id = int.tryParse(_searchIdController.text.trim()) ??
                        widget.targetUserId;
                    _openUserDetail(id);
                  },
                  icon: const Icon(Icons.search),
                  label: const Text('Detail'),
                ),
                IconButton(
                  tooltip: 'Muat Ulang (GET)',
                  onPressed: _refreshUsers,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<User>>(
              future: _usersFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.error_outline, size: 48, color: Colors.red),
                          const SizedBox(height: 8),
                          Text(
                            '${snapshot.error}',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton.icon(
                            onPressed: _refreshUsers,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Coba Lagi'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final users = snapshot.data ?? [];
                if (users.isEmpty) {
                  return const Center(child: Text('Belum ada data User.'));
                }

                return RefreshIndicator(
                  onRefresh: () async => _refreshUsers(),
                  child: ListView.separated(
                    padding: const EdgeInsets.only(bottom: 88, top: 8),
                    itemCount: users.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final user = users[index];
                      final isNimId = user.id == userIdGeser || user.id == userIdAsli;
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor:
                              isNimId ? Colors.indigo : Colors.grey.shade300,
                          foregroundColor:
                              isNimId ? Colors.white : Colors.black87,
                          child: Text('${user.id}'),
                        ),
                        title: Text(
                          user.name,
                          style: TextStyle(
                            fontWeight:
                                isNimId ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                        subtitle: Text('${user.email} • ${user.city}'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _openUserDetail(user.id),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class UserDetailPage extends StatefulWidget {
  final int userId;

  const UserDetailPage({super.key, required this.userId});

  @override
  State<UserDetailPage> createState() => _UserDetailPageState();
}

class _UserDetailPageState extends State<UserDetailPage> {
  final UserService _userService = UserService();
  late Future<User> _userFuture;

  @override
  void initState() {
    super.initState();
    _userFuture = _userService.getUser(widget.userId);
  }

  void _reloadDetail() {
    setState(() {
      _userFuture = _userService.getUser(widget.userId);
    });
  }

  Future<void> _handlePut(User current) async {
    final nameCtrl = TextEditingController(text: current.name);
    final emailCtrl = TextEditingController(text: current.email);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('PUT Update User (ID: ${current.id})'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Nama Baru'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: emailCtrl,
              decoration: const InputDecoration(labelText: 'Email Baru'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Update (PUT)'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _userService.updateUser(
        current.id,
        nameCtrl.text.trim(),
        emailCtrl.text.trim(),
        city: current.city,
      );
      if (!mounted) return;
      showSnack(context, 'PUT Berhasil: Nama & email User ${current.id} diperbarui');
      _reloadDetail();
    } catch (e) {
      if (!mounted) return;
      showSnack(context, '$e', isError: true);
    }
  }

  Future<void> _handlePatch(User current) async {
    try {
      final updated = await _userService.patchUserName(
        current.id,
        currentName: current.name,
      );
      if (!mounted) return;
      showSnack(context, 'PATCH Berhasil: Nama menjadi "${updated.name}"');
      _reloadDetail();
    } catch (e) {
      if (!mounted) return;
      showSnack(context, '$e', isError: true);
    }
  }

  Future<void> _handleDelete(User current) async {
    try {
      await _userService.deleteUser(current.id);
      if (!mounted) return;
      showSnack(context, 'DELETE Berhasil: User ID ${current.id} telah dihapus');
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      showSnack(context, '$e', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Detail User (ID: ${widget.userId})'),
      ),
      body: FutureBuilder<User>(
        future: _userFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('${snapshot.error}', textAlign: TextAlign.center),
              ),
            );
          }

          final user = snapshot.data!;
          return Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Card(
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ID User: ${user.id}',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const Divider(),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.badge_outlined),
                          title: const Text('Name'),
                          subtitle: Text(user.name),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.email_outlined),
                          title: const Text('Email'),
                          subtitle: Text(user.email),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.location_city_outlined),
                          title: const Text('City'),
                          subtitle: Text(user.city),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Operasi REST API User:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: () => _handlePut(user),
                      icon: const Icon(Icons.edit),
                      label: const Text('PUT (Ubah Nama & Email)'),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () => _handlePatch(user),
                      icon: const Icon(Icons.auto_fix_high),
                      label: const Text('PATCH (+ Flutter Developer)'),
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red.shade700,
                      ),
                      onPressed: () => _handleDelete(user),
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('DELETE User'),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ============================================================================
// TAB 2: ADMIN (getAdmins, getAdmin(id), deleteAdmin(id))
// ============================================================================
class AdminTab extends StatefulWidget {
  final int targetAdminId;
  final int activeN;

  const AdminTab({
    super.key,
    required this.targetAdminId,
    required this.activeN,
  });

  @override
  State<AdminTab> createState() => _AdminTabState();
}

class _AdminTabState extends State<AdminTab> {
  final AdminService _adminService = AdminService();
  final TextEditingController _adminIdController = TextEditingController();
  late Future<List<Admin>> _adminsFuture;

  @override
  void initState() {
    super.initState();
    _adminsFuture = _adminService.getAdmins();
  }

  @override
  void dispose() {
    _adminIdController.dispose();
    super.dispose();
  }

  void _refreshAdmins() {
    setState(() {
      _adminsFuture = _adminService.getAdmins();
    });
  }

  Future<void> _deleteAdminById(int id) async {
    try {
      await _adminService.deleteAdmin(id);
      if (!mounted) return;
      showSnack(context, 'DELETE Berhasil: Admin ID $id telah dihapus');
      _refreshAdmins();
    } catch (e) {
      if (!mounted) return;
      showSnack(context, '$e', isError: true);
    }
  }

  void _openAdminDetail(int id) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AdminDetailPage(adminId: id)),
    );
    _refreshAdmins();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _adminIdController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText:
                          'ID Admin (792 + ${widget.activeN} = ${widget.targetAdminId})',
                      isDense: true,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.tonalIcon(
                  onPressed: () {
                    final id = int.tryParse(_adminIdController.text.trim()) ??
                        widget.targetAdminId;
                    _openAdminDetail(id);
                  },
                  icon: const Icon(Icons.visibility),
                  label: const Text('Detail'),
                ),
                const SizedBox(width: 6),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.red.shade700,
                  ),
                  onPressed: () {
                    final id = int.tryParse(_adminIdController.text.trim()) ??
                        widget.targetAdminId;
                    _deleteAdminById(id);
                  },
                  icon: const Icon(Icons.delete),
                  label: Text('Hapus ${widget.targetAdminId}'),
                ),
                IconButton(
                  tooltip: 'Muat Ulang (GET)',
                  onPressed: _refreshAdmins,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Admin>>(
              future: _adminsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.error_outline, size: 48, color: Colors.red),
                          const SizedBox(height: 8),
                          Text(
                            '${snapshot.error}',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton.icon(
                            onPressed: _refreshAdmins,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Coba Lagi'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final admins = snapshot.data ?? [];
                if (admins.isEmpty) {
                  return const Center(child: Text('Belum ada data Admin.'));
                }

                return RefreshIndicator(
                  onRefresh: () async => _refreshAdmins(),
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: admins.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final admin = admins[index];
                      final isNimAdmin =
                          admin.id == adminIdGeser || admin.id == adminIdAsli;
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor:
                              isNimAdmin ? Colors.indigo : Colors.grey.shade300,
                          foregroundColor:
                              isNimAdmin ? Colors.white : Colors.black87,
                          child: Text('${admin.id}'),
                        ),
                        title: Text(
                          admin.name,
                          style: TextStyle(
                            fontWeight: isNimAdmin
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                        subtitle: Text('${admin.email} • Dept: ${admin.department}'),
                        trailing: IconButton(
                          tooltip: 'Hapus Admin ${admin.id}',
                          icon: const Icon(Icons.delete_outline, color: Colors.red),
                          onPressed: () => _deleteAdminById(admin.id),
                        ),
                        onTap: () => _openAdminDetail(admin.id),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class AdminDetailPage extends StatelessWidget {
  final int adminId;

  const AdminDetailPage({super.key, required this.adminId});

  @override
  Widget build(BuildContext context) {
    final AdminService adminService = AdminService();

    return Scaffold(
      appBar: AppBar(
        title: Text('Detail Admin (ID: $adminId)'),
      ),
      body: FutureBuilder<Admin>(
        future: adminService.getAdmin(adminId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('${snapshot.error}', textAlign: TextAlign.center),
              ),
            );
          }

          final admin = snapshot.data!;
          return Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Card(
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ID Admin: ${admin.id}',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const Divider(),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.badge_outlined),
                          title: const Text('Name'),
                          subtitle: Text(admin.name),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.email_outlined),
                          title: const Text('Email'),
                          subtitle: Text(admin.email),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.apartment_outlined),
                          title: const Text('Department'),
                          subtitle: Text(admin.department),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.red.shade700,
                  ),
                  onPressed: () async {
                    try {
                      await adminService.deleteAdmin(admin.id);
                      if (!context.mounted) return;
                      showSnack(
                        context,
                        'DELETE Berhasil: Admin ID ${admin.id} telah dihapus',
                      );
                      Navigator.pop(context);
                    } catch (e) {
                      if (!context.mounted) return;
                      showSnack(context, '$e', isError: true);
                    }
                  },
                  icon: const Icon(Icons.delete),
                  label: Text('Hapus Admin (ID: ${admin.id})'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
