import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../config.dart';
import '../models/profile.dart';
import '../services/auth_service.dart';
import '../services/db.dart';
import '../services/notifications.dart';
import 'admin_screen.dart';
import 'channels_screen.dart';
import 'feed_screen.dart';
import 'profile_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  late final String _uid;

  @override
  void initState() {
    super.initState();
    _uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    _setup();
  }

  Future<void> _setup() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      await AuthService.ensureProfile(user);
      await Notifications.setup(user.uid);
    } catch (e) {
      debugPrint('profile/notification setup: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Profile>(
      stream: Db.profile(_uid),
      builder: (context, snapshot) {
        final profile = snapshot.data ?? Profile.fromDoc(_uid, null);
        if (profile.blocked) {
          return Scaffold(
            appBar: AppBar(title: const Text(appTitle)),
            body: const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Aap ka account abhi band hai. Mazeed maloomat ke liye Admin se rabta karein.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          );
        }

        final pages = <Widget>[
          FeedScreen(profile: profile),
          ChannelsScreen(profile: profile),
          if (profile.isAdmin) AdminScreen(profile: profile),
          ProfileScreen(profile: profile),
        ];
        final index = _tab.clamp(0, pages.length - 1);

        return Scaffold(
          appBar: AppBar(
            title: const Text(appTitle, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          ),
          body: pages[index],
          bottomNavigationBar: NavigationBar(
            selectedIndex: index,
            onDestinationSelected: (v) => setState(() => _tab = v),
            destinations: [
              const NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home),
                label: 'Home',
              ),
              const NavigationDestination(
                icon: Icon(Icons.groups_outlined),
                selectedIcon: Icon(Icons.groups),
                label: 'Channels',
              ),
              if (profile.isAdmin)
                const NavigationDestination(
                  icon: Icon(Icons.admin_panel_settings_outlined),
                  selectedIcon: Icon(Icons.admin_panel_settings),
                  label: 'Admin',
                ),
              const NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: 'Profile',
              ),
            ],
          ),
        );
      },
    );
  }
}
