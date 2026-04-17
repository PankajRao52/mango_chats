import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:permission_handler/permission_handler.dart';

import '../services/app_backend.dart';
import '../widgets/avatar_widget.dart';

class ContactsScreen extends StatefulWidget {
  final AppBackend backend;

  const ContactsScreen({super.key, required this.backend});

  @override
  State<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen> {
  List<Contact> _contacts = [];
  List<Map<String, dynamic>> _appUsers = [];
  bool _loading = false;
  String? _error;
  bool _permissionDenied = false;

  final TextEditingController _searchController = TextEditingController();
  Map<String, dynamic>? _searchedUser;
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _loadContacts();
    _searchController.addListener(_onSearchChanged);
  }

  void _onSearchChanged() {
    final text = _searchController.text.trim();
    if (text.isEmpty) {
      if (mounted) {
        setState(() {
          _searchedUser = null;
        });
      }
    }
  }

  Future<void> _searchUserById() async {
    final text = _searchController.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _isSearching = true;
      _searchedUser = null;
    });

    try {
      final user = await widget.backend.findUserByCode(text);
      if (mounted) {
        setState(() {
          _searchedUser = user;
          _isSearching = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isSearching = false;
        });
      }
    }
  }

  Future<void> _loadContacts() async {
    setState(() {
      _loading = true;
      _error = null;
      _permissionDenied = false;
    });

    try {
      bool permissionGranted = await FlutterContacts.requestPermission();

      if (!permissionGranted) {
        if (mounted) {
          setState(() {
            _loading = false;
            _permissionDenied = true;
          });
        }
        return;
      }

      final contacts = await FlutterContacts.getContacts(
        withProperties: true,
        withPhoto: false,
      );
      final phones = contacts
          .expand((c) => c.phones)
          .map((p) => p.number.replaceAll(RegExp(r'\D'), ''))
          .where((p) => p.length >= 10)
          .toSet()
          .toList();

      List<Map<String, dynamic>> appUsers = [];
      if (phones.isNotEmpty) {
        appUsers = await widget.backend.findUsersByPhones(phones);
      }

      if (mounted) {
        setState(() {
          _contacts = contacts;
          _appUsers = appUsers;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Contacts & Search'),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loading ? null : _loadContacts,
          ),
        ],
      ),
      body: Column(
        children: [
          _buildSearchBar(),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: TextField(
        controller: _searchController,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          hintText: 'Search user by Mango ID or Name...',
          hintStyle: const TextStyle(color: Colors.white54),
          filled: true,
          fillColor: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1E293B) : Colors.white,
          prefixIcon: const Icon(Icons.search, color: Color(0xFF38BDF8)),
          suffixIcon: IconButton(
            icon: const Icon(Icons.arrow_forward),
            color: const Color(0xFF38BDF8),
            onPressed: _searchUserById,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(24),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 0),
        ),
        onSubmitted: (_) => _searchUserById(),
      ),
    );
  }

  Widget _buildBody() {
    if (_permissionDenied) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.contact_phone, size: 64, color: Colors.white54),
              const SizedBox(height: 16),
              const Text(
                'Contacts permission is needed to find friends using Mango Chats.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () => openAppSettings(),
                child: const Text('Open settings'),
              ),
            ],
          ),
        ),
      );
    }

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _error!,
                style: const TextStyle(color: Colors.redAccent),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              TextButton(onPressed: _loadContacts, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }

    if (_contacts.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(Icons.people_outline, size: 64, color: Colors.white54),
              SizedBox(height: 16),
              Text(
                'No contacts found on this device',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70),
              ),
            ],
          ),
        ),
      );
    }

    // Index app users by normalized phone, so we can mark contacts that
    // are already using Mango Chats.
    final Map<String, Map<String, dynamic>> appUsersByPhone = {};
    for (final u in _appUsers) {
      final phone = (u['phone'] as String?)?.replaceAll(RegExp(r'\D'), '');
      if (phone != null && phone.isNotEmpty) {
        appUsersByPhone[phone] = u;
      }
    }

    final contactsList = ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: _contacts.length,
      itemBuilder: (context, index) {
        final contact = _contacts[index];
        final displayName = (contact.displayName.isNotEmpty
            ? contact.displayName
            : 'Unnamed');

        String? primaryPhone;
        Map<String, dynamic>? appUser;
        for (final p in contact.phones) {
          final normalized = p.number.replaceAll(RegExp(r'\D'), '');
          if (normalized.isNotEmpty) {
            primaryPhone ??= p.number;
            appUser ??= appUsersByPhone[normalized];
          }
        }

        final bool isOnMango = appUser != null;
        final String subtitleText;
        if (primaryPhone != null && isOnMango) {
          subtitleText = '$primaryPhone • On Mango Chats';
        } else if (primaryPhone != null) {
          subtitleText = primaryPhone;
        } else if (isOnMango) {
          subtitleText = 'On Mango Chats';
        } else {
          subtitleText = 'No phone number';
        }

        final photo = appUser?['photoURL'] as String?;
        return ListTile(
          leading: AvatarWidget(avatar: photo ?? '👤', radius: 24),
          title: Text(
            displayName,
            style: const TextStyle(color: Color(0xFFFFFFFF)),
          ),
          subtitle: Text(
            subtitleText,
            style: TextStyle(color: Color(0xFFFFFFFF).withValues(alpha: 0.6)),
          ),
          trailing: isOnMango
              ? const Icon(
                  Icons.chat_bubble_outline,
                  color: Color(0xFF38BDF8),
                  size: 20,
                )
              : const Icon(
                  Icons.person_outline,
                  color: Colors.white54,
                  size: 20,
                ),
          onTap: () {
            if (!isOnMango) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Invite $displayName to Mango Chats')),
              );
              return;
            }
            // TODO: Open chat with this user (requires DM chat support)
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Chat with $displayName coming soon'),
                backgroundColor: const Color(0xFF2563EB),
              ),
            );
          },
        );
      },
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_isSearching)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          ),
        if (!_isSearching &&
            _searchController.text.isNotEmpty &&
            _searchedUser != null) ...[
          const Padding(
            padding: EdgeInsets.only(bottom: 8.0),
            child: Text(
              'Search Result',
              style: TextStyle(
                color: Color(0xFF38BDF8),
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
          ListTile(
            leading: AvatarWidget(
              avatar: _searchedUser!['photoURL'] ?? '👤',
              radius: 24,
            ),
            title: Text(
              _searchedUser!['displayName'] ?? 'Unknown User',
              style: const TextStyle(color: Color(0xFFFFFFFF)),
            ),
            subtitle: Text(
              'Mango ID: ${_searchedUser!['userCode'] ?? 'None'}',
              style: TextStyle(color: Color(0xFFFFFFFF).withValues(alpha: 0.6)),
            ),
            trailing: const Icon(
              Icons.chat_bubble_outline,
              color: Color(0xFF38BDF8),
              size: 20,
            ),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Chat with ${_searchedUser!['displayName']} coming soon',
                  ),
                  backgroundColor: const Color(0xFF2563EB),
                ),
              );
            },
          ),
          const Divider(color: Color(0xFF1E293B), height: 32),
        ],
        if (!_isSearching &&
            _searchController.text.isNotEmpty &&
            _searchedUser == null) ...[
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(
              child: Text(
                'No user found with this ID',
                style: TextStyle(color: Colors.white54),
              ),
            ),
          ),
          const Divider(color: Color(0xFF1E293B), height: 32),
        ],
        const Padding(
          padding: EdgeInsets.only(bottom: 8.0),
          child: Text(
            'My Contacts',
            style: TextStyle(
              color: Color(0xFF38BDF8),
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ),
        contactsList,
      ],
    );
  }
}
