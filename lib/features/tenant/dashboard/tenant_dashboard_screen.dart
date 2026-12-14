import 'package:flutter/material.dart';

import '../bills/tenant_bills_screen.dart';
import '../payments/tenant_payments_screen.dart';
import '../complaints/tenant_complaints_screen.dart';

import '../../../core/constants/api_constants.dart';
import '../../../services/api_service.dart';
import '../../../services/storage_service.dart';

class TenantDashboardScreen extends StatefulWidget {
  final Map<String, dynamic> user;

  const TenantDashboardScreen({super.key, required this.user});

  @override
  State<TenantDashboardScreen> createState() => _TenantDashboardScreenState();
}

class _TenantDashboardScreenState extends State<TenantDashboardScreen> {
  final ApiService _apiService = ApiService();
  final StorageService _storageService = StorageService();

  late Future<Map<String, dynamic>> _profileFuture;

  @override
  void initState() {
    super.initState();
    _profileFuture = _loadProfile();
  }

  Future<Map<String, dynamic>> _loadProfile() async {
    final token = await _storageService.getToken();

    if (token == null || token.isEmpty) {
      throw Exception('Token login tidak ditemukan. Silakan login kembali.');
    }

    final response = await _apiService.get(
      ApiConstants.tenantProfile,
      token: token,
    );

    final data = response['data'];

    if (data is! Map) {
      throw Exception('Data profil penghuni tidak valid.');
    }

    return Map<String, dynamic>.from(data);
  }

  void _refreshProfile() {
    setState(() {
      _profileFuture = _loadProfile();
    });
  }

  Widget _infoCard({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFF2563EB), size: 28),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Text(
        title,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildDashboard(Map<String, dynamic> profile) {
    final user = profile['user'] is Map
        ? Map<String, dynamic>.from(profile['user'])
        : widget.user;

    final rentals = profile['rentals'] is List
        ? profile['rentals'] as List
        : [];

    final rental = rentals.isNotEmpty && rentals.first is Map
        ? Map<String, dynamic>.from(rentals.first)
        : null;

    final room = rental?['room'] is Map
        ? Map<String, dynamic>.from(rental!['room'])
        : null;

    final name = user['name']?.toString() ?? 'Penghuni';
    final email = user['email']?.toString() ?? '-';

    return RefreshIndicator(
      onRefresh: () async {
        _refreshProfile();
        await _profileFuture;
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF2563EB),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Selamat Datang,',
                  style: TextStyle(color: Colors.white70, fontSize: 16),
                ),
                const SizedBox(height: 6),
                Text(
                  name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                Text(email, style: const TextStyle(color: Colors.white)),
              ],
            ),
          ),
          _sectionTitle('Informasi Penghuni'),
          _infoCard(
            icon: Icons.phone,
            title: 'Nomor Telepon',
            value: profile['phone']?.toString() ?? '-',
          ),
          _infoCard(
            icon: Icons.location_on,
            title: 'Alamat',
            value: profile['address']?.toString() ?? '-',
          ),
          _sectionTitle('Informasi Kamar'),
          if (room != null) ...[
            _infoCard(
              icon: Icons.meeting_room,
              title: 'Nomor Kamar',
              value: room['room_number']?.toString() ?? '-',
            ),
            _infoCard(
              icon: Icons.payments,
              title: 'Harga Sewa',
              value: 'Rp ${room['price'] ?? '-'}',
            ),
            _infoCard(
              icon: Icons.check_circle,
              title: 'Status Kamar',
              value: room['status']?.toString() ?? '-',
            ),
            _infoCard(
              icon: Icons.star,
              title: 'Fasilitas',
              value: room['facilities']?.toString() ?? '-',
            ),
            _infoCard(
              icon: Icons.description,
              title: 'Deskripsi Kamar',
              value: room['description']?.toString() ?? '-',
            ),
            _infoCard(
              icon: Icons.calendar_month,
              title: 'Tanggal Mulai Sewa',
              value: rental?['start_date']?.toString() ?? '-',
            ),
          ] else
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('Belum ada kamar yang sedang disewa.'),
              ),
            ),
          Card(
            elevation: 2,
            child: ListTile(
              leading: const Icon(
                Icons.receipt_long,
                color: Color(0xFF2563EB),
                size: 28,
              ),
              title: const Text(
                'Tagihan Saya',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: const Text('Lihat tagihan dan status pembayaran'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const TenantBillsScreen()),
                );
              },
            ),
          ),
          Card(
            elevation: 2,
            child: ListTile(
              leading: const Icon(
                Icons.payment,
                color: Color(0xFF16A34A),
                size: 28,
              ),
              title: const Text(
                'Pembayaran Saya',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: const Text(
                'Kirim bukti transfer dan lihat riwayat pembayaran',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const TenantPaymentsScreen(),
                  ),
                );
              },
            ),
          ),
          Card(
            elevation: 2,
            child: ListTile(
              leading: const Icon(
                Icons.support_agent,
                color: Color(0xFFEA580C),
                size: 28,
              ),
              title: const Text(
                'Keluhan Saya',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: const Text(
                'Kirim keluhan dan lihat status penanganannya',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const TenantComplaintsScreen(),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Dashboard Penghuni',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF2563EB),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: _refreshProfile,
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat ulang',
          ),
        ],
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _profileFuture,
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
                    const Icon(
                      Icons.error_outline,
                      color: Colors.red,
                      size: 48,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Gagal mengambil data profil:\n${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _refreshProfile,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            );
          }

          return _buildDashboard(snapshot.data!);
        },
      ),
    );
  }

  @override
  void dispose() {
    _apiService.dispose();
    super.dispose();
  }
}
