import 'package:flutter/material.dart';

import '../models/profile.dart';
import '../services/db.dart';
import '../theme.dart';
import '../util.dart';
import '../widgets/post_card.dart';
import 'create_post_screen.dart';

/// One channel: its posts, newest first. Posting needs membership.
class ChannelScreen extends StatelessWidget {
  const ChannelScreen({
    super.key,
    required this.channelId,
    required this.channelName,
    required this.profile,
  });

  final String channelId;
  final String channelName;
  final Profile profile;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Set<String>>(
      stream: Db.joinedIds(profile.uid),
      builder: (context, joinedSnap) {
        final joined = joinedSnap.data?.contains(channelId) ?? false;
        return Scaffold(
          appBar: AppBar(title: Text(channelName)),
          floatingActionButton: joined
              ? FloatingActionButton.extended(
                  backgroundColor: brandGreen,
                  foregroundColor: Colors.white,
                  icon: const Icon(Icons.edit),
                  label: const Text('Post likhein'),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => CreatePostScreen(
                          profile: profile,
                          channelId: channelId,
                          channelName: channelName,
                        ),
                      ),
                    );
                  },
                )
              : null,
          body: Column(
            children: [
              if (joinedSnap.hasData && !joined)
                Card(
                  margin: const EdgeInsets.all(12),
                  child: ListTile(
                    title: const Text('Aap is channel ke member nahi hain'),
                    subtitle: const Text('Join karke posts dekh aur likh sakte hain'),
                    trailing: FilledButton(
                      onPressed: () => Db.joinChannel(channelId, profile.uid),
                      child: const Text('Join karein'),
                    ),
                  ),
                ),
              Expanded(
                child: StreamBuilder<DocList>(
                  stream: Db.channelPosts(channelId),
                  builder: (context, snap) {
                    if (snap.hasError) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text('Posts abhi load nahi hue.', textAlign: TextAlign.center),
                        ),
                      );
                    }
                    if (!snap.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final docs = [...snap.data!];
                    // Newest first; a post still being written has no time yet, so it shows at the top.
                    docs.sort((a, b) {
                      final ta = timeOf(a.data(), 'createdAt') ?? DateTime.now();
                      final tb = timeOf(b.data(), 'createdAt') ?? DateTime.now();
                      return tb.compareTo(ta);
                    });
                    if (docs.isEmpty) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text('Is channel me abhi koi post nahi hai.', textAlign: TextAlign.center),
                        ),
                      );
                    }
                    return ListView(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 96),
                      children: docs.map((d) => PostCard(doc: d, me: profile)).toList(),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
