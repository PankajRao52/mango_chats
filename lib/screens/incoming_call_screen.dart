import 'package:flutter/material.dart';
import '../services/app_backend.dart';
import 'call_screen.dart';

class IncomingCallScreen extends StatelessWidget {
  final AppBackend backend;
  final String callId;
  final String callerName;
  final bool isVideoCall;

  const IncomingCallScreen({
    super.key,
    required this.backend,
    required this.callId,
    required this.callerName,
    required this.isVideoCall,
  });

  void _acceptCall(BuildContext context) async {
    await backend.answerCall(callId);
    if (!context.mounted) return;
    
    // Replace current screen with actual Zego/RTC CallScreen
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) {
          final user = backend.currentUser();
          return CallScreen(
            callID: callId, // Both users must join using the doc ID as the room ID
            userID: user?.uid ?? 'unknown',
            userName: user?.displayName ?? user?.email ?? 'User',
            isVideoCall: isVideoCall,
          );
        },
      ),
    );
  }

  void _declineCall(BuildContext context) async {
    await backend.endCall(callId);
    if (!context.mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Spacer(),
            CircleAvatar(
              radius: 60,
              backgroundColor: const Color(0xFF1E293B),
              child: Icon(
                isVideoCall ? Icons.videocam : Icons.person,
                size: 60,
                color: const Color(0xFF38BDF8),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              callerName,
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Incoming ${isVideoCall ? 'Video' : 'Voice'} Call...',
              style: const TextStyle(
                fontSize: 16,
                color: Colors.white54,
              ),
            ),
            const Spacer(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                // Decline Button
                GestureDetector(
                  onTap: () => _declineCall(context),
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: const BoxDecoration(
                      color: Colors.redAccent,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.call_end, color: Colors.white, size: 36),
                  ),
                ),
                // Accept Button
                GestureDetector(
                  onTap: () => _acceptCall(context),
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: const BoxDecoration(
                      color: Colors.green,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.call, color: Colors.white, size: 36),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 60),
          ],
        ),
      ),
    );
  }
}
