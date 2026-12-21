import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/profile.dart';
import '../services/db.dart';
import '../theme.dart';
import 'channel_screen.dart';
import 'create_channel_screen.dart';

/// Channels tab: list of all channels with join, leave and (for admins) delete.
class ChannelsScreen extends StatelessWidget {
  const ChannelsScreen({super.key, required this.profile});

  final Profile profile;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: brandGreen,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Naya channel'),
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => CreateChannelScreen(profile: profile),
            ),
          );
        },
      ),
      body: StreamBuilder<Set<String>>(
        stream: Db.joinedIds(profile.uid),
        builder: (context, joinedSnap) {
          final joined = joinedSnap.data ?? <String>{};
          return StreamBuilder<DocList>(
            stream: Db.channelList(),
            builder: (context, snap) {
              if (snap.hasError) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('Channels abhi load nahi hue. Internet check karke dobara kholein.',
                        textAlign: TextAlign.center),
                  ),
                );
              }
              if (!snap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final docs = snap.data!;
              if (docs.isEmpty) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Abhi koi channel nahi hai. Neeche "Naya channel" dabakar pehla channel banayein.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
                itemCount: docs.length,
                itemBuilder: (context, i) {
                  final doc = docs[i];
                  final data = doc.data();
                  final name = (data['name'] as String?) ?? 'Channel';
                  final description = (data['description'] as String?) ?? '';
                  final ownerId = (data['ownerId'] as String?) ?? '';
                  final isJoined = joined.contains(doc.id);
                  final isOwner = ownerId == profile.uid;

                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      contentPadding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
                      leading: const BrandAvatar(icon: Icons.groups),
                      title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(
                        description.isEmpty ? (isJoined ? 'Aap is channel me hain' : 'Join karke posts dekhein') : description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ChannelScreen(
                              channelId: doc.id,
                              channelName: name,
                              profile: profile,
                            ),
                          ),
                        );
                      },
                      trailing: Wrap(
                        spacing: 0,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (isOwner)
                            const Padding(
                              padding: EdgeInsets.only(right: 6),
                              child: Chip(label: Text('Owner')),
                            )
                          else
                            TextButton(
                              onPressed: () {
                                if (isJoined) {
                                  Db.leaveChannel(doc.id, profile.uid);
                                } else {
                                  Db.joinChannel(doc.id, profile.uid);
                                }
                              },
                              child: Text(isJoined ? 'Chhodein' : 'Join karein'),
                            ),
                          if (profile.canEditChannels)
                            IconButton(
                              tooltip: 'Channel hatayein',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => _confirmDelete(context, doc.id, name),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, String channelId, String name) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text('Kya aap "$name" channel hatana chahte hain?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Nahi')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Haan, hatayein')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await Db.deleteChannel(channelId);
    } catch (e) {
      debugPrint('deleteChannel: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Channel abhi nahi hat saka. Dobara koshish karein.')),
        );
      }
    }
  }
}
