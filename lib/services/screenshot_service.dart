import 'package:flutter/material.dart';
import 'package:flutter_screenshot_detect/flutter_screenshot_detect.dart';

/// Handles screenshot detection and shows an alert to the user.
class ScreenshotService {
  final FlutterScreenshotDetect _detector = FlutterScreenshotDetect();
  final BuildContext? Function()? _getContext;
  bool _listening = false;

  ScreenshotService({BuildContext? Function()? getContext})
    : _getContext = getContext;

  void startListening() {
    if (_listening) return;
    _listening = true;
    _detector.startListening((_) => _onScreenshotDetected());
  }

  void stopListening() {
    if (!_listening) return;
    _listening = false;
    try {
      _detector.dispose();
    } catch (_) {}
  }

  void _onScreenshotDetected() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final context = _getContext?.call();
      if (context == null || !context.mounted) return;
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Screenshot Detected'),
          content: const Text(
            'A screenshot was taken. Please do not share private conversations outside this app.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    });
  }
}
