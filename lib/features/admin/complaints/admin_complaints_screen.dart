import 'package:flutter/material.dart';

import 'admin_complaint_chat_screen.dart';
import '../../../core/constants/api_constants.dart';
import '../../../services/api_service.dart';
import '../../../services/storage_service.dart';

class AdminComplaintsScreen extends StatefulWidget {
  const AdminComplaintsScreen({super.key});

  @override
  State<AdminComplaintsScreen> createState() => _AdminComplaintsScreenState();
}

class _AdminComplaintsScreenState extends State<AdminComplaintsScreen> {
  final ApiService _apiService = ApiService();
  final StorageService _storageService = StorageService();

  List<Map<String, dynamic>> _complaints = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadComplaints();
  }

  Future<void> _loadComplaints() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final token = await _storageService.getToken();

      if (token == null) {
        throw Exception('Sesi login tidak ditemukan.');
      }

      final response = await _apiService.get(
        ApiConstants.complaints,
        token: token,
      );

      final data = response['data'] as List? ?? [];

      if (!mounted) return;

      setState(() {
        _complaints = data
            .map((item) => Map<String, dynamic>.from(item as Map))
            .toList();
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'waiting':
        return 'Menunggu';
      case 'processing':
        return 'Diproses';
      case 'completed':
        return 'Selesai';
      default:
        return status;
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'waiting':
        return Colors.orange;
      case 'processing':
        return Colors.blue;
      case 'completed':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  String _tenantName(Map<String, dynamic> complaint) {
    final tenant = complaint['tenant'];
    if (tenant is Map) {
      final user = tenant['user'];
      if (user is Map) {
        return user['name']?.toString() ?? 'Penghuni';
      }
    }
    return 'Penghuni';
  }

  Future<void> _showDetail(Map<String, dynamic> complaint) async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => AdminComplaintDetailScreen(complaint: complaint),
      ),
    );

    if (!mounted) return;

    if (updated == true) {
      await _loadComplaints();
    }
  }

  Future<void> _deleteComplaint(Map<String, dynamic> complaint) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus Keluhan'),
          content: const Text('Apakah Anda yakin ingin menghapus keluhan ini?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      final token = await _storageService.getToken();

      if (token == null) {
        throw Exception('Sesi login tidak ditemukan.');
      }

      await _apiService.delete(
        '${ApiConstants.complaints}/${complaint['id']}',
        token: token,
      );

      if (!mounted) return;

      await _loadComplaints();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Keluhan berhasil dihapus.')),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal menghapus keluhan: $e')));
    }
  }

  Widget _complaintCard(Map<String, dynamic> complaint) {
    final status = complaint['status']?.toString() ?? 'waiting';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    complaint['title']?.toString() ?? '-',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: _statusColor(status).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _statusLabel(status),
                    style: TextStyle(
                      color: _statusColor(status),
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('Penghuni: ${_tenantName(complaint)}'),
            Text('Kategori: ${complaint['category'] ?? '-'}'),
            const SizedBox(height: 6),
            Text(
              complaint['description']?.toString() ?? '-',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: () => _showDetail(complaint),
                  icon: const Icon(Icons.visibility_outlined),
                  label: const Text('Detail'),
                ),
                TextButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            AdminComplaintChatScreen(complaint: complaint),
                      ),
                    );
                  },
                  icon: const Icon(Icons.chat_bubble_outline),
                  label: const Text('Chat'),
                ),
                TextButton.icon(
                  onPressed: () => _deleteComplaint(complaint),
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  label: const Text(
                    'Hapus',
                    style: TextStyle(color: Colors.red),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _apiService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Keluhan'),
        actions: [
          IconButton(
            onPressed: _loadComplaints,
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat ulang',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_errorMessage!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: _loadComplaints,
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            )
          : _complaints.isEmpty
          ? const Center(child: Text('Belum ada keluhan dari penghuni.'))
          : RefreshIndicator(
              onRefresh: _loadComplaints,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _complaints.length,
                itemBuilder: (context, index) {
                  return _complaintCard(_complaints[index]);
                },
              ),
            ),
    );
  }
}

class AdminComplaintDetailScreen extends StatefulWidget {
  final Map<String, dynamic> complaint;

  const AdminComplaintDetailScreen({super.key, required this.complaint});

  @override
  State<AdminComplaintDetailScreen> createState() =>
      _AdminComplaintDetailScreenState();
}

class _AdminComplaintDetailScreenState
    extends State<AdminComplaintDetailScreen> {
  final ApiService _apiService = ApiService();
  final StorageService _storageService = StorageService();

  late final TextEditingController _responseController;
  late String _selectedStatus;
  late final Future<String?> _photoTokenFuture;

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _photoTokenFuture = _storageService.getToken();

    _responseController = TextEditingController(
      text: widget.complaint['admin_response']?.toString() ?? '',
    );

    final status = widget.complaint['status']?.toString() ?? 'waiting';

    _selectedStatus = ['waiting', 'processing', 'completed'].contains(status)
        ? status
        : 'waiting';
  }

  String _tenantName() {
    final tenant = widget.complaint['tenant'];

    if (tenant is Map) {
      final user = tenant['user'];

      if (user is Map) {
        return user['name']?.toString() ?? 'Penghuni';
      }
    }

    return 'Penghuni';
  }

  Future<void> _saveComplaint() async {
    setState(() {
      _isSaving = true;
    });

    try {
      final token = await _storageService.getToken();

      if (token == null) {
        throw Exception('Sesi login tidak ditemukan.');
      }

      await _apiService.put(
        '${ApiConstants.complaints}/${widget.complaint['id']}',
        token: token,
        body: {
          'status': _selectedStatus,
          'admin_response': _responseController.text.trim(),
        },
      );

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal memperbarui keluhan: $e')));
    }
  }

  @override
  void dispose() {
    _responseController.dispose();
    _apiService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final complaint = widget.complaint;
    final photo = complaint['photo']?.toString();

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Keluhan')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 650),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  complaint['title']?.toString() ?? '-',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                Text('Penghuni: ${_tenantName()}'),
                const SizedBox(height: 8),
                Text('Kategori: ${complaint['category'] ?? '-'}'),
                const SizedBox(height: 20),
                const Text(
                  'Deskripsi Keluhan',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(complaint['description']?.toString() ?? '-'),
                if (photo != null && photo.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  const Text(
                    'Foto Keluhan',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  FutureBuilder<String?>(
                    future: _photoTokenFuture,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      final token = snapshot.data;
                      if (token == null || token.isEmpty) {
                        return const Text('Sesi login tidak ditemukan.');
                      }

                      return Image.network(
                        '${ApiConstants.complaints}/${complaint['id']}/photo',
                        headers: {'Authorization': 'Bearer $token'},
                        height: 220,
                        width: double.infinity,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          return const Text('Foto keluhan gagal dimuat.');
                        },
                      );
                    },
                  ),
                ],
                const SizedBox(height: 24),
                const Text(
                  'Status Keluhan',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: _selectedStatus,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'waiting', child: Text('Menunggu')),
                    DropdownMenuItem(
                      value: 'processing',
                      child: Text('Diproses'),
                    ),
                    DropdownMenuItem(
                      value: 'completed',
                      child: Text('Selesai'),
                    ),
                  ],
                  onChanged: _isSaving
                      ? null
                      : (value) {
                          if (value != null) {
                            setState(() {
                              _selectedStatus = value;
                            });
                          }
                        },
                ),
                const SizedBox(height: 20),
                const Text(
                  'Tanggapan Admin',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _responseController,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    hintText: 'Tulis tanggapan untuk penghuni...',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _isSaving ? null : _saveComplaint,
                    icon: const Icon(Icons.save),
                    label: Text(
                      _isSaving ? 'Menyimpan...' : 'Simpan Perubahan',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
