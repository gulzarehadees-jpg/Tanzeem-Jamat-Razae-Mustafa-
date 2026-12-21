import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/profile.dart';
import '../services/db.dart';
import '../theme.dart';

/// Write a post for one of the channels the member has joined.
/// If channelId is given (opened from a channel), that channel is preselected.
class CreatePostScreen extends StatefulWidget {
  const CreatePostScreen({
    super.key,
    required this.profile,
    this.channelId,
    this.channelName,
  });

  final Profile profile;
  final String? channelId;
  final String? channelName;

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final _text = TextEditingController();
  final _picker = ImagePicker();
  String? _channelId;
  String? _channelName;
  XFile? _media;
  bool _isVideo = false;
  bool _busy = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    _channelId = widget.channelId;
    _channelName = widget.channelName;
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 80,
      );
      if (file != null) {
        setState(() {
          _media = file;
          _isVideo = false;
        });
      }
    } catch (e) {
      debugPrint('pickImage: $e');
      _showError('Photo nahi chun saki. Dobara koshish karein.');
    }
  }

  Future<void> _pickVideo() async {
    try {
      final file = await _picker.pickVideo(source: ImageSource.gallery);
      if (file != null) {
        setState(() {
          _media = file;
          _isVideo = true;
        });
      }
    } catch (e) {
      debugPrint('pickVideo: $e');
      _showError('Video nahi chun saka. Dobara koshish karein.');
    }
  }

  void _showError(String msg) {
    if (mounted) setState(() => _message = msg);
  }

  Future<void> _publish() async {
    final text = _text.text.trim();
    final channelId = _channelId;
    final channelName = _channelName;

    if (channelId == null || channelName == null) {
      _showError('Pehle channel chunein.');
      return;
    }
    if (text.isEmpty && _media == null) {
      _showError('Kuch likhein ya photo/video chunein.');
      return;
    }
    if (text.length > 5000) {
      _showError('Post 5000 akshar se chhoti rakhein.');
      return;
    }

    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      String? mediaUrl;
      String? mediaType;
      if (_media != null) {
        mediaUrl = await Db.uploadMedia(
          uid: widget.profile.uid,
          localPath: _media!.path,
          isVideo: _isVideo,
        );
        mediaType = _isVideo ? 'video' : 'image';
      }
      await Db.createPost(
        channelId: channelId,
        channelName: channelName,
        uid: widget.profile.uid,
        authorName: widget.profile.displayName,
        text: text,
        mediaUrl: mediaUrl,
        mediaType: mediaType,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Post ho gayi.')),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      debugPrint('publish post: $e');
      _showError('Post abhi nahi ho saki. Internet check karke dobara koshish karein.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final preselected = widget.channelId != null;
    return Scaffold(
      appBar: AppBar(title: const Text('Naya post')),
      body: StreamBuilder<Set<String>>(
        stream: Db.joinedIds(widget.profile.uid),
        builder: (context, joinedSnap) {
          final joined = joinedSnap.data ?? <String>{};
          return StreamBuilder<DocList>(
            stream: Db.channelList(),
            builder: (context, snap) {
              final channels = (snap.data ?? const [])
                  .where((d) => joined.contains(d.id))
                  .toList();
              final ids = channels.map((d) => d.id).toSet();
              final selected = ids.contains(_channelId) ? _channelId : null;

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (preselected)
                    InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Channel',
                        border: OutlineInputBorder(),
                      ),
                      child: Text(_channelName ?? ''),
                    )
                  else
                    DropdownButtonFormField<String>(
                      value: selected,
                      decoration: const InputDecoration(
                        labelText: 'Channel chunein',
                        border: OutlineInputBorder(),
                      ),
                      items: channels
                          .map((d) => DropdownMenuItem<String>(
                                value: d.id,
                                child: Text((d.data()['name'] as String?) ?? 'Channel'),
                              ))
                          .toList(),
                      onChanged: _busy
                          ? null
                          : (v) {
                              final match = channels.where((d) => d.id == v);
                              setState(() {
                                _channelId = v;
                                _channelName = match.isEmpty
                                    ? null
                                    : (match.first.data()['name'] as String?);
                              });
                            },
                    ),
                  if (!preselected && channels.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text('Pehle kisi channel me join karein.'),
                    ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _text,
                    enabled: !_busy,
                    minLines: 4,
                    maxLines: 10,
                    maxLength: 5000,
                    decoration: const InputDecoration(
                      hintText: 'Yahan likhein...',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: _busy ? null : _pickPhoto,
                        icon: const Icon(Icons.photo_outlined),
                        label: const Text('Photo'),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: _busy ? null : _pickVideo,
                        icon: const Icon(Icons.videocam_outlined),
                        label: const Text('Video'),
                      ),
                    ],
                  ),
                  if (_media != null) ...[
                    const SizedBox(height: 8),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(_isVideo ? Icons.movie_outlined : Icons.image_outlined, color: brandGreen),
                      title: Text(_isVideo ? 'Video chuni gayi' : 'Photo chuni gayi'),
                      trailing: IconButton(
                        tooltip: 'Hatayein',
                        icon: const Icon(Icons.close),
                        onPressed: _busy ? null : () => setState(() => _media = null),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _busy || (_channelId == null) ? null : _publish,
                    child: Text(_busy ? 'Post ho rahi hai...' : 'Post karein'),
                  ),
                  if (_message != null) ...[
                    const SizedBox(height: 12),
                    Text(_message!, textAlign: TextAlign.center),
                  ],
                ],
              );
            },
          );
        },
      ),
    );
  }
}
