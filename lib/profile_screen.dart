import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';

class ProfileScreen extends StatelessWidget {
  final Map<String, dynamic> userData;
  const ProfileScreen({super.key, required this.userData});

  static const Color kBg = Color(0xFF0A0E1A), kCard = Color(0xFF131A2B), kGold = Color(0xFFFFD700), kCyan = Color(0xFF00E5FF);

  Future<String?> _pickImg(BuildContext context) async {
    final ban = userData['photoBanUntil'] as Timestamp?;
    if (ban != null && ban.toDate().isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(backgroundColor: Colors.red, content: Text('أنت محظور من رفع الصور لمدة 30 دقيقة لمخالفة السياسة.')));
      return null;
    }
    final p = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 400, imageQuality: 70);
    if (p == null) return null;
    final f = File(p.path);
    final name = f.path.toLowerCase();
    if (name.endsWith('.gif') && ((userData['vip'] ?? 0) as int) < 10) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(backgroundColor: Colors.orange, content: Text('الصور المتحركة (GIF) متاحة فقط لـ VIP 10!')));
      return null;
    }
    if (['nsfw', 'nude', 'porn', 'xxx', 'sex'].any((w) => name.contains(w))) {
      await FirebaseFirestore.instance.collection('users').doc(userData['uid']).update({'photoBanUntil': Timestamp.fromDate(DateTime.now().add(const Duration(minutes: 30)))});
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(backgroundColor: Colors.red, content: Text('⚠️ تم اكتشاف صورة مخالفة وحظرك 30 دقيقة!')));
      return null;
    }
    return base64Encode(await f.readAsBytes());
  }

  Widget _row(String t, IconData ic, VoidCallback onTap, {Color c = Colors.white}) => ListTile(
    onTap: onTap, leading: const Icon(Icons.arrow_back_ios_new, size: 14, color: Colors.white38),
    trailing: Icon(ic, color: c == Colors.white ? kCyan : c), title: Text(t, textAlign: TextAlign.right, style: TextStyle(color: c, fontSize: 14)),
  );

  @override
  Widget build(BuildContext context) {
    final b64 = (userData['photoB64'] ?? '') as String;
    final shortId = '${userData['shortId'] ?? '3824366'}';
    final coins = userData['coins'] ?? 1000;
    final vip = userData['vip'] ?? 0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: Column(children: [
        GestureDetector(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => FullUserProfilePage(userData: userData, onPickImage: () => _pickImg(context)))),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF16213E), Color(0xFF0F172A)]), borderRadius: BorderRadius.circular(20)),
            child: Row(children: [
              const Icon(Icons.arrow_back_ios_new, color: Colors.white60, size: 18),
              const Spacer(),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(userData['name'] ?? 'مستخدم gogo', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
                GestureDetector(onTap: () => Clipboard.setData(ClipboardData(text: shortId)), child: Text('ID:$shortId 📋', style: const TextStyle(fontSize: 12, color: Colors.white70))),
                const SizedBox(height: 6),
                Row(children: [
                  Chip(backgroundColor: kGold, label: Text('VIP $vip', style: const TextStyle(color: Colors.black, fontSize: 11, fontWeight: FontWeight.bold))),
                  const SizedBox(width: 6),
                  const Chip(backgroundColor: Color(0xFF00B8A9), label: Text('LV 25', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold))),
                ]),
              ]),
              const SizedBox(width: 12),
              CircleAvatar(radius: 34, backgroundColor: const Color(0xFF1E293B), backgroundImage: b64.isNotEmpty ? MemoryImage(base64Decode(b64)) : null, child: b64.isEmpty ? const Icon(Icons.person, size: 36, color: kGold) : null),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: Container(height: 76, padding: const EdgeInsets.all(12), decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF065F46), Color(0xFF10B981)]), borderRadius: BorderRadius.circular(16)), child: const Center(child: Text('🛒 متجر', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16))))),
          const SizedBox(width: 10),
          Expanded(flex: 2, child: Container(height: 76, padding: const EdgeInsets.all(12), decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF1E3A8A), Color(0xFF1E293B)]), borderRadius: BorderRadius.circular(16)), child: Column(crossAxisAlignment: CrossAxisAlignment.end, mainAxisAlignment: MainAxisAlignment.center, children: [const Text('المحفظة', style: TextStyle(fontWeight: FontWeight.bold, color: kGold)), Text('🪙 $coins   |   💎 0', style: const TextStyle(fontWeight: FontWeight.bold))]))),
        ]),
        const SizedBox(height: 12),
        Container(decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(16)), child: Column(children: [
          _row('SVIP / VIP / بريميوم', Icons.workspace_premium, () {}),
          _row('عائلتي / CP', Icons.shield_outlined, () {}),
          _row('مركز المهام وسجل الزوار', Icons.event_available, () {}),
          _row('تسجيل الخروج', Icons.logout, () => FirebaseAuth.instance.signOut(), c: Colors.redAccent),
        ])),
      ]),
    );
  }
}

class FullUserProfilePage extends StatelessWidget {
  final Map<String, dynamic> userData;
  final Future<String?> Function() onPickImage;
  const FullUserProfilePage({super.key, required this.userData, required this.onPickImage});

  @override
  Widget build(BuildContext context) {
    final b64 = (userData['photoB64'] ?? '') as String;
    final gallery = List<String>.from(userData['gallery'] ?? []);
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E1A),
      appBar: AppBar(backgroundColor: const Color(0xFF131A2B), title: const Text('الملف الشخصي'), actions: [
        IconButton(icon: const Icon(Icons.edit), onPressed: () {
          final nCtrl = TextEditingController(text: userData['name']), bCtrl = TextEditingController(text: userData['bio'] ?? 'ترضيني ضحكتك لو كل الدنيا زعل ✨');
          showDialog(context: context, builder: (ctx) => AlertDialog(backgroundColor: const Color(0xFF131A2B), title: const Text('تعديل البروفايل'), content: Column(mainAxisSize: MainAxisSize.min, children: [TextField(controller: nCtrl), TextField(controller: bCtrl)]), actions: [ElevatedButton(onPressed: () async { await FirebaseFirestore.instance.collection('users').doc(userData['uid']).update({'name': nCtrl.text.trim(), 'bio': bCtrl.text.trim()}); if (ctx.mounted) Navigator.pop(ctx); }, child: const Text('حفظ'))]));
        }),
      ]),
      body: SingleChildScrollView(padding: const EdgeInsets.all(16), child: Column(children: [
        GestureDetector(onTap: () async { final img = await onPickImage(); if (img != null) await FirebaseFirestore.instance.collection('users').doc(userData['uid']).update({'photoB64': img}); }, child: CircleAvatar(radius: 44, backgroundImage: b64.isNotEmpty ? MemoryImage(base64Decode(b64)) : null, child: b64.isEmpty ? const Icon(Icons.camera_alt, size: 36) : null)),
        const SizedBox(height: 10),
        Text(userData['name'] ?? 'مستخدم gogo', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        Text(userData['bio'] ?? 'ترضيني ضحكتك لو كل الدنيا زعل ✨', style: const TextStyle(color: Colors.white70)),
        const SizedBox(height: 16),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          TextButton.icon(onPressed: () async { final img = await onPickImage(); if (img != null) await FirebaseFirestore.instance.collection('users').doc(userData['uid']).update({'gallery': FieldValue.arrayUnion([img])}); }, icon: const Icon(Icons.add_photo_alternate, color: Color(0xFFFFD700)), label: const Text('إضافة صورة', style: TextStyle(color: Color(0xFFFFD700)))),
          const Text('صور الخاص بي', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ]),
        GridView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), itemCount: gallery.isEmpty ? 3 : gallery.length, gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 8, mainAxisSpacing: 8), itemBuilder: (_, i) => gallery.isEmpty ? Container(decoration: BoxDecoration(color: const Color(0xFF131A2B), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.image, color: Colors.white24)) : ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.memory(base64Decode(gallery[i]), fit: BoxFit.cover))),
      ])),
    );
  }
}
