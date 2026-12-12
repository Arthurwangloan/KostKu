import 'package:flutter/material.dart';

import '../../../core/constants/api_constants.dart';
import '../../../services/api_service.dart';
import '../../../services/storage_service.dart';
import 'admin_tenant_form_screen.dart';

class AdminTenantsScreen extends StatefulWidget {
  const AdminTenantsScreen({super.key});

  @override
  State<AdminTenantsScreen> createState() =>
      _AdminTenantsScreenState();
}

class _AdminTenantsScreenState extends State<AdminTenantsScreen> {
  final ApiService _apiService = ApiService();
  final StorageService _storageService = StorageService();

  late Future<List<dynamic>> _tenantsFuture;

  @override
  void initState() {
    super.initState();
    _tenantsFuture = _loadTenants();
  }

  Future<List<dynamic>> _loadTenants() async {
    final token = await _storageService.getToken();

    if (token == null) {
      throw Exception('Sesi login tidak ditemukan.');
    }

    final response = await _apiService.get(
      ApiConstants.tenants,
      token: token,
    );

    final data = response['data'];

    if (data is List) {
      return data;
    }

    throw Exception('Format data penghuni tidak valid.');
  }

  void _refreshTenants() {
    setState(() {
      _tenantsFuture = _loadTenants();
    });
  }

  Future<void> _openTenantForm({
    Map<String, dynamic>? tenant,
  }) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => AdminTenantFormScreen(
          tenant: tenant,
        ),
      ),
    );

    if (result == true && mounted) {
      _refreshTenants();
    }
  }

  Future<void> _deleteTenant(Map<String, dynamic> tenant) async {
    final user = tenant['user'] as Map<String, dynamic>? ?? {};
    final name = user['name']?.toString() ?? 'Penghuni';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Penghuni'),
        content: Text(
          'Apakah kamu yakin ingin menghapus penghuni $name?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final token = await _storageService.getToken();

      if (token == null) {
        throw Exception('Sesi login tidak ditemukan.');
      }

      await _apiService.delete(
        '${ApiConstants.tenants}/${tenant['id']}',
        token: token,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Penghuni berhasil dihapus.'),
          backgroundColor: Colors.green,
        ),
      );

      _refreshTenants();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menghapus penghuni: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _tenantCard(Map<String, dynamic> tenant) {
    final user = tenant['user'] as Map<String, dynamic>? ?? {};

    final name = user['name']?.toString() ?? '-';
    final email = user['email']?.toString() ?? '-';
    final phone = tenant['phone']?.toString() ?? '-';
    final identityNumber =
        tenant['identity_number']?.toString() ?? '-';
    final address = tenant['address']?.toString() ?? '-';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  child: Icon(Icons.person),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        email,
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            _infoRow(Icons.phone, 'Telepon', phone),
            const SizedBox(height: 8),
            _infoRow(Icons.badge, 'Nomor Identitas', identityNumber),
            const SizedBox(height: 8),
            _infoRow(Icons.location_on, 'Alamat', address),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton.icon(
                  onPressed: () {
                    _openTenantForm(tenant: tenant);
                  },
                  icon: const Icon(Icons.edit, size: 18),
                  label: const Text('Edit'),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: () => _deleteTenant(tenant),
                  icon: const Icon(Icons.delete, size: 18),
                  label: const Text('Hapus'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: Colors.blueGrey),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            '$label: $value',
            style: const TextStyle(fontSize: 13),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Penghuni'),
        actions: [
          IconButton(
            onPressed: _refreshTenants,
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat ulang',
          ),
        ],
      ),
      body: FutureBuilder<List<dynamic>>(
        future: _tenantsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.red,
                      size: 48,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Gagal memuat data penghuni.\n${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: _refreshTenants,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            );
          }

          final tenants = snapshot.data ?? [];

          if (tenants.isEmpty) {
            return RefreshIndicator(
              onRefresh: () async => _refreshTenants(),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 140),
                  Icon(
                    Icons.people_outline,
                    size: 64,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 12),
                  Center(
                    child: Text('Belum ada data penghuni.'),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async => _refreshTenants(),
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: tenants.length,
              itemBuilder: (context, index) {
                final tenant = Map<String, dynamic>.from(
                  tenants[index] as Map,
                );

                return _tenantCard(tenant);
              },
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openTenantForm(),
        icon: const Icon(Icons.person_add),
        label: const Text('Tambah Penghuni'),
      ),
    );
  }

  @override
  void dispose() {
    _apiService.dispose();
    super.dispose();
  }
}