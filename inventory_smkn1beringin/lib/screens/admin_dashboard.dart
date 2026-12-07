import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../models/item_model.dart';
import 'login_screen.dart';

class AdminDashboardPage extends StatefulWidget {
  final bool isSuperAdmin;

  const AdminDashboardPage({super.key, required this.isSuperAdmin});

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  int selectedTab = 0;

  static const pink = Color(0xFFFF69B4);
  static const mauve = Color(0xFFAD3675);

  // IP SERVER LAPTOP
  static const String serverUrl = 'http://192.168.1.98:4545';

  // DATA PERSETUJUAN DARI SERVER
  List<Map<String, dynamic>> pendingAccounts = [];

  bool isLoadingAccounts = false;
  bool isApproving = false;

  @override
  void initState() {
    super.initState();

    if (widget.isSuperAdmin) {
      loadPendingAccounts();
    }
  }

  // ======================================================
  // MENGAMBIL AKUN DARI SERVER
  // GET /accounts
  // ======================================================

  Future<void> loadPendingAccounts({bool showError = true}) async {
    if (!mounted) return;

    setState(() {
      isLoadingAccounts = true;
    });

    try {
      final response = await http
          .get(Uri.parse('$serverUrl/accounts'))
          .timeout(const Duration(seconds: 15));

      if (response.statusCode != 200) {
        throw Exception('Gagal mengambil data akun.');
      }

      final decoded = jsonDecode(response.body);

      if (decoded is! List) {
        throw const FormatException(
          'Format data akun dari server tidak valid.',
        );
      }

      final accounts = decoded
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .where((account) => account['approvalStatus'] == 'Menunggu')
          .toList();

      if (!mounted) return;

      setState(() {
        pendingAccounts = accounts;
      });
    } catch (e) {
      if (!mounted) return;

      if (showError) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mengambil akun dari server: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          isLoadingAccounts = false;
        });
      }
    }
  }

  // ======================================================
  // MENYETUJUI AKUN
  // PUT /accounts
  // ======================================================

  Future<void> approveAccount(Map<String, dynamic> account) async {
    if (!widget.isSuperAdmin || isApproving) return;

    final username = account['username']?.toString() ?? '';

    if (username.isEmpty) return;

    setState(() {
      isApproving = true;
    });

    try {
      final response = await http
          .put(
            Uri.parse('$serverUrl/accounts'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'username': username,
              'approvalStatus': 'Disetujui',
            }),
          )
          .timeout(const Duration(seconds: 15));

      dynamic decoded;

      try {
        decoded = jsonDecode(response.body);
      } catch (_) {
        decoded = {};
      }

      if (response.statusCode == 200 &&
          decoded is Map &&
          decoded['status'] == 'success') {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Akun $username berhasil disetujui.'),
            backgroundColor: Colors.green,
          ),
        );

        // Ambil ulang data akun dari server.
        await loadPendingAccounts(showError: true);
      } else {
        if (!mounted) return;

        final message = decoded is Map ? decoded['message']?.toString() : null;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message ?? 'Persetujuan akun gagal.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Tidak dapat menghubungi server: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isApproving = false;
        });
      }
    }
  }

  // ======================================================
  // LOGOUT
  // ======================================================

  void logout() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Konfirmasi Logout',
          style: TextStyle(color: mauve, fontWeight: FontWeight.bold),
        ),
        content: const Text('Apakah Anda yakin ingin keluar?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: pink,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(dialogContext);

              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginPage()),
                (route) => false,
              );
            },
            child: const Text('Ya, Keluar'),
          ),
        ],
      ),
    );
  }

  // ======================================================
  // DETAIL ITEM
  // ======================================================

  void showItemDetail(TaskItem item) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          item.name,
          style: const TextStyle(color: mauve, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Kategori: ${item.category}'),
            const SizedBox(height: 8),
            Text('Status: ${item.status}'),
            const SizedBox(height: 8),
            Text('Deskripsi: ${item.description}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  // ======================================================
  // HALAMAN UTAMA
  // ======================================================

  @override
  Widget build(BuildContext context) {
    final items = ItemStore.items;
    final isSuper = widget.isSuperAdmin;

    return Scaffold(
      appBar: AppBar(
        title: Text(isSuper ? 'Super Admin Dashboard' : 'Admin Dashboard'),
        actions: [
          if (isSuper)
            IconButton(
              tooltip: 'Refresh akun',
              onPressed: isLoadingAccounts ? null : () => loadPendingAccounts(),
              icon: const Icon(Icons.refresh),
            ),
          IconButton(
            onPressed: logout,
            tooltip: 'Logout',
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFFFF7FA), Color(0xFFFFE0ED), Color(0xFFF3E5F5)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.admin_panel_settings_rounded,
                    color: mauve,
                    size: 42,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isSuper
                              ? 'Selamat Datang, Super Admin!'
                              : 'Selamat Datang, Admin!',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: mauve,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          isSuper
                              ? 'Kelola akun dan pantau data aplikasi.'
                              : 'Pantau data Task & Inventory.',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // STATISTIK
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  if (isSuper) ...[
                    Expanded(
                      child: _statCard(
                        'Menunggu Persetujuan',
                        '${pendingAccounts.length}',
                        Icons.people_alt_rounded,
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: _statCard(
                      'Total Item',
                      '${items.length}',
                      Icons.inventory_2_rounded,
                    ),
                  ),
                ],
              ),
            ),

            // MENU SUPER ADMIN
            if (isSuper)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(child: _tabButton('Persetujuan Akun', 0)),
                    const SizedBox(width: 10),
                    Expanded(child: _tabButton('Data Item', 1)),
                  ],
                ),
              ),

            // MENU ADMIN BIASA
            if (!isSuper)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Data Task & Inventory',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: mauve,
                  ),
                ),
              ),

            Expanded(
              child: isSuper && selectedTab == 0
                  ? _buildApprovalList(pendingAccounts)
                  : _buildItemList(items),
            ),
          ],
        ),
      ),
    );
  }

  // ======================================================
  // KARTU STATISTIK
  // ======================================================

  Widget _statCard(String title, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: pink, size: 28),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: mauve,
            ),
          ),
          Text(title, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }

  // ======================================================
  // TOMBOL TAB
  // ======================================================

  Widget _tabButton(String title, int index) {
    final selected = selectedTab == index;

    return ElevatedButton(
      onPressed: () {
        setState(() {
          selectedTab = index;
        });

        if (index == 0) {
          loadPendingAccounts();
        }
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: selected ? pink : Colors.white,
        foregroundColor: selected ? Colors.white : mauve,
        padding: const EdgeInsets.symmetric(vertical: 14),
      ),
      child: Text(title, textAlign: TextAlign.center),
    );
  }

  // ======================================================
  // DAFTAR PERSETUJUAN AKUN DARI SERVER
  // ======================================================

  Widget _buildApprovalList(List<Map<String, dynamic>> accounts) {
    if (!widget.isSuperAdmin) {
      return const SizedBox.shrink();
    }

    if (isLoadingAccounts && accounts.isEmpty) {
      return const Center(child: CircularProgressIndicator(color: pink));
    }

    if (accounts.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.people_outline, color: mauve, size: 55),
            const SizedBox(height: 10),
            const Text(
              'Tidak ada akun yang menunggu persetujuan.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => loadPendingAccounts(),
              icon: const Icon(Icons.refresh),
              label: const Text('Muat Ulang'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: pink,
      onRefresh: loadPendingAccounts,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: accounts.length,
        itemBuilder: (context, index) {
          final account = accounts[index];

          final username = account['username']?.toString() ?? '-';

          final role = account['role']?.toString() ?? '-';

          return Card(
            color: Colors.white,
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFFFE0ED),
                child: Icon(Icons.person, color: mauve),
              ),
              title: Text(
                username,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text('Role: $role\nStatus: Menunggu'),
              isThreeLine: true,
              trailing: IconButton(
                tooltip: 'Setujui akun',
                onPressed: isApproving ? null : () => approveAccount(account),
                icon: const Icon(
                  Icons.check_circle,
                  color: Colors.green,
                  size: 30,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ======================================================
  // DAFTAR ITEM
  // ======================================================

  Widget _buildItemList(List<TaskItem> items) {
    if (items.isEmpty) {
      return const Center(child: Text('Belum ada data item.'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];

        return Card(
          color: Colors.white,
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: Color(0xFFFFE0ED),
              child: Icon(Icons.inventory_2_rounded, color: mauve),
            ),
            title: Text(item.name),
            subtitle: Text('${item.category} • ${item.status}'),
            trailing: IconButton(
              tooltip: 'Lihat detail',
              onPressed: () => showItemDetail(item),
              icon: const Icon(Icons.visibility, color: mauve),
            ),
            onTap: () => showItemDetail(item),
          ),
        );
      },
    );
  }
}
