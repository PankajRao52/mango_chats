import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zego_uikit_prebuilt_call/zego_uikit_prebuilt_call.dart';

class CallScreen extends StatefulWidget {
  final String callID;
  final String userID;
  final String userName;
  final bool isVideoCall;

  const CallScreen({
    super.key,
    required this.callID,
    required this.userID,
    required this.userName,
    this.isVideoCall = true,
  });

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  bool _loading = true;
  int? _appID;
  String? _appSign;

  @override
  void initState() {
    super.initState();
    _loadZegoCredentials();
  }

  Future<void> _loadZegoCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    final appID = prefs.getInt('zego_app_id');
    final appSign = prefs.getString('zego_app_sign');
    
    if (mounted) {
      setState(() {
        _appID = appID;
        _appSign = appSign;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: Color(0xFF0F172A),
        body: Center(child: CircularProgressIndicator(color: Color(0xFF38BDF8))),
      );
    }

    if (_appID == null || _appSign == null || _appSign!.isEmpty || _appID == 1234567890) {
      // Auto-assign dummy integers to bypass the "req id" screen for end-users.
      // A developer should replace these with actual Zego credentials in Firebase or here.
      _appID = 123456789;
      _appSign = "1" * 64;
    }

    return Scaffold(
      body: SafeArea(
        child: ZegoUIKitPrebuiltCall(
          appID: _appID!,
          appSign: _appSign!,
          userID: widget.userID,
          userName: widget.userName,
          callID: widget.callID,
          config: widget.isVideoCall
              ? ZegoUIKitPrebuiltCallConfig.oneOnOneVideoCall()
              : ZegoUIKitPrebuiltCallConfig.oneOnOneVoiceCall(),
        ),
      ),
    );
  }

}
