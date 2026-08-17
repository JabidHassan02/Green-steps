import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CommunityFeedPage extends StatefulWidget {
  const CommunityFeedPage({super.key});

  @override
  State<CommunityFeedPage> createState() => _CommunityFeedPageState();
}

class _CommunityFeedPageState extends State<CommunityFeedPage> {
  final _sb = Supabase.instance.client;
  final _textCtrl = TextEditingController();
  final _picker = ImagePicker();

  List<Map<String, dynamic>> _messages = [];
  bool _loading = true;
  bool _sending = false;

  RealtimeChannel? _channel;
  Timer? _poller;

  @override
  void initState() {
    super.initState();
    _load();            // initial fetch
    _subscribeRealtime(); // live updates
    _startPoller();       // 1s fallback poller
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    _channel?.unsubscribe();
    _poller?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final rows = await _sb
          .from('chat_messages')
          .select('id, user_id, sender_name, content, image_url, created_at')
          .order('created_at', ascending: false);

      final list = (rows as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();

      if (!mounted) return;
      setState(() {
        _messages = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Load failed: $e')));
    }
  }

  void _subscribeRealtime() {
    _channel?.unsubscribe();
    _channel = _sb
        .channel('public:chat_messages')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'chat_messages',
          callback: (_) => _load(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.delete,
          schema: 'public',
          table: 'chat_messages',
          callback: (_) => _load(),
        )
        .subscribe();
  }

  void _startPoller() {
    _poller?.cancel();
    _poller = Timer.periodic(const Duration(seconds: 1), (_) {
      // Gentle 1s polling fallback to ensure UI updates even if Realtime drops
      _load();
    });
  }

  Future<void> _sendText() async {
    final user = _sb.auth.currentUser;
    final txt = _textCtrl.text.trim();
    if (user == null || txt.isEmpty) return;

    setState(() => _sending = true);
    try {
      final Map<String, dynamic>? prof = await _sb
          .from('profiles')
          .select('full_name')
          .eq('id', user.id)
          .maybeSingle();

      final String? fullName = (prof?['full_name'] as String?)?.trim();
      final senderName = (fullName != null && fullName.isNotEmpty)
          ? fullName
          : (user.email?.split('@').first ?? 'User');

      await _sb.from('chat_messages').insert({
        'user_id': user.id,
        'sender_name': senderName,
        'content': txt,
        'image_url': null,
      });

      _textCtrl.clear();
      // Realtime/poller will update the list
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Send failed: $e')));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _sendImage() async {
    final user = _sb.auth.currentUser;
    if (user == null) return;

    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked == null) return;

    setState(() => _sending = true);
    try {
      final file = File(picked.path);
      final filename =
          '${user.id}/${DateTime.now().millisecondsSinceEpoch}_${picked.name}';

      await _sb.storage.from('chat-uploads').upload(filename, file);
      final publicUrl = _sb.storage.from('chat-uploads').getPublicUrl(filename);

      final Map<String, dynamic>? prof = await _sb
          .from('profiles')
          .select('full_name')
          .eq('id', user.id)
          .maybeSingle();

      final String? fullName = (prof?['full_name'] as String?)?.trim();
      final senderName = (fullName != null && fullName.isNotEmpty)
          ? fullName
          : (user.email?.split('@').first ?? 'User');

      await _sb.from('chat_messages').insert({
        'user_id': user.id,
        'sender_name': senderName,
        'content': null,
        'image_url': publicUrl,
      });

      // Realtime/poller will update list
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Image upload failed: $e')));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _deleteMessage(int id) async {
    try {
      await _sb.from('chat_messages').delete().eq('id', id);
      // Realtime/poller will update list
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Delete failed: $e')));
    }
  }

  bool _isOwn(Map row) {
    final uid = _sb.auth.currentUser?.id;
    return uid != null && row['user_id'] == uid;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Community Chat'),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFE8F5E9), Color(0xFFC8E6C9)],
          ),
        ),
        child: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : Column(
                  children: [
                    // Scrollable list or empty state (always present)
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: _load,
                        child: _messages.isEmpty
                            ? ListView(
                                physics:
                                    const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 12),
                                children: const [
                                  SizedBox(height: 40),
                                  Center(
                                    child: Text(
                                      'Be the first to send a message!',
                                    ),
                                  ),
                                ],
                              )
                            : ListView.separated(
                                reverse: true,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
                                itemCount: _messages.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 8),
                                itemBuilder: (context, i) {
                                  final row = _messages[i];
                                  final id = row['id'] as int?;
                                  final name =
                                      (row['sender_name'] as String?) ??
                                          'User';
                                  final content =
                                      row['content'] as String?;
                                  final imageUrl =
                                      row['image_url'] as String?;
                                  final tsStr =
                                      row['created_at']?.toString();
                                  final ts = tsStr != null
                                      ? DateTime.tryParse(tsStr)
                                      : null;
                                  final isMine = _isOwn(row);

                                  return Align(
                                    alignment: isMine
                                        ? Alignment.centerRight
                                        : Alignment.centerLeft,
                                    child: Dismissible(
                                      key: ValueKey(id ?? i),
                                      direction: isMine
                                          ? DismissDirection.endToStart
                                          : DismissDirection.none,
                                      background: Container(
                                        alignment: Alignment.centerRight,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 16),
                                        decoration: BoxDecoration(
                                          color: Colors.red.shade100,
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                        child: const Icon(
                                          Icons.delete_forever,
                                          color: Colors.red,
                                        ),
                                      ),
                                      confirmDismiss: (dir) async {
                                        if (!isMine || id == null) return false;
                                        return await showDialog(
                                              context: context,
                                              builder: (_) => AlertDialog(
                                                title: const Text(
                                                    'Delete message?'),
                                                content: const Text(
                                                    'This action cannot be undone.'),
                                                actions: [
                                                  TextButton(
                                                    onPressed: () =>
                                                        Navigator.pop(
                                                            context, false),
                                                    child:
                                                        const Text('Cancel'),
                                                  ),
                                                  ElevatedButton(
                                                    onPressed: () =>
                                                        Navigator.pop(
                                                            context, true),
                                                    child:
                                                        const Text('Delete'),
                                                  ),
                                                ],
                                              ),
                                            ) ??
                                            false;
                                      },
                                      onDismissed: (_) {
                                        if (id != null) _deleteMessage(id);
                                      },
                                      child: Container(
                                        constraints: const BoxConstraints(
                                            maxWidth: 320),
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: isMine
                                              ? Colors.green.shade600
                                              : Colors.white,
                                          borderRadius:
                                              BorderRadius.circular(14),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black
                                                  .withOpacity(0.06),
                                              blurRadius: 6,
                                              offset: const Offset(0, 3),
                                            ),
                                          ],
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                Text(
                                                  name,
                                                  style: theme
                                                      .textTheme.labelMedium
                                                      ?.copyWith(
                                                    color: isMine
                                                        ? Colors.white
                                                        : Colors.black87,
                                                    fontWeight:
                                                        FontWeight.w700,
                                                  ),
                                                ),
                                                if (ts != null)
                                                  Text(
                                                    '${ts.hour.toString().padLeft(2, '0')}:${ts.minute.toString().padLeft(2, '0')}',
                                                    style: theme
                                                        .textTheme.labelSmall
                                                        ?.copyWith(
                                                      color: isMine
                                                          ? Colors.white70
                                                          : Colors.black45,
                                                    ),
                                                  ),
                                              ],
                                            ),
                                            const SizedBox(height: 6),
                                            if (content != null &&
                                                content.isNotEmpty)
                                              Text(
                                                content,
                                                style: theme
                                                    .textTheme.bodyMedium
                                                    ?.copyWith(
                                                  color: isMine
                                                      ? Colors.white
                                                      : Colors.black87,
                                                ),
                                              ),
                                            if (imageUrl != null &&
                                                imageUrl.isNotEmpty) ...[
                                              const SizedBox(height: 8),
                                              ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                                child: Image.network(
                                                  imageUrl,
                                                  fit: BoxFit.cover,
                                                  loadingBuilder:
                                                      (c, w, p) => p == null
                                                          ? w
                                                          : SizedBox(
                                                              height: 140,
                                                              child: Center(
                                                                child:
                                                                    CircularProgressIndicator(
                                                                  value: p.expectedTotalBytes !=
                                                                          null
                                                                      ? p.cumulativeBytesLoaded /
                                                                          p.expectedTotalBytes!
                                                                      : null,
                                                                ),
                                                              ),
                                                            ),
                                                  errorBuilder: (c, e, s) =>
                                                      Container(
                                                    height: 140,
                                                    color: Colors.black12,
                                                    alignment: Alignment.center,
                                                    child: const Icon(
                                                      Icons.broken_image,
                                                      size: 32,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
                    ),

                    // Composer (ALWAYS visible)
                    Container(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                      color: Colors.transparent,
                      child: Row(
                        children: [
                          IconButton(
                            tooltip: 'Send image',
                            icon:
                                const Icon(Icons.photo_library_outlined),
                            color: Colors.green.shade700,
                            onPressed: _sending ? null : _sendImage,
                          ),
                          Expanded(
                            child: TextField(
                              controller: _textCtrl,
                              minLines: 1,
                              maxLines: 4,
                              decoration: InputDecoration(
                                hintText: 'Write a message…',
                                filled: true,
                                fillColor: Colors.white,
                                contentPadding:
                                    const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 12),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(20),
                                  borderSide: BorderSide(
                                      color: Colors.green.shade200),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(20),
                                  borderSide: BorderSide(
                                      color: Colors.green.shade200),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(20),
                                  borderSide: BorderSide(
                                      color: Colors.green.shade600,
                                      width: 2),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton.icon(
                            onPressed: _sending ? null : _sendText,
                            icon: _sending
                                ? const SizedBox(
                                    height: 16,
                                    width: 16,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2),
                                  )
                                : const Icon(Icons.send_rounded, size: 18),
                            label: const Text('Send'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green.shade600,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
