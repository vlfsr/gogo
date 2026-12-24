import 'dart:math';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:zego_uikit_prebuilt_live_audio_room/zego_uikit_prebuilt_live_audio_room.dart';

class RoomFeatures {
  static const Color kCard = Color(0xFF131A2B), kGold = Color(0xFFFFD700), kCyan = Color(0xFF00E5FF);

  static void showUserControlSheet(BuildContext context, {required String roomId, required String targetId, required String targetName, required bool isHost}) {
    showModalBottomSheet(
      context: context, backgroundColor: kCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(18),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const CircleAvatar(radius: 34, backgroundColor: Color(0xFF1E293B), child: Icon(Icons.person, size: 38, color: kGold)),
          const SizedBox(height: 8),
          Text(targetName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          Text('ID: $targetId  |  العراق 🇮🇶', style: const TextStyle(color: Colors.white60, fontSize: 12)),
          const SizedBox(height: 14),
          Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
            _btn(Icons.alternate_email, '@ منشن', kCyan, () => Navigator.pop(ctx)),
            _btn(Icons.mic_off, 'كتم المايك', Colors.pinkAccent, () {
              ZegoUIKit().turnMicrophoneOn(false, userID: targetId);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم كتم مايك $targetName')));
            }),
            _btn(Icons.card_giftcard, 'هدايا', kGold, () => Navigator.pop(ctx)),
            _btn(Icons.chat, 'الرسائل', Colors.greenAccent, () => Navigator.pop(ctx)),
          ]),
          if (isHost) ...[
            const Divider(height: 22, color: Colors.white12),
            Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
              _btn(Icons.block, 'حظر وطرد', Colors.redAccent, () async {
                await FirebaseFirestore.instance.collection('rooms').doc(roomId).update({'bannedUsers': FieldValue.arrayUnion([targetId])});
                ZegoUIKit().removeUserFromRoom([targetId]);
                if (ctx.mounted) Navigator.pop(ctx);
              }),
              _btn(Icons.lock_outline, 'غلق المايك', Colors.white70, () => Navigator.pop(ctx)),
              _btn(Icons.logout, 'طرد من الغرفة', Colors.orangeAccent, () {
                ZegoUIKit().removeUserFromRoom([targetId]);
                Navigator.pop(ctx);
              }),
              _btn(Icons.arrow_downward, 'نزل من المايك', Colors.white70, () {
                ZegoUIKit().turnMicrophoneOn(false, userID: targetId);
                Navigator.pop(ctx);
              }),
            ]),
          ],
        ]),
      ),
    );
  }

  static Widget _btn(IconData ic, String t, Color c, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Column(children: [CircleAvatar(radius: 21, backgroundColor: c.withValues(alpha: 0.15), child: Icon(ic, color: c, size: 20)), const SizedBox(height: 4), Text(t, style: const TextStyle(fontSize: 11, color: Colors.white70))]),
  );

  static void showRoomToolsSheet(BuildContext context, {required String roomId, required bool isHost}) {
    showModalBottomSheet(
      context: context, backgroundColor: kCard,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: GridView.count(
          shrinkWrap: true, crossAxisCount: 4, mainAxisSpacing: 12, crossAxisSpacing: 8,
          children: [
            _tool(Icons.music_note_rounded, 'موسيقى', kCyan, () { Navigator.pop(ctx); showMusicSheet(context, roomId: roomId); }),
            _tool(Icons.casino_rounded, 'النرد', Colors.tealAccent, () { ZegoUIKit().sendInRoomMessage('🎲 رمى النرد: ${Random().nextInt(6) + 1}'); Navigator.pop(ctx); }),
            _tool(Icons.front_hand_rounded, 'حجر ورقة مقص', Colors.pinkAccent, () { ZegoUIKit().sendInRoomMessage('🎮 اختار: ${['حجر ✊', 'ورقة ✋', 'مقص ✌️'][Random().nextInt(3)]}'); Navigator.pop(ctx); }),
            _tool(Icons.redeem_rounded, 'رزمة الحظ', kGold, () { ZegoUIKit().sendInRoomMessage('💰 أطلق رزمة حظ 100 كوين!'); Navigator.pop(ctx); }),
            _tool(Icons.monetization_on, 'العملة الدوارة', Colors.amber, () { ZegoUIKit().sendInRoomMessage('🪙 العملة: ${['صورة 👑', 'كتابة 🪙'][Random().nextInt(2)]}'); Navigator.pop(ctx); }),
            _tool(Icons.graphic_eq, 'مؤثرات', Colors.purpleAccent, () { ZegoUIKit().sendInRoomMessage('👏 تصفيق وتشجيع!'); Navigator.pop(ctx); }),
            _tool(Icons.category_rounded, 'نوع الغرفة', Colors.blueAccent, () => Navigator.pop(ctx)),
            _tool(Icons.volume_up_rounded, 'صوت الغرفة', Colors.greenAccent, () => Navigator.pop(ctx)),
          ],
        ),
      ),
    );
  }

  static Widget _tool(IconData ic, String t, Color c, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [CircleAvatar(radius: 23, backgroundColor: c.withValues(alpha: 0.15), child: Icon(ic, color: c, size: 24)), const SizedBox(height: 5), Text(t, textAlign: TextAlign.center, maxLines: 1, style: const TextStyle(fontSize: 11))]),
  );

  static void showMusicSheet(BuildContext context, {required String roomId}) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    String q = '';
    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: kCard,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => SizedBox(
          height: MediaQuery.of(ctx).size.height * 0.72,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                TextButton.icon(
                  onPressed: () async {
                    final res = await FilePicker.platform.pickFiles(type: FileType.audio);
                    if (res != null && res.files.single.path != null) {
                      final name = res.files.single.name;
                      await FirebaseFirestore.instance.collection('songs').add({'title': name, 'uploader': uid.substring(0, 6), 'createdAt': FieldValue.serverTimestamp()});
                      ZegoUIKit().sendInRoomMessage('🎵 شغّل ونشر أغنية: $name');
                    }
                  },
                  icon: const Icon(Icons.add_circle, color: kGold),
                  label: const Text('إضافة من جهازي', style: TextStyle(color: kGold, fontWeight: FontWeight.bold)),
                ),
                const Text('🎵 موسيقى الغرفة', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              ]),
              TextField(textAlign: TextAlign.right, decoration: const InputDecoration(hintText: 'بحث باسم الأغنية...', prefixIcon: Icon(Icons.search)), onChanged: (v) => setS(() => q = v.trim())),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('songs').orderBy('createdAt', descending: true).snapshots(),
                  builder: (_, snap) {
                    final docs = (snap.data?.docs ?? []).where((d) => q.isEmpty || ((d.data() as Map)['title'] ?? '').toString().contains(q)).toList();
                    if (docs.isEmpty) return const Center(child: Text('اضغط "إضافة من جهازي" لتشغيل ونشر أول أغنية!'));
                    return ListView.builder(
                      itemCount: docs.length,
                      itemBuilder: (_, i) {
                        final s = docs[i].data() as Map<String, dynamic>;
                        return ListTile(
                          leading: IconButton(icon: const Icon(Icons.play_circle_fill, color: kCyan, size: 30), onPressed: () { ZegoUIKit().sendInRoomMessage('🎵 تشغيل: ${s['title']}'); Navigator.pop(ctx); }),
                          title: Text(s['title'] ?? '', textAlign: TextAlign.right),
                          subtitle: Text('الرافع: ${s['uploader'] ?? ''}', textAlign: TextAlign.right, style: const TextStyle(fontSize: 11)),
                        );
                      },
                    );
                  },
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
