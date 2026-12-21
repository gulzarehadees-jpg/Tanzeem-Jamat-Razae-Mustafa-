import 'package:flutter/material.dart';

import '../models/profile.dart';
import '../services/db.dart';
import '../theme.dart';
import '../widgets/post_card.dart';
import 'create_post_screen.dart';

/// Home tab: posts from channels the member has joined, newest first.
class FeedScreen extends StatelessWidget {
  const FeedScreen({super.key, required this.profile});

  final Profile profile;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Set<String>>(
      stream: Db.joinedIds(profile.uid),
      builder: (context, joinedSnap) {
        final joined = joinedSnap.data ?? <String>{};
        return StreamBuilder<DocList>(
          stream: Db.feed(),
          builder: (context, postSnap) {
            if (postSnap.hasError) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('Posts abhi load nahi hue. Internet check karke dobara kholein.',
                      textAlign: TextAlign.center),
                ),
              );
            }
            if (!postSnap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final posts = postSnap.data!
                .where((d) => joined.contains(d.data()['channelId']))
                .toList();

            return ListView(
              padding: const EdgeInsets.all(12),
              children: [
                Card(
                  child: ListTile(
                    leading: const BrandAvatar(icon: Icons.edit),
                    title: const Text('Aap kya share karna chahte hain?'),
                    subtitle: const Text('Likhein, photo ya video dalein'),
                    trailing: const Icon(Icons.add_circle, color: brandGreen),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => CreatePostScreen(profile: profile),
                        ),
                      );
                    },
                  ),
                ),
                if (posts.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Abhi koi post nahi hai. Channels tab me jaakar kisi channel me join karein, '
                      'ya apna channel banayein.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ...posts.map((d) => PostCard(doc: d, me: profile)),
              ],
            );
          },
        );
      },
    );
  }
}
