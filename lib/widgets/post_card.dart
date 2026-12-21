import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/profile.dart';
import '../services/db.dart';
import '../theme.dart';
import '../util.dart';

class PostCard extends StatelessWidget {
  const PostCard({super.key, required this.doc, required this.me});

  final QueryDocumentSnapshot<Json> doc;
  final Profile me;

  @override
  Widget build(BuildContext context) {
    final data = doc.data();
    final postId = doc.id;
    final authorId = (data['authorId'] as String?) ?? '';
    final text = (data['text'] as String?) ?? '';
    final mediaUrl = data['mediaUrl'] as String?;
    final mediaType = data['mediaType'] as String?;
    final canDelete = authorId == me.uid || me.canDeletePosts;

    return Card(
      margin: const EdgeInsets.only(top: 10),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const BrandAvatar(icon: Icons.campaign),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (data['channelName'] as String?) ?? 'Channel',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        '${(data['authorName'] as String?) ?? 'Member'} • ${timeAgo(timeOf(data, 'createdAt'))}',
                        style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                if (canDelete)
                  IconButton(
                    tooltip: 'Post hatayein',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _confirmDelete(context, postId),
                  ),
              ],
            ),
            if (text.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(text, style: const TextStyle(height: 1.5, fontSize: 15)),
            ],
            if (mediaUrl != null && mediaUrl.isNotEmpty) ...[
              const SizedBox(height: 10),
              _Media(url: mediaUrl, isVideo: mediaType == 'video'),
            ],
            const Divider(height: 22),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _LikeButton(postId: postId, uid: me.uid),
                _CommentButton(postId: postId, me: me),
                TextButton.icon(
                  onPressed: () {
                    Share.share('$text\n${mediaUrl ?? ''}'.trim());
                  },
                  icon: const Icon(Icons.share_outlined),
                  label: const Text('Share'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, String postId) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: const Text('Kya aap ye post hatana chahte hain?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Nahi')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Haan, hatayein')),
        ],
      ),
    );
    if (ok == true) {
      try {
        await Db.deletePost(postId);
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Post abhi nahi hat saka. Dobara koshish karein.')),
          );
        }
      }
    }
  }
}

class _Media extends StatelessWidget {
  const _Media({required this.url, required this.isVideo});

  final String url;
  final bool isVideo;

  @override
  Widget build(BuildContext context) {
    if (isVideo) {
      return InkWell(
        onTap: () {
          launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
        },
        child: Container(
          height: 180,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.black87,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.play_circle_fill, color: Colors.white, size: 52),
              SizedBox(height: 6),
              Text('Video dekhne ke liye tap karein', style: TextStyle(color: Colors.white)),
            ],
          ),
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image.network(
        url,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stack) => Container(
          height: 120,
          color: Colors.grey.shade200,
          alignment: Alignment.center,
          child: const Text('Tasveer load nahi ho saki'),
        ),
      ),
    );
  }
}

class _LikeButton extends StatelessWidget {
  const _LikeButton({required this.postId, required this.uid});

  final String postId;
  final String uid;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<String>>(
      stream: Db.likers(postId),
      builder: (context, snap) {
        final likers = snap.data ?? const <String>[];
        final liked = likers.contains(uid);
        return TextButton.icon(
          onPressed: () => Db.setLike(postId, uid, !liked),
          icon: Icon(
            liked ? Icons.favorite : Icons.favorite_border,
            color: liked ? Colors.red : null,
          ),
          label: Text('Like ${likers.length}'),
        );
      },
    );
  }
}

class _CommentButton extends StatelessWidget {
  const _CommentButton({required this.postId, required this.me});

  final String postId;
  final Profile me;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocList>(
      stream: Db.comments(postId),
      builder: (context, snap) {
        final count = snap.data?.length ?? 0;
        return TextButton.icon(
          onPressed: () {
            showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              builder: (_) => CommentsSheet(postId: postId, me: me),
            );
          },
          icon: const Icon(Icons.mode_comment_outlined),
          label: Text('Comment $count'),
        );
      },
    );
  }
}

class CommentsSheet extends StatefulWidget {
  const CommentsSheet({super.key, required this.postId, required this.me});

  final String postId;
  final Profile me;

  @override
  State<CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<CommentsSheet> {
  final _controller = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    setState(() => _sending = true);
    try {
      await Db.addComment(
        postId: widget.postId,
        uid: widget.me.uid,
        authorName: widget.me.displayName,
        text: text,
      );
      _controller.clear();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Comment nahi ho saka. Dobara koshish karein.')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: SizedBox(
        height: 460,
        child: Column(
          children: [
            const SizedBox(height: 10),
            const Text('Comments', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const Divider(),
            Expanded(
              child: StreamBuilder<DocList>(
                stream: Db.comments(widget.postId),
                builder: (context, snap) {
                  final docs = snap.data ?? const <QueryDocumentSnapshot<Json>>[];
                  if (docs.isEmpty) {
                    return const Center(child: Text('Abhi koi comment nahi.'));
                  }
                  return ListView(
                    children: docs.map((d) {
                      final c = d.data();
                      final mine = c['authorId'] == widget.me.uid;
                      return ListTile(
                        title: Text((c['authorName'] as String?) ?? 'Member'),
                        subtitle: Text((c['text'] as String?) ?? ''),
                        trailing: (mine || widget.me.canDeletePosts)
                            ? IconButton(
                                icon: const Icon(Icons.close, size: 18),
                                onPressed: () => Db.deleteComment(widget.postId, d.id),
                              )
                            : null,
                      );
                    }).toList(),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      maxLength: 1000,
                      decoration: const InputDecoration(
                        hintText: 'Comment likhein...',
                        counterText: '',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _sending ? null : _send,
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
