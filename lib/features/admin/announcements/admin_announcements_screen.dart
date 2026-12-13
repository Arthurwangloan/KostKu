import 'package:flutter/material.dart';

import '../../../core/constants/api_constants.dart';
import '../../../services/api_service.dart';
import '../../../services/storage_service.dart';

class AdminAnnouncementsScreen extends StatefulWidget {
  const AdminAnnouncementsScreen({super.key});

  @override
  State<AdminAnnouncementsScreen> createState() =>
      _AdminAnnouncementsScreenState();
}

class _AdminAnnouncementsScreenState extends State<AdminAnnouncementsScreen> {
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

  Future<void> _showAnnouncementForm({
    Map<String, dynamic>? announcement,
  }) async {
    final titleController = TextEditingController(
      text: announcement?['title']?.toString() ?? '',
    );

    final contentController = TextEditingController(
      text: announcement?['content']?.toString() ?? '',
    );

    DateTime? publishedAt;
    final existingDate = announcement?['published_at'];

    if (existingDate != null) {
      publishedAt = DateTime.tryParse(existingDate.toString());
    }

    bool isActive = announcement?['is_active'] == true;
    bool isSaving = false;

    final formKey = GlobalKey<FormState>();

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(
                announcement == null ? 'Tambah Pengumuman' : 'Edit Pengumuman',
              ),
              content: SizedBox(
                width: 450,
                child: SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextFormField(
                          controller: titleController,
                          decoration: const InputDecoration(
                            labelText: 'Judul Pengumuman',
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Judul wajib diisi.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: contentController,
                          maxLines: 5,
                          decoration: const InputDecoration(
                            labelText: 'Isi Pengumuman',
                            alignLabelWithHint: true,
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Isi pengumuman wajib diisi.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          onPressed: isSaving
                              ? null
                              : () async {
                                  final selected = await showDatePicker(
                                    context: dialogContext,
                                    initialDate: publishedAt ?? DateTime.now(),
                                    firstDate: DateTime(2020),
                                    lastDate: DateTime(2100),
                                  );

                                  if (selected != null) {
                                    setDialogState(() {
                                      publishedAt = selected;
                                    });
                                  }
                                },
                          icon: const Icon(Icons.calendar_month),
                          label: Text(
                            publishedAt == null
                                ? 'Pilih Tanggal Publikasi'
                                : _formatDate(publishedAt!.toIso8601String()),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Pengumuman Aktif'),
                          subtitle: const Text(
                            'Penghuni dapat melihat pengumuman aktif.',
                          ),
                          value: isActive,
                          onChanged: isSaving
                              ? null
                              : (value) {
                                  setDialogState(() {
                                    isActive = value;
                                  });
                                },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () => Navigator.pop(dialogContext, false),
                  child: const Text('Batal'),
                ),
                FilledButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) return;

                          setDialogState(() {
                            isSaving = true;
                          });

                          try {
                            final token = await _storageService.getToken();

                            if (token == null || token.isEmpty) {
                              throw Exception('Sesi login tidak ditemukan.');
                            }

                            final body = {
                              'title': titleController.text.trim(),
                              'content': contentController.text.trim(),
                              'published_at': publishedAt == null
                                  ? null
                                  : '${publishedAt!.year}-'
                                        '${publishedAt!.month.toString().padLeft(2, '0')}-'
                                        '${publishedAt!.day.toString().padLeft(2, '0')}',
                              'is_active': isActive,
                            };

                            if (announcement == null) {
                              await _apiService.post(
                                ApiConstants.announcements,
                                token: token,
                                body: body,
                              );
                            } else {
                              await _apiService.put(
                                '${ApiConstants.announcements}/${announcement['id']}',
                                token: token,
                                body: body,
                              );
                            }

                            if (!dialogContext.mounted) return;
                            Navigator.pop(dialogContext, true);
                          } catch (e) {
                            setDialogState(() {
                              isSaving = false;
                            });

                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Gagal menyimpan pengumuman: $e'),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        },
                  child: isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );

    titleController.dispose();
    contentController.dispose();

    if (result == true && mounted) {
      _refreshAnnouncements();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pengumuman berhasil disimpan.'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  Future<void> _deleteAnnouncement(Map<String, dynamic> announcement) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Pengumuman'),
        content: const Text(
          'Apakah Anda yakin ingin menghapus pengumuman ini?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);

    try {
      final token = await _storageService.getToken();

      if (token == null || token.isEmpty) {
        throw Exception('Sesi login tidak ditemukan.');
      }

      await _apiService.delete(
        '${ApiConstants.announcements}/${announcement['id']}',
        token: token,
      );

      if (!mounted) return;

      _refreshAnnouncements();

      messenger.showSnackBar(
        const SnackBar(
          content: Text('Pengumuman berhasil dihapus.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      messenger.showSnackBar(
        SnackBar(
          content: Text('Gagal menghapus pengumuman: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _announcementCard(Map<String, dynamic> announcement) {
    final title = announcement['title']?.toString() ?? '-';
    final content = announcement['content']?.toString() ?? '-';
    final isActive = announcement['is_active'] == true;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(child: Icon(Icons.campaign)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isActive
                        ? Colors.green.withValues(alpha: 0.15)
                        : Colors.grey.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    isActive ? 'Aktif' : 'Nonaktif',
                    style: TextStyle(
                      color: isActive ? Colors.green : Colors.grey,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Text(content),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(
                  Icons.calendar_month,
                  size: 18,
                  color: Colors.blueGrey,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Publikasi: ${_formatDate(announcement['published_at'])}',
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton.icon(
                  onPressed: () {
                    _showAnnouncementForm(announcement: announcement);
                  },
                  icon: const Icon(Icons.edit, size: 18),
                  label: const Text('Edit'),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: () => _deleteAnnouncement(announcement),
                  icon: const Icon(Icons.delete, size: 18),
                  label: const Text('Hapus'),
                  style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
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
                  Icon(Icons.campaign_outlined, size: 64, color: Colors.grey),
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAnnouncementForm(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Pengumuman'),
      ),
    );
  }

  @override
  void dispose() {
    _apiService.dispose();
    super.dispose();
  }
}
