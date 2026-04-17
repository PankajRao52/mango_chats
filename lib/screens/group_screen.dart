import 'package:flutter/material.dart';

import '../services/app_backend.dart';

class GroupScreen extends StatefulWidget {
  final AppBackend backend;

  const GroupScreen({super.key, required this.backend});

  @override
  State<GroupScreen> createState() => _GroupScreenState();
}

class _GroupScreenState extends State<GroupScreen> {
  final _createNameController = TextEditingController();
  final _joinCodeController = TextEditingController();
  bool _creating = false;
  bool _joining = false;
  String? _error;
  String? _createdCode;

  @override
  void dispose() {
    _createNameController.dispose();
    _joinCodeController.dispose();
    super.dispose();
  }

  Future<void> _createGroup() async {
    final name = _createNameController.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Enter group name');
      return;
    }
    setState(() {
      _creating = true;
      _error = null;
      _createdCode = null;
    });
    try {
      final code = await widget.backend.createGroup(name);
      if (mounted) {
        setState(() {
          _creating = false;
          _createdCode = code;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _creating = false;
          _error = e.toString();
        });
      }
    }
  }

  Future<void> _joinGroup() async {
    final code = _joinCodeController.text.trim();
    if (code.isEmpty) {
      setState(() => _error = 'Enter group code');
      return;
    }
    setState(() {
      _joining = true;
      _error = null;
    });
    try {
      await widget.backend.joinGroup(code);
      if (mounted) {
        setState(() => _joining = false);
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _joining = false;
          _error = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          title: const Text('Groups'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Create'),
              Tab(text: 'Join'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _CreateTab(
              controller: _createNameController,
              creating: _creating,
              error: _error,
              createdCode: _createdCode,
              onCreate: _createGroup,
            ),
            _JoinTab(
              controller: _joinCodeController,
              joining: _joining,
              error: _error,
              onJoin: _joinGroup,
            ),
          ],
        ),
      ),
    );
  }
}

class _CreateTab extends StatelessWidget {
  final TextEditingController controller;
  final bool creating;
  final String? error;
  final String? createdCode;
  final VoidCallback onCreate;

  const _CreateTab({
    required this.controller,
    required this.creating,
    required this.error,
    required this.createdCode,
    required this.onCreate,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: controller,
            decoration: InputDecoration(
              labelText: 'Group name',
              filled: true,
              fillColor: Color(0xFFFFFFFF).withValues(alpha: 0.06),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            style: const TextStyle(color: Color(0xFFFFFFFF)),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: creating ? null : onCreate,
            child: creating
                ? const SizedBox(
                    height: 24,
                    width: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Create group'),
          ),
          if (createdCode != null) ...[
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF2563EB),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  const Text(
                    'Group created! Share this code:',
                    style: TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 8),
                  SelectableText(
                    createdCode!,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF38BDF8),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (error != null) ...[
            const SizedBox(height: 16),
            Text(error!, style: const TextStyle(color: Colors.redAccent)),
          ],
        ],
      ),
    );
  }
}

class _JoinTab extends StatelessWidget {
  final TextEditingController controller;
  final bool joining;
  final String? error;
  final VoidCallback onJoin;

  const _JoinTab({
    required this.controller,
    required this.joining,
    required this.error,
    required this.onJoin,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: controller,
            decoration: InputDecoration(
              labelText: 'Group code (6 characters)',
              filled: true,
              fillColor: Color(0xFFFFFFFF).withValues(alpha: 0.06),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            style: const TextStyle(color: Color(0xFFFFFFFF)),
            textCapitalization: TextCapitalization.characters,
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: joining ? null : onJoin,
            child: joining
                ? const SizedBox(
                    height: 24,
                    width: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Join group'),
          ),
          if (error != null) ...[
            const SizedBox(height: 16),
            Text(error!, style: const TextStyle(color: Colors.redAccent)),
          ],
        ],
      ),
    );
  }
}
