import 'package:flutter/material.dart';

import '../announcements/tenant_announcements_screen.dart';
import '../bills/tenant_bills_screen.dart';
import '../payments/tenant_payments_screen.dart';
import '../complaints/tenant_complaints_screen.dart';
import '../profile/tenant_profile_screen.dart';

import '../../../core/constants/api_constants.dart';
import '../../../services/api_service.dart';
import '../../../services/auth_service.dart';
import '../../../services/storage_service.dart';
import '../../auth/login_screen.dart';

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
  late Future<List<dynamic>> _announcementsFuture;

  @override
  void initState() {
    super.initState();
    _profileFuture = _loadProfile();
    _announcementsFuture = _loadAnnouncements();
  }

  Future<void> _logout() async {
    try {
      await AuthService().logout();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal logout: $e')));
    }
  }

  Future<List<dynamic>> _loadAnnouncements() async {
    final token = await _storageService.getToken();
    if (token == null || token.isEmpty) {
      throw Exception('Token login tidak ditemukan.');
    }
    final response = await _apiService.get(
      ApiConstants.announcements,
      token: token,
    );
    final data = response['data'];
    if (data is! List) {
      throw Exception('Data pengumuman tidak valid.');
    }
    return data;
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
      _announcementsFuture = _loadAnnouncements();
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

  Widget _buildAnnouncementsSection() {
    return FutureBuilder<List<dynamic>>(
      future: _announcementsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(20),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Card(
            child: ListTile(
              leading: const Icon(Icons.error_outline, color: Colors.red),
              title: const Text('Pengumuman gagal dimuat'),
              subtitle: const Text('Silakan muat ulang dashboard.'),
              trailing: IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: _refreshProfile,
              ),
            ),
          );
        }

        final announcements = snapshot.data ?? [];

        if (announcements.isEmpty) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('Belum ada pengumuman terbaru.'),
            ),
          );
        }

        return Column(
          children: announcements.map((item) {
            if (item is! Map) {
              return const SizedBox.shrink();
            }

            final announcement = Map<String, dynamic>.from(item);
            final title = announcement['title']?.toString() ?? 'Tanpa Judul';
            final content = announcement['content']?.toString() ?? '';
            final date = announcement['published_at']?.toString() ?? '';

            return Card(
              elevation: 2,
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.campaign, color: Color(0xFF2563EB)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            title,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(content),
                    if (date.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        'Dipublikasikan: ${date.length >= 10 ? date.substring(0, 10) : date}',
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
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
          _sectionTitle('Pengumuman Terbaru'),
          _buildAnnouncementsSection(),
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
                Icons.campaign,
                color: Color(0xFF7C3AED),
                size: 28,
              ),
              title: const Text(
                'Pengumuman',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: const Text(
                'Lihat informasi dan pengumuman dari pemilik kost',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const TenantAnnouncementsScreen(),
                  ),
                );
              },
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
          Card(
            elevation: 2,
            child: ListTile(
              leading: const Icon(
                Icons.person,
                color: Color(0xFF2563EB),
                size: 28,
              ),
              title: const Text(
                'Profil Saya',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: const Text('Lihat informasi akun dan kamar saya'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const TenantProfileScreen(),
                  ),
                );
              },
            ),
          ),
          Card(
            elevation: 2,
            child: ListTile(
              leading: const Icon(Icons.logout, color: Colors.red, size: 28),
              title: const Text(
                'Logout',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.red,
                ),
              ),
              subtitle: const Text('Keluar dari akun penghuni'),
              trailing: const Icon(Icons.chevron_right),
              onTap: _logout,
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
          IconButton(
            onPressed: _logout,
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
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
