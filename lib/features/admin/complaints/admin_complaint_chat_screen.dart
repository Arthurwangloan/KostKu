import 'package:flutter/material.dart';

import '../../../core/constants/api_constants.dart';
import '../../../services/api_service.dart';
import '../../../services/storage_service.dart';

class AdminComplaintChatScreen extends StatefulWidget {
  final Map<String, dynamic> complaint;

  const AdminComplaintChatScreen({super.key, required this.complaint});

  @override
  State<AdminComplaintChatScreen> createState() =>
      _AdminComplaintChatScreenState();
}

class _AdminComplaintChatScreenState extends State<AdminComplaintChatScreen> {
  final ApiService _api = ApiService();
  final StorageService _storage = StorageService();
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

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

  Future<String> _getToken() async {
    final token = await _storage.getToken();

    if (token == null || token.isEmpty) {
      throw Exception('Sesi login tidak ditemukan.');
    }

    return token;
  }

  Future<void> _loadMessages() async {
    try {
      final token = await _getToken();

      final response = await _api.get(
        '${ApiConstants.complaints}/$_complaintId/messages',
        token: token,
      );

      final data = response['data'];

      if (data is! List) {
        throw Exception('Format pesan tidak valid.');
      }

      if (!mounted) return;

      setState(() {
        _messages = data
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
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
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _sendMessage() async {
    final message = _controller.text.trim();

    if (message.isEmpty || _sending) return;

    setState(() => _sending = true);

    try {
      final token = await _getToken();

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
      if (mounted) {
        setState(() => _sending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Chat: ${widget.complaint['title'] ?? 'Keluhan'}'),
        actions: [
          IconButton(
            onPressed: _loading ? null : _loadMessages,
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat ulang pesan',
          ),
        ],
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
                ? const Center(child: Text('Belum ada pesan dari penghuni.'))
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
                            color: Colors.blue.withValues(alpha: 0.08),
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
                        hintText: 'Balas pesan penghuni...',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _sending ? null : _sendMessage,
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
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    _api.dispose();
    super.dispose();
  }
}
