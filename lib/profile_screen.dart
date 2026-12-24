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

  static const Color kBgDark = Color(0xFF0A0E1A);
  static const Color kCardDark = Color(0xFF131A2B);
  static const Color kAccentGold = Color(0xFFFFD700);
  static const Color kAccentCyan = Color(0xFF00E5FF);

  Future<String?> _pickSafeImage(BuildContext context) async {
    final banTs = userData['photoBanUntil'] as Timestamp?;
    if (banTs != null && banTs.toDate().isAfter(DateTime.now())) {
      final mins = banTs.toDate().difference(DateTime.now()).inMinutes + 1;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(backgroundColor: Colors.red, content: Text('أنت محظور من رفع الصور لمدة $mins دقيقة لمخالفة السياسة.')));
      return null;
    }
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 400, imageQuality: 70);
    if (picked == null) return null;
    final file = File(picked.path);
    final name = file.path.toLowerCase();
    final vip = (userData['vip'] ?? 0) as int;
    if (name.endsWith('.gif') && vip < 10) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(backgroundColor: Colors.orange, content: Text('الصور المتحركة (GIF) متاحة فقط عند الوصول إلى VIP 10!')));
      }
      return null;
    }
    if (['nsfw', 'nude', 'porn', 'xxx', 'sex'].any((w) => name.contains(w))) {
      await FirebaseFirestore.instance.collection('users').doc(userData['uid']).update({
        'photoBanUntil': Timestamp.fromDate(DateTime.now().add(const Duration(minutes: 30))),
      });
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(backgroundColor: Colors.red, content: Text('⚠️ تم اكتشاف صورة مخالفة وحظرك من الصور لمدة 30 دقيقة!')));
      }
      return null;
    }
    return base64Encode(await file.readAsBytes());
  }

  Widget _badge(String text, Color bg, Color fg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
        child: Text(text, style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.bold)),
      );

  Widget _quickIcon(IconData icon, String label, Color color) => Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(14)),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.white70)),
        ],
      );

  Widget _menuRow(String title, IconData icon, VoidCallback onTap, {Color color = Colors.white}) => ListTile(
        onTap: onTap,
        leading: const Icon(Icons.arrow_back_ios_new, size: 14, color: Colors.white38),
        trailing: Icon(icon, color: color == Colors.white ? kAccentCyan : color),
        title: Text(title, textAlign: TextAlign.right, style: TextStyle(color: color, fontSize: 14)),
      );

  Widget _menuGroup(List<Map<String, dynamic>> items) => Container(
        decoration: BoxDecoration(color: kCardDark, borderRadius: BorderRadius.circular(16)),
        child: Column(
          children: [
            for (int i = 0; i < items.length; i++) ...[
              _menuRow(items[i]['title'], items[i]['icon'], () {}),
              if (i < items.length - 1) const Divider(height: 1, color: Colors.white10),
            ],
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final b64 = (userData['photoB64'] ?? '') as String;
    final shortId = '${userData['shortId'] ?? '3824366'}';
    final coins = userData['coins'] ?? 1000;
    final vip = userData['vip'] ?? 0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          GestureDetector(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => FullUserProfilePage(userData: userData, onPickImage: () => _pickSafeImage(context)))),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF16213E), Color(0xFF0F172A)]),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.arrow_back_ios_new, color: Colors.white60, size: 18),
                  const Spacer(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(userData['name'] ?? 'مستخدم gogo', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: Colors.white)),
                      const SizedBox(height: 4),
                      GestureDetector(
                        onTap: () {
                          Clipboard.setData(ClipboardData(text: shortId));
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم نسخ الـ ID')));
                        },
                        child: Row(children: [
                          const Icon(Icons.copy, size: 13, color: Colors.white54),
                          Text(' ID:$shortId', style: const TextStyle(fontSize: 12, color: Colors.white70)),
                        ]),
                      ),
                      const SizedBox(height: 6),
                      Row(children: [
                        _badge('VIP $vip', kAccentGold, Colors.black),
                        const SizedBox(width: 6),
                        _badge('LV 25', const Color(0xFF00B8A9), Colors.white),
                      ]),
                    ],
                  ),
                  const SizedBox(width: 12),
                  CircleAvatar(
                    radius: 34,
                    backgroundColor: const Color(0xFF1E293B),
                    backgroundImage: b64.isNotEmpty ? MemoryImage(base64Decode(b64)) : null,
                    child: b64.isEmpty ? const Icon(Icons.person, size: 36, color: kAccentGold) : null,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 82,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF065F46), Color(0xFF10B981)]), borderRadius: BorderRadius.circular(16)),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Icon(Icons.shopping_cart_rounded, color: Colors.white, size: 32),
                      Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                        Text('متجر', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        Text('جديد', style: TextStyle(fontSize: 11, color: Colors.white70)),
                      ]),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: Container(
                  height: 82,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF1E3A8A), Color(0xFF1E293B)]),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: kAccentGold.withValues(alpha: 0.4)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('المحفظة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: kAccentGold)),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          const Text('💎 0', style: TextStyle(fontSize: 12, color: Colors.cyanAccent)),
                          Text('🪙 $coins', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.amber)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(color: kCardDark, borderRadius: BorderRadius.circular(16)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _quickIcon(Icons.shield_moon_rounded, 'SVIP', Colors.purpleAccent),
                _quickIcon(Icons.workspace_premium_rounded, 'VIP', kAccentGold),
                _quickIcon(Icons.diamond_rounded, 'بريميوم', kAccentCyan),
                _quickIcon(Icons.home_rounded, 'غرفتي', Colors.orangeAccent),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _menuGroup([
            {'title': 'عائلتي', 'icon': Icons.shield_outlined},
