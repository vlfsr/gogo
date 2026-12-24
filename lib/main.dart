import 'dart:math';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:zego_uikit_prebuilt_live_audio_room/zego_uikit_prebuilt_live_audio_room.dart';
import 'home_screen.dart';
import 'audio_room_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  await ZegoUIKit().init(appID: zegoAppID, appSign: zegoAppSign);
  runApp(const GogoApp());
}

String makeSafeZegoId(String rawUid) {
  final clean = rawUid.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
  return clean.length > 20 ? clean.substring(0, 20) : (clean.isEmpty ? 'user12345' : clean);
}

class GogoApp extends StatelessWidget {
  const GogoApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'gogo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0F1021),
        primaryColor: const Color(0xFF7C4DFF),
      ),
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          if (snap.hasData && snap.data != null) {
            final u = snap.data!;
            ZegoUIKit().login(makeSafeZegoId(u.uid), u.displayName ?? 'مستخدم gogo');
            return const HomeScreen();
          }
          return const LoginScreen();
        },
      ),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _loading = false;

  Future<void> _initUser(User user) async {
    final ref = FirebaseFirestore.instance.collection('users').doc(user.uid);
    final id = 100000 + Random().nextInt(899999);
    final name = user.displayName ?? 'مستخدم gogo $id';
    if (!(await ref.get()).exists) {
      await ref.set({
        'uid': user.uid,
        'shortId': '$id',
        'name': name,
        'coins': 1000,
        'vip': 0,
        'country': 'العراق',
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    ZegoUIKit().login(makeSafeZegoId(user.uid), name);
  }

  Future<void> _googleLogin() async {
    setState(() => _loading = true);
    try {
      final res = await FirebaseAuth.instance.signInWithProvider(GoogleAuthProvider());
      if (res.user != null) await _initUser(res.user!);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _guestLogin() async {
    setState(() => _loading = true);
    try {
      final res = await FirebaseAuth.instance.signInAnonymously();
      if (res.user != null) await _initUser(res.user!);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _phoneDialog() {
    final phoneCtrl = TextEditingController(text: '+964');
    final codeCtrl = TextEditingController();
    String? verId;
    bool sent = false;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          backgroundColor: const Color(0xFF1A1B36),
          title: const Text('الدخول برقم الهاتف', textAlign: TextAlign.right),
          content: !sent
              ? TextField(controller: phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'الرقم مع رمز الدولة'))
              : TextField(controller: codeCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'رمز SMS')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            ElevatedButton(
              onPressed: () async {
                if (!sent) {
                  await FirebaseAuth.instance.verifyPhoneNumber(
                    phoneNumber: phoneCtrl.text.trim(),
                    verificationCompleted: (c) async {
                      final u = await FirebaseAuth.instance.signInWithCredential(c);
                      if (u.user != null) await _initUser(u.user!);
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    verificationFailed: (e) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${e.message}'))),
                    codeSent: (v, _) => setS(() { verId = v; sent = true; }),
                    codeAutoRetrievalTimeout: (_) {},
                  );
                } else if (verId != null) {
                  final c = PhoneAuthProvider.credential(verificationId: verId!, smsCode: codeCtrl.text.trim());
                  final u = await FirebaseAuth.instance.signInWithCredential(c);
                  if (u.user != null) await _initUser(u.user!);
                  if (ctx.mounted) Navigator.pop(ctx);
                }
              },
              child: Text(sent ? 'تأكيد' : 'إرسال'),
            ),
          ],
        ),
      ),
    );
  }

  void _soon(String p) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('زر $p جاهز؛ سنربط مفتاحه لاحقاً')));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF1A0B3B), Color(0xFF0F1021)], begin: Alignment.topCenter, end: Alignment.bottomCenter)),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const CircleAvatar(radius: 45, backgroundColor: Color(0xFF7C4DFF), child: Icon(Icons.mic_rounded, size: 50, color: Colors.white)),
                const SizedBox(height: 14),
                const Text('gogo', style: TextStyle(fontSize: 40, fontWeight: FontWeight.bold)),
                const Text('اسمع، اتكلم، تعرّف على أصدقاء جدد', style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 36),
                if (_loading) const CircularProgressIndicator() else ...[
                  _btn('الدخول عبر جوجل (Gmail)', Icons.g_mobiledata_rounded, Colors.white, Colors.black87, _googleLogin),
                  const SizedBox(height: 10),
                  _btn('الدخول برقم الهاتف (SMS)', Icons.phone_android_rounded, const Color(0xFF00C853), Colors.white, _phoneDialog),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(child: _btn('فيسبوك', Icons.facebook, const Color(0xFF1877F2), Colors.white, () => _soon('فيسبوك'))),
                    const SizedBox(width: 10),
                    Expanded(child: _btn('تيك توك', Icons.music_note_rounded, const Color(0xFF252525), Colors.white, () => _soon('تيك توك'))),
                  ]),
                  const SizedBox(height: 14),
                  TextButton.icon(onPressed: _guestLogin, icon: const Icon(Icons.flash_on, color: Colors.amber), label: const Text('دخول سريع كزائر (1000 كوين مجاناً)', style: TextStyle(color: Colors.amber))),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _btn(String label, IconData icon, Color bg, Color fg, VoidCallback onTap) {
    return SizedBox(width: double.infinity, height: 48, child: ElevatedButton.icon(style: ElevatedButton.styleFrom(backgroundColor: bg, foregroundColor: fg, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))), onPressed: onTap, icon: Icon(icon), label: Text(label, style: const TextStyle(fontWeight: FontWeight.bold))));
  }
}
