import 'package:flutter/material.dart';

import '../../../core/constants/api_constants.dart';
import '../../../services/api_service.dart';
import '../../../services/auth_service.dart';
import '../../../services/storage_service.dart';
import '../../auth/login_screen.dart';
import '../profile/admin_profile_screen.dart';
import '../rooms/admin_rooms_screen.dart';
import '../tenants/admin_tenants_screen.dart';
import '../bills/admin_bills_screen.dart';
import '../payments/admin_payments_screen.dart';
import '../announcements/admin_announcements_screen.dart';
import '../complaints/admin_complaints_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final ApiService _apiService = ApiService();
  final StorageService _storageService = StorageService();

  late Future<int> _roomCountFuture;
  late Future<int> _tenantCountFuture;
  late Future<int> _billCountFuture;
  late Future<int> _paymentCountFuture;
  late Future<int> _complaintCountFuture;
  late Future<List<dynamic>> _recentComplaintsFuture;

  @override
  void initState() {
    super.initState();
    _roomCountFuture = _loadRoomCount();
    _tenantCountFuture = _loadTenantCount();
    _billCountFuture = _loadBillCount();
    _paymentCountFuture = _loadPaymentCount();
    _complaintCountFuture = _loadComplaintCount();
    _recentComplaintsFuture = _loadRecentComplaints();
  }

  Future<int> _loadRoomCount() async {
    final token = await _storageService.getToken();

    if (token == null) {
      throw Exception('Token login tidak ditemukan.');
    }

    final response = await _apiService.get(ApiConstants.rooms, token: token);

    final rooms = response['data'];

    if (rooms is! List) {
      throw Exception('Format data kamar tidak valid.');
    }

    return rooms.length;
  }

  Future<int> _loadBillCount() async {
    final token = await _storageService.getToken();

    if (token == null) {
      throw Exception('Token login tidak ditemukan.');
    }

    final response = await _apiService.get(ApiConstants.bills, token: token);

    final bills = response['data'];

    if (bills is! List) {
      throw Exception('Format data tagihan tidak valid.');
    }

    return bills.length;
  }

  Future<int> _loadTenantCount() async {
    final token = await _storageService.getToken();

    if (token == null) {
      throw Exception('Token login tidak ditemukan.');
    }

    final response = await _apiService.get(ApiConstants.tenants, token: token);

    final tenants = response['data'];

    if (tenants is! List) {
      throw Exception('Format data penghuni tidak valid.');
    }

    return tenants.length;
  }

  Future<int> _loadPaymentCount() async {
    final token = await _storageService.getToken();

    if (token == null) {
      throw Exception('Token login tidak ditemukan.');
    }

    final response = await _apiService.get(ApiConstants.payments, token: token);

    final payments = response['data'];

    if (payments is! List) {
      throw Exception('Format data pembayaran tidak valid.');
    }

    return payments.length;
  }

  Future<int> _loadComplaintCount() async {
    final token = await _storageService.getToken();

    if (token == null) {
      throw Exception('Token login tidak ditemukan.');
    }

    final response = await _apiService.get(
      ApiConstants.complaints,
      token: token,
    );

    final complaints = response['data'];

    if (complaints is! List) {
      throw Exception('Format data keluhan tidak valid.');
    }

    return complaints.length;
  }

  Future<List<dynamic>> _loadRecentComplaints() async {
    final token = await _storageService.getToken();

    if (token == null) {
      throw Exception('Token login tidak ditemukan.');
    }

    final response = await _apiService.get(
      ApiConstants.complaints,
      token: token,
    );

    final complaints = response['data'];

    if (complaints is! List) {
      throw Exception('Format daftar keluhan tidak valid.');
    }

    return complaints.take(5).toList();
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

  Widget _summaryCard({
    required String title,
    required IconData icon,
    required Color color,
    Widget? value,
  }) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 30),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(fontSize: 14, color: Colors.black54),
            ),
            const SizedBox(height: 8),
            value ??
                const Text(
                  '-',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Dashboard Admin',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF2563EB),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: _logout,
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Selamat Datang, Admin!',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Ringkasan informasi KostManage.',
              style: TextStyle(color: Colors.black54),
            ),
            const SizedBox(height: 24),

            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.35,
              children: [
                _summaryCard(
                  title: 'Total Kamar',
                  icon: Icons.meeting_room,
                  color: Colors.blue,
                  value: FutureBuilder<int>(
                    future: _roomCountFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        );
                      }

                      if (snapshot.hasError) {
                        return IconButton(
                          onPressed: () {
                            setState(() {
                              _roomCountFuture = _loadRoomCount();
                            });
                          },
                          icon: const Icon(Icons.refresh, color: Colors.red),
                          tooltip: 'Coba lagi',
                        );
                      }

                      return Text(
                        '${snapshot.data ?? 0}',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      );
                    },
                  ),
                ),
                _summaryCard(
                  title: 'Total Penghuni',
                  icon: Icons.people,
                  color: Colors.green,
                  value: FutureBuilder<int>(
                    future: _tenantCountFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        );
                      }

                      if (snapshot.hasError) {
                        return IconButton(
                          onPressed: () {
                            setState(() {
                              _tenantCountFuture = _loadTenantCount();
                            });
                          },
                          icon: const Icon(Icons.refresh, color: Colors.red),
                          tooltip: 'Coba lagi',
                        );
                      }

                      return Text(
                        '${snapshot.data ?? 0}',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      );
                    },
                  ),
                ),
                _summaryCard(
                  title: 'Tagihan',
                  icon: Icons.receipt_long,
                  color: Colors.orange,
                  value: FutureBuilder<int>(
                    future: _billCountFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        );
                      }

                      if (snapshot.hasError) {
                        return IconButton(
                          onPressed: () {
                            setState(() {
                              _billCountFuture = _loadBillCount();
                            });
                          },
                          icon: const Icon(Icons.refresh, color: Colors.red),
                          tooltip: 'Coba lagi',
                        );
                      }

                      return Text(
                        '${snapshot.data ?? 0}',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      );
                    },
                  ),
                ),
                _summaryCard(
                  title: 'Pembayaran',
                  icon: Icons.payments,
                  color: Colors.purple,
                  value: FutureBuilder<int>(
                    future: _paymentCountFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        );
                      }

                      if (snapshot.hasError) {
                        return IconButton(
                          onPressed: () {
                            setState(() {
                              _paymentCountFuture = _loadPaymentCount();
                            });
                          },
                          icon: const Icon(Icons.refresh, color: Colors.red),
                          tooltip: 'Coba lagi',
                        );
                      }

                      return Text(
                        '${snapshot.data ?? 0}',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      );
                    },
                  ),
                ),
                _summaryCard(
                  title: 'Total Keluhan',
                  icon: Icons.report_problem,
                  color: Colors.red,
                  value: FutureBuilder<int>(
                    future: _complaintCountFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        );
                      }

                      if (snapshot.hasError) {
                        return IconButton(
                          onPressed: () {
                            setState(() {
                              _complaintCountFuture = _loadComplaintCount();
                              _recentComplaintsFuture = _loadRecentComplaints();
                            });
                          },
                          icon: const Icon(Icons.refresh, color: Colors.red),
                          tooltip: 'Coba lagi',
                        );
                      }

                      return Text(
                        '${snapshot.data ?? 0}',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(height: 28),
            _recentComplaintsSection(),
            const SizedBox(height: 28),
            const Text(
              'Menu Admin',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            _menuItem(Icons.meeting_room, 'Kelola Kamar'),
            _menuItem(Icons.people, 'Kelola Penghuni'),
            _menuItem(Icons.receipt_long, 'Kelola Tagihan'),
            _menuItem(Icons.payments, 'Kelola Pembayaran'),
            _menuItem(Icons.campaign, 'Pengumuman'),
            _menuItem(Icons.report_problem, 'Keluhan'),
            _menuItem(Icons.admin_panel_settings, 'Profil Admin'),
          ],
        ),
      ),
    );
  }

  Widget _recentComplaintsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Daftar Keluhan Terbaru',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        FutureBuilder<List<dynamic>>(
          future: _recentComplaintsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return Card(
                child: ListTile(
                  title: const Text('Gagal memuat daftar keluhan.'),
                  trailing: IconButton(
                    icon: const Icon(Icons.refresh),
                    onPressed: () {
                      setState(() {
                        _recentComplaintsFuture = _loadRecentComplaints();
                      });
                    },
                  ),
                ),
              );
            }

            final complaints = snapshot.data ?? [];

            if (complaints.isEmpty) {
              return const Card(
                child: ListTile(
                  leading: Icon(Icons.check_circle_outline),
                  title: Text('Belum ada keluhan.'),
                ),
              );
            }

            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: complaints.length,
              separatorBuilder: (context, index) => const SizedBox(height: 4),
              itemBuilder: (context, index) {
                final complaint = complaints[index];
                final tenant = complaint['tenant'];
                final user = tenant is Map ? tenant['user'] : null;

                final tenantName = user is Map
                    ? user['name']?.toString() ?? 'Penghuni'
                    : 'Penghuni';

                final title = complaint['title']?.toString() ?? 'Tanpa judul';

                final status = complaint['status']?.toString() ?? 'waiting';

                final createdAt = complaint['created_at']?.toString();

                final date = createdAt != null
                    ? DateTime.tryParse(createdAt)
                    : null;

                final formattedDate = date != null
                    ? '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}'
                    : '-';

                final statusText =
                    {
                      'waiting': 'Menunggu',
                      'processing': 'Diproses',
                      'completed': 'Selesai',
                    }[status] ??
                    status;

                final statusColor =
                    {
                      'waiting': Colors.orange,
                      'processing': Colors.blue,
                      'completed': Colors.green,
                    }[status] ??
                    Colors.grey;

                return Card(
                  child: ListTile(
                    leading: const CircleAvatar(
                      child: Icon(Icons.report_problem),
                    ),
                    title: Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      '$tenantName ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Â ÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã‚Â ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬ÃƒÂ¢Ã¢â‚¬Å¾Ã‚Â¢ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬Ãƒâ€¦Ã‚Â¡ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â¢ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Â ÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â¢ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â¢ÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â¢ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬Ãƒâ€¦Ã‚Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â¬ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã‚Â¦ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â¡ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬Ãƒâ€¦Ã‚Â¡ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â¬ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã¢â‚¬Â ÃƒÂ¢Ã¢â€šÂ¬Ã¢â€žÂ¢ÃƒÆ’Ã†â€™Ãƒâ€šÃ‚Â¢ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡Ãƒâ€šÃ‚Â¬ÃƒÆ’Ã¢â‚¬Â¦Ãƒâ€šÃ‚Â¡ÃƒÆ’Ã†â€™Ãƒâ€ Ã¢â‚¬â„¢ÃƒÆ’Ã‚Â¢ÃƒÂ¢Ã¢â‚¬Å¡Ã‚Â¬Ãƒâ€¦Ã‚Â¡ÃƒÆ’Ã†â€™ÃƒÂ¢Ã¢â€šÂ¬Ã…Â¡ÃƒÆ’Ã¢â‚¬Å¡Ãƒâ€šÃ‚Â¢ $formattedDate',
                    ),
                    trailing: Chip(
                      label: Text(
                        statusText,
                        style: const TextStyle(fontSize: 11),
                      ),
                      backgroundColor: statusColor.withValues(alpha: 0.15),
                      side: BorderSide.none,
                    ),
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }

  Widget _menuItem(IconData icon, String title) {
    return Card(
      child: ListTile(
        leading: Icon(icon, color: const Color(0xFF2563EB)),
        title: Text(title),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () async {
          if (title == 'Kelola Kamar') {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const AdminRoomsScreen()),
            );
            return;
          }

          if (title == 'Kelola Penghuni') {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const AdminTenantsScreen(),
              ),
            );
            return;
          }
          if (title == 'Kelola Tagihan') {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const AdminBillsScreen()),
            );
            return;
          }

          if (title == 'Kelola Pembayaran') {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const AdminPaymentsScreen(),
              ),
            );
            return;
          }
          if (title == 'Pengumuman') {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const AdminAnnouncementsScreen(),
              ),
            );
            return;
          }

          if (title == 'Keluhan') {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const AdminComplaintsScreen(),
              ),
            );

            if (!mounted) return;

            setState(() {
              _complaintCountFuture = _loadComplaintCount();
              _recentComplaintsFuture = _loadRecentComplaints();
            });

            return;
          }

          if (title == 'Profil Admin') {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const AdminProfileScreen(),
              ),
            );
            return;
          }

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Menu $title belum tersedia.')),
          );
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
