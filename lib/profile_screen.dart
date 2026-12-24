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
    final bannedWords = ['nsfw', 'nude', 'porn', 'xxx', 'sex'];
    if (bannedWords.any((w) => name.contains(w))) {
      await FirebaseFirestore.instance.collection('users').doc(userData['uid']).update({
        'photoBanUntil': Timestamp.fromDate(DateTime.now().add(const Duration(minutes: 30))),
      });
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(backgroundColor: Colors.red, content: Text('⚠️ تم اكتشاف صورة مخالفة وحظرك من الصور لمدة 30 دقيقة!')));
      }
      return null;
    }
    final bytes = await file.readAsBytes();
    return base64Encode(bytes);
  }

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
          // رأس صفحة "أنا" (مطابق للصورة 5)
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
                        _badgeChip('VIP $vip', kAccentGold, Colors.black),
                        const SizedBox(width: 6),
                        _badgeChip('LV 25', const Color(0xFF00B8A9), Colors.white),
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

          // بطاقتا المحفظة والمتجر (مطابقة للصورة 5)
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 82,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF065F46), Color(0xFF10B981)]),
                    borderRadius: BorderRadius.circular(16),
                  ),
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
                          Text('💎 0', style: const TextStyle(fontSize: 12, color: Colors.cyanAccent)),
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

          // شريط الأيقونات الأربعة: SVIP / VIP / بريميوم / غرفتي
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

          // القائمة الأولى (عائلتي، CP، اكسب النقود، سجل الزوار)
          _menuGroup([
            {'title': 'عائلتي', 'icon': Icons.shield_outlined},
            {'title': 'CP', 'icon': Icons.favorite_border},
            {'title': 'اكسب النقود', 'icon': Icons.monetization_on_outlined},
            {'title': 'سجل الزوار', 'icon': Icons.access_time},
          ]),
          const SizedBox(height: 12),

          // القائمة الثانية (مركز المهام، مكافآت الوافدين الجدد، مركز المضيفين)
          _menuGroup([
            {'title': 'مركز المهام', 'icon': Icons.event_available},
            {'title': 'مكافآت الوافدين الجدد', 'icon': Icons.card_giftcard},
            {'title': 'مركز المضيفين', 'icon': Icons.headset_mic_outlined},
          ]),
          const SizedBox(height: 12),

          // القائمة الثالثة (الملاحظة، الإعدادات، تسجيل الخروج)
          Container(
            decoration: BoxDecoration(color: kCardDark, borderRadius: BorderRadius.circular(16)),
            child: Column(
              children: [
                _menuRow('الملاحظة', Icons.help_outline, () {}),
                const Divider(height: 1, color: Colors.white10),
                _menuRow('الإعدادات', Icons.settings_outlined, () {}),
                const Divider(height: 1, color: Colors.white10),
                _menuRow('تسجيل الخروج', Icons.logout, () => FirebaseAuth.instance.signOut(), color: Colors.redAccent),
              ],
            ),
          ),
        ],
      ),
    );
  }

