import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/profile.dart';
import '../services/db.dart';
import '../theme.dart';

/// Admin tab. Main admin manages users (roles, permissions, block).
/// Sub admin sees users and can delete channels only if given that permission.
/// Firestore rules enforce the same limits; the screen only hides what is not allowed.
class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key, required this.profile});

  final Profile profile;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          const TabBar(
            tabs: [
              Tab(text: 'Users'),
              Tab(text: 'Channels'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                _UsersList(me: profile),
                _ChannelsAdmin(me: profile),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _UsersList extends StatelessWidget {
  const _UsersList({required this.me});

  final Profile me;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Profile>>(
      stream: Db.allUsers(),
      builder: (context, snap) {
        if (snap.hasError) {
          return const Center(child: Text('Users abhi load nahi hue.'));
        }
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final users = snap.data!;
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
          itemCount: users.length,
          itemBuilder: (context, i) {
            final u = users[i];
            final isMe = u.uid == me.uid;
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: BrandAvatar(icon: u.blocked ? Icons.block : Icons.person),
                title: Text(
                  isMe ? '${u.displayName} (aap)' : u.displayName,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  '${u.roleLabel}${u.blocked ? ' • Band' : ''}\n${u.phone}',
                ),
                isThreeLine: true,
                trailing: (me.isMain && !isMe && !u.isMain)
                    ? PopupMenuButton<String>(
                        tooltip: 'Options',
                        onSelected: (v) => _onAction(context, u, v),
                        itemBuilder: (_) => [
                          if (!u.isSub)
                            const PopupMenuItem(value: 'make_sub', child: Text('Sub admin banayein')),
                          if (u.isSub)
                            const PopupMenuItem(value: 'make_member', child: Text('Member banayein')),
                          if (u.isSub)
                            const PopupMenuItem(value: 'perms', child: Text('Permissions badlein')),
                          PopupMenuItem(
                            value: 'block',
                            child: Text(u.blocked ? 'Account kholein' : 'Account band karein'),
                          ),
                        ],
                      )
                    : null,
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _onAction(BuildContext context, Profile u, String action) async {
    try {
      switch (action) {
        case 'make_sub':
          await Db.setRole(u.uid, 'sub_admin');
          break;
        case 'make_member':
          await Db.setRole(u.uid, 'member');
          break;
        case 'block':
          await Db.setBlocked(u.uid, !u.blocked);
          break;
        case 'perms':
          if (context.mounted) await _editPerms(context, u);
          return;
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Badlav save ho gaya.')),
        );
      }
    } catch (e) {
      debugPrint('admin action $action: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Badlav abhi save nahi ho saka. Dobara koshish karein.')),
        );
      }
    }
  }

  Future<void> _editPerms(BuildContext context, Profile u) async {
    var moderate = u.canModerate;
    var manage = u.canManageChannels;
    final save = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text('${u.displayName} ki permissions'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Posts moderate karna (kisi bhi post ko hatana)'),
                value: moderate,
                onChanged: (v) => setLocal(() => moderate = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Channels manage karna (channel hatana)'),
                value: manage,
                onChanged: (v) => setLocal(() => manage = v),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
          ],
        ),
      ),
    );
    if (save != true) return;
    try {
      await Db.setPerms(u.uid, moderatePosts: moderate, manageChannels: manage);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Permissions save ho gayi.')),
        );
      }
    } catch (e) {
      debugPrint('setPerms: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Permissions abhi save nahi ho saki.')),
        );
      }
    }
  }
}

class _ChannelsAdmin extends StatelessWidget {
  const _ChannelsAdmin({required this.me});

  final Profile me;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocList>(
      stream: Db.channelList(),
      builder: (context, snap) {
        if (snap.hasError) {
          return const Center(child: Text('Channels abhi load nahi hue.'));
        }
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snap.data!;
        if (docs.isEmpty) {
          return const Center(child: Text('Abhi koi channel nahi hai.'));
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
          itemCount: docs.length,
          itemBuilder: (context, i) {
            final doc = docs[i];
            final name = (doc.data()['name'] as String?) ?? 'Channel';
            final owner = (doc.data()['ownerId'] as String?) ?? '';
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: const BrandAvatar(icon: Icons.groups),
                title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(owner == me.uid ? 'Aap ka channel' : 'Channel'),
                trailing: me.canEditChannels
                    ? IconButton(
                        tooltip: 'Channel hatayein',
                        icon: const Icon(Icons.delete_outline, color: brandGreen),
                        onPressed: () => _delete(context, doc.id, name),
                      )
                    : null,
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _delete(BuildContext context, String channelId, String name) async {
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
      debugPrint('admin deleteChannel: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Channel abhi nahi hat saka.')),
        );
      }
    }
  }
}
