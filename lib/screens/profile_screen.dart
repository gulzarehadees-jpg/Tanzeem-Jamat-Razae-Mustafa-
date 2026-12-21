import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/profile.dart';
import '../services/auth_service.dart';
import '../services/db.dart';
import '../theme.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.profile});

  final Profile profile;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final TextEditingController _name;
  bool _busy = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.profile.name);
  }

  @override
  void didUpdateWidget(covariant ProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Keep the box in sync when the saved name changes from the server.
    if (oldWidget.profile.name != widget.profile.name && !_busy &&
        _name.text == oldWidget.profile.name) {
      _name.text = widget.profile.name;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _saveName() async {
    final name = _name.text.trim();
    if (name.isEmpty || name.length > 60) {
      setState(() => _message = 'Naam 1 se 60 akshar ke beech likhein.');
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await Db.saveName(widget.profile.uid, name);
      if (mounted) setState(() => _message = 'Naam save ho gaya.');
    } catch (e) {
      debugPrint('saveName: $e');
      if (mounted) setState(() => _message = 'Naam abhi save nahi ho saka. Dobara koshish karein.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signOut() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: const Text('Kya aap logout karna chahte hain?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Nahi')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Haan, logout')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await AuthService.signOut();
    } catch (e) {
      debugPrint('signOut: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Logout abhi nahi ho saka. Dobara koshish karein.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.profile;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Center(child: BrandAvatar(icon: Icons.person, radius: 40)),
        const SizedBox(height: 12),
        Center(
          child: Text(
            p.displayName,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 4),
        Center(child: Text(p.roleLabel, style: const TextStyle(color: brandGreen))),
        const SizedBox(height: 24),
        TextField(
          controller: _name,
          enabled: !_busy,
          maxLength: 60,
          decoration: const InputDecoration(
            labelText: 'Aap ka naam',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: _busy ? null : _saveName,
          child: Text(_busy ? 'Save ho raha hai...' : 'Naam save karein'),
        ),
        if (_message != null) ...[
          const SizedBox(height: 8),
          Text(_message!, textAlign: TextAlign.center),
        ],
        const SizedBox(height: 24),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.phone_outlined),
          title: const Text('Mobile number'),
          subtitle: Text(p.phone.isEmpty ? '-' : p.phone),
        ),
        const Divider(),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _signOut,
          icon: const Icon(Icons.logout),
          label: const Text('Logout'),
        ),
      ],
    );
  }
}
