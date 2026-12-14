import 'package:flutter/material.dart';

import '../../../core/constants/api_constants.dart';
import '../../../services/api_service.dart';
import '../../../services/storage_service.dart';

class TenantAnnouncementsScreen extends StatefulWidget {
  const TenantAnnouncementsScreen({super.key});

  @override
  State<TenantAnnouncementsScreen> createState() =>
      _TenantAnnouncementsScreenState();
}

class _TenantAnnouncementsScreenState extends State<TenantAnnouncementsScreen> {
  final ApiService _apiService = ApiService();
  final StorageService _storageService = StorageService();

  late Future<List<dynamic>> _announcementsFuture;

  @override
  void initState() {
    super.initState();
    _announcementsFuture = _loadAnnouncements();
  }

  Future<List<dynamic>> _loadAnnouncements() async {
    final token = await _storageService.getToken();

    if (token == null || token.isEmpty) {
      throw Exception('Sesi login tidak ditemukan.');
    }

    final response = await _apiService.get(
      ApiConstants.announcements,
      token: token,
    );

    final data = response['data'];

    if (data is List) {
      return data;
    }

    throw Exception('Format data pengumuman tidak valid.');
  }

  void _refreshAnnouncements() {
    setState(() {
      _announcementsFuture = _loadAnnouncements();
    });
  }

  String _formatDate(dynamic value) {
    if (value == null) return 'Belum ditentukan';

    final date = DateTime.tryParse(value.toString());

    if (date == null) return '-';

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  Widget _announcementCard(Map<String, dynamic> announcement) {
    final title = announcement['title']?.toString() ?? '-';
    final content = announcement['content']?.toString() ?? '-';
    final publishedAt = announcement['published_at'];

    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.campaign, color: Color(0xFF2563EB), size: 26),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(content, style: const TextStyle(fontSize: 14)),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.calendar_today, size: 14, color: Colors.grey),
                const SizedBox(width: 6),
                Text(
                  'Publikasi: ${_formatDate(publishedAt)}',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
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
        title: const Text('Pengumuman'),
        backgroundColor: const Color(0xFF2563EB),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: _refreshAnnouncements,
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat ulang',
          ),
        ],
      ),
      body: FutureBuilder<List<dynamic>>(
        future: _announcementsFuture,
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
                      'Gagal memuat pengumuman.\n${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: _refreshAnnouncements,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            );
          }

          final announcements = snapshot.data ?? [];

          if (announcements.isEmpty) {
            return RefreshIndicator(
              onRefresh: () async {
                _refreshAnnouncements();
                await _announcementsFuture;
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 140),
                  Icon(Icons.campaign_outlined, size: 60, color: Colors.grey),
                  SizedBox(height: 12),
                  Center(child: Text('Belum ada pengumuman.')),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              _refreshAnnouncements();
              await _announcementsFuture;
            },
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: announcements.length,
              itemBuilder: (context, index) {
                final announcement = Map<String, dynamic>.from(
                  announcements[index] as Map,
                );

                return _announcementCard(announcement);
              },
            ),
          );
        },
      ),
    );
  }
}
