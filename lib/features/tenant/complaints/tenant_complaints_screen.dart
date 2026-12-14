import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/api_constants.dart';
import '../../../services/api_service.dart';
import '../../../services/storage_service.dart';

class TenantComplaintsScreen extends StatefulWidget {
  const TenantComplaintsScreen({super.key});

  @override
  State<TenantComplaintsScreen> createState() => _TenantComplaintsScreenState();
}

class _TenantComplaintsScreenState extends State<TenantComplaintsScreen> {
  final ApiService _api = ApiService();
  final StorageService _storage = StorageService();
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final token = await _storage.getToken();
      if (token == null || token.isEmpty) {
        throw Exception('Sesi login tidak ditemukan.');
      }
      final response = await _api.get(ApiConstants.complaints, token: token);
      final data = response['data'];
      if (data is! List) throw Exception('Format data keluhan tidak valid.');
      if (!mounted) return;
      setState(
        () => _items = data
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList(),
      );
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _status(String value) => switch (value) {
    'waiting' => 'Menunggu',
    'processing' => 'Diproses',
    'completed' => 'Selesai',
    _ => value,
  };

  Color _statusColor(String value) => switch (value) {
    'waiting' => Colors.orange,
    'processing' => Colors.blue,
    'completed' => Colors.green,
    _ => Colors.grey,
  };

  Future<void> _create() async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const TenantComplaintFormScreen()),
    );
    if (created == true && mounted) await _load();
  }

  Future<void> _openChat(Map<String, dynamic> item) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => TenantComplaintChatScreen(complaint: item),
      ),
    );
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Keluhan Saya'),
        actions: [
          IconButton(
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _create,
        icon: const Icon(Icons.add),
        label: const Text('Buat Keluhan'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: _load,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: _items.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(height: 140),
                        Icon(
                          Icons.inbox_outlined,
                          size: 52,
                          color: Colors.grey,
                        ),
                        SizedBox(height: 12),
                        Center(child: Text('Belum ada keluhan.')),
                      ],
                    )
                  : ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                      itemCount: _items.length,
                      itemBuilder: (context, index) {
                        final item = _items[index];
                        final status = item['status']?.toString() ?? '-';
                        final response =
                            item['admin_response']?.toString() ?? '';
                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item['title']?.toString() ?? 'Keluhan',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _statusColor(status)
                                            .withValues(alpha: .12),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        _status(status),
                                        style: TextStyle(
                                          color: _statusColor(status),
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Text('Kategori: ${item['category'] ?? '-'}'),
                                const SizedBox(height: 6),
                                Text(item['description']?.toString() ?? '-'),
                                if (response.isNotEmpty) ...[
                                  const SizedBox(height: 12),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Colors.blue.withValues(alpha: .07),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text('Tanggapan Admin:\n$response'),
                                  ),
                                ],
                                const SizedBox(height: 8),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton.icon(
                                    onPressed: () => _openChat(item),
                                    icon: const Icon(Icons.chat_bubble_outline),
                                    label: const Text('Chat dengan Admin'),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
    );
  }

  @override
  void dispose() {
    _api.dispose();
    super.dispose();
  }
}

class TenantComplaintFormScreen extends StatefulWidget {
  const TenantComplaintFormScreen({super.key});

  @override
  State<TenantComplaintFormScreen> createState() =>
      _TenantComplaintFormScreenState();
}

class _TenantComplaintFormScreenState extends State<TenantComplaintFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _api = ApiService();
  final _storage = StorageService();
  final _picker = ImagePicker();
  final _categories = const [
    'Fasilitas',
    'Kebersihan',
    'Keamanan',
    'Listrik',
    'Air',
    'Lainnya',
  ];
  String? _category;
  XFile? _photo;
  bool _saving = false;

  void _message(String value) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(value)));

  Future<void> _pickPhoto() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );
      if (file != null && mounted) setState(() => _photo = file);
    } catch (e) {
      _message('Gagal memilih foto: $e');
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final token = await _storage.getToken();
      if (token == null || token.isEmpty) {
        throw Exception('Sesi login tidak ditemukan.');
      }
      final fields = {
        'title': _title.text.trim(),
        'category': _category!,
        'description': _description.text.trim(),
      };
      if (_photo != null) {
        await _api.postMultipart(
          ApiConstants.complaints,
          fields: fields,
          fileField: 'photo',
          fileBytes: await _photo!.readAsBytes(),
          fileName: _photo!.name,
          token: token,
        );
      } else {
        await _api.post(ApiConstants.complaints, body: fields, token: token);
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) _message('Gagal mengirim keluhan: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Buat Keluhan')),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(
                labelText: 'Judul Keluhan',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Judul wajib diisi.' : null,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _category,
              decoration: const InputDecoration(
                labelText: 'Kategori',
                border: OutlineInputBorder(),
              ),
              items: _categories
                  .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                  .toList(),
              onChanged: _saving ? null : (v) => setState(() => _category = v),
              validator: (v) => v == null ? 'Pilih kategori.' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _description,
              minLines: 4,
              maxLines: 6,
              decoration: const InputDecoration(
                labelText: 'Deskripsi Keluhan',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
              validator: (v) => v == null || v.trim().isEmpty
                  ? 'Deskripsi wajib diisi.'
                  : null,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _saving ? null : _pickPhoto,
              icon: const Icon(Icons.image_outlined),
              label: Text(
                _photo == null ? 'Pilih Foto (Opsional)' : 'Ganti Foto',
              ),
            ),
            if (_photo != null)
              Text(
                'Foto: ${_photo!.name}',
                style: const TextStyle(color: Colors.green),
              ),
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Format JPG, JPEG, PNG. Maksimal 2 MB.',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _saving ? null : _submit,
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send),
                label: Text(_saving ? 'Mengirim...' : 'Kirim Keluhan'),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _api.dispose();
    super.dispose();
  }
}

class TenantComplaintChatScreen extends StatefulWidget {
  final Map<String, dynamic> complaint;
  const TenantComplaintChatScreen({super.key, required this.complaint});

  @override
  State<TenantComplaintChatScreen> createState() =>
      _TenantComplaintChatScreenState();
}

class _TenantComplaintChatScreenState extends State<TenantComplaintChatScreen> {
  final _api = ApiService();
  final _storage = StorageService();
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  List<Map<String, dynamic>> _messages = [];
  bool _loading = true;
  bool _sending = false;
  String? _error;

  int get _complaintId => int.parse(widget.complaint['id'].toString());

  @override
  void initState() {
    super.initState();
    _loadMessages();
  }

  Future<String> _token() async {
    final value = await _storage.getToken();
    if (value == null || value.isEmpty) {
      throw Exception('Sesi login tidak ditemukan.');
    }
    return value;
  }

  Future<void> _loadMessages() async {
    try {
      final token = await _token();
      final response = await _api.get(
        '${ApiConstants.complaints}/$_complaintId/messages',
        token: token,
      );
      final data = response['data'];
      if (data is! List) throw Exception('Format pesan tidak valid.');
      if (!mounted) return;
      setState(() {
        _messages = data
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _loading = false;
        _error = null;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
        }
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e.toString();
        });
      }
    }
  }

  Future<void> _send() async {
    final message = _controller.text.trim();
    if (message.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      final token = await _token();
      await _api.post(
        ApiConstants.messages,
        token: token,
        body: {'complaint_id': _complaintId, 'message': message},
      );
      _controller.clear();
      await _loadMessages();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Pesan gagal dikirim: $e')));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text('Chat: ${widget.complaint['title'] ?? 'Keluhan'}'),
    ),
    body: Column(
      children: [
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!, textAlign: TextAlign.center),
                      TextButton(
                        onPressed: () {
                          setState(() => _loading = true);
                          _loadMessages();
                        },
                        child: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                )
              : _messages.isEmpty
              ? const Center(
                  child: Text(
                    'Belum ada pesan. Mulai percakapan dengan admin.',
                  ),
                )
              : ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: _messages.length,
                  itemBuilder: (context, index) {
                    final item = _messages[index];
                    final sender = item['sender'];
                    final senderName = sender is Map
                        ? sender['name']?.toString() ?? 'Pengguna'
                        : 'Pengguna';
                    return Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(12),
                        constraints: const BoxConstraints(maxWidth: 520),
                        decoration: BoxDecoration(
                          color: Colors.blue.withValues(alpha: .08),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              senderName,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(item['message']?.toString() ?? ''),
                            const SizedBox(height: 4),
                            Text(
                              item['created_at']?.toString() ?? '',
                              style: const TextStyle(
                                fontSize: 10,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    minLines: 1,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      hintText: 'Tulis pesan...',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _sending ? null : _send,
                  icon: _sending
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    _api.dispose();
    super.dispose();
  }
}
