import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models/profile.dart';
import '../services/db.dart';

/// Create a new channel. The creator becomes its owner and first member.
class CreateChannelScreen extends StatefulWidget {
  const CreateChannelScreen({super.key, required this.profile});

  final Profile profile;

  @override
  State<CreateChannelScreen> createState() => _CreateChannelScreenState();
}

class _CreateChannelScreenState extends State<CreateChannelScreen> {
  final _name = TextEditingController();
  final _description = TextEditingController();
  bool _busy = false;
  String? _message;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final description = _description.text.trim();
    if (name.isEmpty) {
      setState(() => _message = 'Channel ka naam likhein.');
      return;
    }
    if (name.length > 60 || description.length > 300) {
      setState(() => _message = 'Naam 60 akshar aur tafseel 300 akshar se chhoti rakhein.');
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await Db.createChannel(uid: widget.profile.uid, name: name, description: description);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Channel ban gaya.')),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      debugPrint('createChannel: $e');
      if (mounted) {
        setState(() => _message = 'Channel abhi nahi ban saka. Dobara koshish karein.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Naya channel')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _name,
            enabled: !_busy,
            maxLength: 60,
            decoration: const InputDecoration(
              labelText: 'Channel ka naam',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _description,
            enabled: !_busy,
            minLines: 2,
            maxLines: 4,
            maxLength: 300,
            decoration: const InputDecoration(
              labelText: 'Tafseel (optional)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _busy ? null : _save,
            child: Text(_busy ? 'Ban raha hai...' : 'Channel banayein'),
          ),
          if (_message != null) ...[
            const SizedBox(height: 12),
            Text(_message!, textAlign: TextAlign.center),
          ],
        ],
      ),
    );
  }
}
