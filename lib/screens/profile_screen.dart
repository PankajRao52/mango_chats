import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/app_backend.dart';
import '../widgets/avatar_widget.dart';

class ProfileScreen extends StatefulWidget {
  final AppBackend backend;

  const ProfileScreen({super.key, required this.backend});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // Confirmed URL from Firebase Storage (shown when no local file)
  String? _photoURL;
  // Local file shown instantly as optimistic preview during upload
  File? _localPreview;
  // Cache-bust key: updated to timestamp after each successful upload
  String? _cacheKey;

  String? _userCode;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadProfileData();
  }

  /// Loads the confirmed photo URL and user code from Firebase.
  Future<void> _loadProfileData() async {
    final uid = widget.backend.currentUser()?.uid;
    if (uid == null) return;

    final url = await widget.backend.getProfilePhotoUrl(uid);
    final code = await widget.backend.getCurrentUserCode();

    if (mounted) {
      setState(() {
        _photoURL = url;
        _userCode = code;
        // Clear local preview once we have the confirmed URL
        if (url != null) _localPreview = null;
      });
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final xfile = await picker.pickImage(
      source: source,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 85,
    );
    if (xfile == null || !mounted) return;

    final file = File(xfile.path);

    // ── Optimistic UI: show the local file immediately ──
    setState(() {
      _localPreview = file;
      _loading = true;
      _error = null;
    });

    try {
      // Upload to Firebase Storage and update Firestore
      await widget.backend.updateProfilePhoto(file);

      // Fetch the confirmed URL from Firestore
      final uid = widget.backend.currentUser()?.uid;
      final url = uid != null
          ? await widget.backend.getProfilePhotoUrl(uid)
          : null;

      if (mounted) {
        setState(() {
          _photoURL = url;
          // Use a timestamp as cache-bust key so NetworkImage doesn't
          // serve the stale cached version
          _cacheKey = DateTime.now().millisecondsSinceEpoch.toString();
          // Clear the local preview now that we have the real URL
          _localPreview = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          // Revert optimistic preview on failure
          _localPreview = null;
          _error = 'Failed to update photo. Please try again.\n${e.toString()}';
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showImageSourcePicker() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle bar
            Container(
              margin: const EdgeInsets.only(top: 10, bottom: 8),
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: Colors.white70),
              title: const Text(
                'Choose from Gallery',
                style: TextStyle(color: Color(0xFFFFFFFF)),
              ),
              onTap: () {
                Navigator.pop(ctx);
                _pickImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt, color: Colors.white70),
              title: const Text(
                'Take a Photo',
                style: TextStyle(color: Color(0xFFFFFFFF)),
              ),
              onTap: () {
                Navigator.pop(ctx);
                _pickImage(ImageSource.camera);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.backend.currentUser();
    final name = user?.displayName ?? user?.email?.split('@').first ?? 'You';

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Profile'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const SizedBox(height: 8),
            // ── Avatar with tap-to-change ──
            GestureDetector(
              onTap: _loading ? null : _showImageSourcePicker,
              child: Stack(
                children: [
                  AvatarWidget(
                    // Show local file during upload (optimistic), otherwise URL
                    avatar: _localPreview != null
                        ? '' // ignored when localFile is set
                        : (_photoURL ?? '👤'),
                    localFile: _localPreview,
                    cacheKey: _cacheKey,
                    radius: 56,
                  ),
                  if (_loading)
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white24),
                        ),
                        child: const Center(
                          child: CircularProgressIndicator(
                            color: Color(0xFFFFFFFF),
                            strokeWidth: 2.5,
                          ),
                        ),
                      ),
                    )
                  else
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: const BoxDecoration(
                          color: Color(0xFF2563EB),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.camera_alt,
                          size: 20,
                          color: Color(0xFFFFFFFF),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // ── Name ──
            Text(
              name,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Color(0xFFFFFFFF),
              ),
            ),
            if (user?.email != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  user!.email!,
                  style: TextStyle(
                    fontSize: 14,
                    color: Color(0xFFFFFFFF).withValues(alpha: 0.7),
                  ),
                ),
              ),
            // ── Mango ID ──
            if (_userCode != null && _userCode!.isNotEmpty) ...[
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF2563EB),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Color(0xFFFFFFFF).withValues(alpha: 0.08),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.tag, size: 18, color: Color(0xFF38BDF8)),
                    const SizedBox(width: 8),
                    const Text(
                      'Your Mango ID:',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                    const SizedBox(width: 8),
                    SelectableText(
                      _userCode!,
                      style: const TextStyle(
                        color: Color(0xFFFFFFFF),
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            // ── Upload success hint ──
            if (!_loading && _error == null && _photoURL != null) ...[
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.check_circle, size: 14, color: Colors.green),
                  const SizedBox(width: 6),
                  Text(
                    'Tap the photo to change it',
                    style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFFFFFFFF).withValues(alpha: 0.5),
                    ),
                  ),
                ],
              ),
            ],
            // ── Error ──
            if (_error != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: Colors.redAccent.withValues(alpha: 0.4),
                  ),
                ),
                child: Text(
                  _error!,
                  style: const TextStyle(color: Colors.redAccent, fontSize: 12),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
