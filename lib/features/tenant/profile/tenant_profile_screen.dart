import 'package:flutter/material.dart';

import '../../../core/constants/api_constants.dart';
import '../../../services/api_service.dart';
import '../../../services/storage_service.dart';

class TenantProfileScreen extends StatefulWidget {
  const TenantProfileScreen({super.key});

  @override
  State<TenantProfileScreen> createState() => _TenantProfileScreenState();
}

class _TenantProfileScreenState extends State<TenantProfileScreen> {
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

  Future<void> _refreshProfile() async {
    setState(() {
      _profileFuture = _loadProfile();
    });

    try {
      await _profileFuture;
    } catch (_) {
      // Error ditampilkan melalui FutureBuilder.
    }
  }

  Widget _buildInfoCard({
    required String title,
    required String value,
    required IconData icon,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Icon(icon, color: const Color(0xFF2563EB), size: 27),
        title: Text(
          title,
          style: const TextStyle(fontSize: 13, color: Colors.grey),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(
            value.isEmpty ? '-' : value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 12),
      child: Text(
        title,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildProfile(Map<String, dynamic> profile) {
    final user = profile['user'] is Map
        ? Map<String, dynamic>.from(profile['user'])
        : <String, dynamic>{};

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
      onRefresh: _refreshProfile,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFF2563EB),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                const CircleAvatar(
                  radius: 38,
                  backgroundColor: Colors.white,
                  child: Icon(Icons.person, size: 45, color: Color(0xFF2563EB)),
                ),
                const SizedBox(height: 12),
                Text(
                  name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                Text(email, style: const TextStyle(color: Colors.white70)),
              ],
            ),
          ),
          _buildSectionTitle('Informasi Pribadi'),
          _buildInfoCard(
            title: 'Nama Lengkap',
            value: name,
            icon: Icons.person_outline,
          ),
          _buildInfoCard(
            title: 'Email',
            value: email,
            icon: Icons.email_outlined,
          ),
          _buildInfoCard(
            title: 'Nomor Telepon',
            value: profile['phone']?.toString() ?? '-',
            icon: Icons.phone_outlined,
          ),
          _buildInfoCard(
            title: 'Alamat',
            value: profile['address']?.toString() ?? '-',
            icon: Icons.location_on_outlined,
          ),
          _buildInfoCard(
            title: 'Nomor Identitas',
            value: profile['identity_number']?.toString() ?? '-',
            icon: Icons.badge_outlined,
          ),
          _buildSectionTitle('Informasi Kamar'),
          if (room != null) ...[
            _buildInfoCard(
              title: 'Nomor Kamar',
              value: room['room_number']?.toString() ?? '-',
              icon: Icons.meeting_room_outlined,
            ),
            _buildInfoCard(
              title: 'Harga Sewa',
              value: 'Rp ${room['price'] ?? '-'}',
              icon: Icons.payments_outlined,
            ),
            _buildInfoCard(
              title: 'Status Kamar',
              value: room['status']?.toString() ?? '-',
              icon: Icons.check_circle_outline,
            ),
            _buildInfoCard(
              title: 'Fasilitas',
              value: room['facilities']?.toString() ?? '-',
              icon: Icons.star_outline,
            ),
            _buildInfoCard(
              title: 'Tanggal Mulai Sewa',
              value: rental?['start_date']?.toString() ?? '-',
              icon: Icons.calendar_month_outlined,
            ),
          ] else
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('Belum ada kamar yang sedang disewa.'),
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
          'Profil Penghuni',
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
                      'Gagal mengambil profil:\n${snapshot.error}',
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

          return _buildProfile(snapshot.data!);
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
