import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'audio_room_page.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;
  String _filter = 'الكل', _country = 'العراق';
  static const Color kBg = Color(0xFF0A0E1A), kCard = Color(0xFF131A2B), kGold = Color(0xFFFFD700), kCyan = Color(0xFF00E5FF);
  final _countries = [{'n': 'الكل', 'f': '🌍'}, {'n': 'العراق', 'f': '🇮🇶'}, {'n': 'سوريا', 'f': '🇸🇾'}, {'n': 'الأردن', 'f': '🇯🇴'}, {'n': 'السعودية', 'f': '🇸🇦'}, {'n': 'مصر', 'f': '🇪🇬'}];

  void _createRoom(Map<String, dynamic> u) {
    final ctrl = TextEditingController(text: 'الغرفة الرسمية ${u['name'] ?? ''}');
    String c = u['country'] ?? 'العراق', cat = 'دردشة';
    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: kCard,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setS) => Padding(
        padding: EdgeInsets.only(left: 16, right: 16, top: 16, bottom: MediaQuery.of(ctx).viewInsets.bottom + 16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('إنشاء غرفتي الصوتية', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: kGold)),
          const SizedBox(height: 10),
          TextField(controller: ctrl, textAlign: TextAlign.right, decoration: const InputDecoration(labelText: 'اسم الغرفة', border: OutlineInputBorder())),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: DropdownButtonFormField<String>(value: c, dropdownColor: kCard, items: _countries.where((e) => e['n'] != 'الكل').map((e) => DropdownMenuItem(value: e['n'], child: Text('${e['f']} ${e['n']}'))).toList(), onChanged: (v) => setS(() => c = v!))),
            const SizedBox(width: 8),
            Expanded(child: DropdownButtonFormField<String>(value: cat, dropdownColor: kCard, items: ['دردشة', 'بابجي', 'غناء', 'كرة القدم'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(), onChanged: (v) => setS(() => cat = v!))),
          ]),
          const SizedBox(height: 14),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: kGold, foregroundColor: Colors.black, minimumSize: const Size(double.infinity, 46)),
            onPressed: () async {
              final uid = FirebaseAuth.instance.currentUser!.uid;
              final rId = 'room_${uid.substring(0, 6)}_${DateTime.now().millisecondsSinceEpoch % 10000}';
              await FirebaseFirestore.instance.collection('rooms').doc(rId).set({'roomId': rId, 'hostId': uid, 'hostName': u['name'] ?? 'مضيف', 'title': ctrl.text.trim(), 'country': c, 'category': cat, 'photoB64': u['photoB64'] ?? '', 'isLive': true, 'popularity': 105});
              if (ctx.mounted) Navigator.pop(ctx);
              if (mounted) Navigator.push(context, MaterialPageRoute(builder: (_) => AudioRoomPage(roomId: rId, hostId: uid, isHost: true, userName: u['name'] ?? 'مضيف')));
            },
            child: const Text('بدء البث المباشر الآن', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ]),
      )),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('users').doc(uid).snapshots(),
      builder: (context, snap) {
        final u = (snap.data?.data() as Map<String, dynamic>?) ?? {'uid': uid, 'name': 'مستخدم gogo', 'coins': 1000, 'vip': 0, 'shortId': '3824366'};
        return Scaffold(
          backgroundColor: kBg,
          body: SafeArea(child: [_roomTab(u), _discoverTab(), _momentsTab(u), _msgTab(), ProfileScreen(userData: u)][_tab]),
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: _tab, onTap: (i) => setState(() => _tab = i), type: BottomNavigationBarType.fixed,
            backgroundColor: const Color(0xFF0E1424), selectedItemColor: kGold, unselectedItemColor: Colors.white54,
            items: const [
              BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'الغرفة'),
              BottomNavigationBarItem(icon: Icon(Icons.explore_rounded), label: 'اكتشف'),
              BottomNavigationBarItem(icon: Icon(Icons.favorite_rounded), label: 'مشاعر'),
              BottomNavigationBarItem(icon: Icon(Icons.chat_bubble_rounded), label: 'الرسائل'),
              BottomNavigationBarItem(icon: Icon(Icons.person_rounded), label: 'أنا'),
            ],
          ),
        );
      },
    );
  }

  Widget _roomTab(Map<String, dynamic> u) => SingleChildScrollView(
    child: Column(children: [
      Container(
        decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF16213E), kBg], begin: Alignment.topCenter, end: Alignment.bottomCenter)),
        padding: const EdgeInsets.all(12),
        child: Column(children: [
          Row(children: [
            IconButton(icon: const Icon(Icons.search, color: Colors.white), onPressed: () {}),
            IconButton(icon: const Icon(Icons.add_home_work_outlined, color: kGold), onPressed: () => _createRoom(u)),
            const Spacer(),
            for (final t in ['متعلق', 'الشائع', 'الكل']) GestureDetector(onTap: () => setState(() => _filter = t), child: Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: Text(t, style: TextStyle(fontSize: _filter == t ? 19 : 14, fontWeight: FontWeight.bold, color: _filter == t ? kGold : Colors.white70)))),
          ]),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(width: 58, padding: const EdgeInsets.symmetric(vertical: 8), decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(14)), child: Column(children: [const Text('الترتيب', style: TextStyle(fontSize: 10, color: kGold, fontWeight: FontWeight.bold)), for (int i = 0; i < 3; i++) Padding(padding: const EdgeInsets.only(top: 6), child: CircleAvatar(radius: 15, backgroundColor: i == 0 ? kGold : Colors.blueGrey, child: const Icon(Icons.person, size: 16)))])),
            const SizedBox(width: 8),
            Expanded(child: GestureDetector(onTap: () => _createRoom(u), child: Container(height: 140, padding: const EdgeInsets.all(14), decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF1E3A8A), Color(0xFF0F172A)]), borderRadius: BorderRadius.circular(16), border: Border.all(color: kGold.withValues(alpha: 0.4))), child: const Column(crossAxisAlignment: CrossAxisAlignment.end, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('👑 حفلة ملوك gogo الليلية', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: kGold)), Text('انضم الآن لأقوى الغرف الصوتية والمسابقات', style: TextStyle(fontSize: 11, color: Colors.white70)), Chip(backgroundColor: kGold, label: Text('ادخل غرفة الحفلة 🎉', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 11)))])))),
          ]),
        ]),
      ),
      SizedBox(height: 38, child: ListView.builder(scrollDirection: Axis.horizontal, reverse: true, itemCount: _countries.length, itemBuilder: (_, i) {
        final c = _countries[i]; final sel = _country == c['n'];
        return GestureDetector(onTap: () => setState(() => _country = c['n']!), child: Container(margin: const EdgeInsets.symmetric(horizontal: 4), padding: const EdgeInsets.symmetric(horizontal: 12), decoration: BoxDecoration(color: sel ? kCard : const Color(0xFF111827), borderRadius: BorderRadius.circular(18), border: Border.all(color: sel ? kCyan : Colors.white12)), child: Center(child: Text('${c['n']} ${c['f']}', style: TextStyle(color: sel ? kCyan : Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)))));
      })),
      StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('rooms').where('isLive', isEqualTo: true).snapshots(),
        builder: (context, snap) {
          if (!snap.hasData) return const Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator(color: kGold));
          final rooms = snap.data!.docs.where((d) => _country == 'الكل' || (d.data() as Map)['country'] == _country).toList();
          if (rooms.isEmpty) return Padding(padding: const EdgeInsets.all(24), child: ElevatedButton.icon(style: ElevatedButton.styleFrom(backgroundColor: kGold, foregroundColor: Colors.black), onPressed: () => _createRoom(u), icon: const Icon(Icons.mic), label: const Text('افتح غرفتك الآن!')));
          return ListView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), padding: const EdgeInsets.all(12), itemCount: rooms.length, itemBuilder: (_, i) {
            final r = rooms[i].data() as Map<String, dynamic>; final b64 = (r['photoB64'] ?? '') as String;
            return GestureDetector(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AudioRoomPage(roomId: r['roomId'], hostId: r['hostId'] ?? '', isHost: r['hostId'] == u['uid'], userName: u['name'] ?? 'زائر'))),
              child: Container(margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white10)), child: Row(children: [
                const Icon(Icons.local_fire_department, color: Colors.pinkAccent),
                const SizedBox(width: 8),
                                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [Text(r['title'] ?? 'غرفة', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)), const SizedBox(height: 4), Text('${r['country']} | ${r['category']} | 📶 ${r['popularity'] ?? 105}', style: const TextStyle(fontSize: 12, color: Colors.white60))])),
                const SizedBox(width: 10),
                Container(width: 68, height: 68, decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), color: const Color(0xFF1E293B), image: b64.isNotEmpty ? DecorationImage(image: MemoryImage(base64Decode(b64)), fit: BoxFit.cover) : null), child: b64.isEmpty ? const Icon(Icons.mic, color: kGold, size: 30) : null),
              ])),
            );
          });
        },
      ),
    ]),
  );

  Widget _discoverTab() => GridView.count(padding: const EdgeInsets.all(14), crossAxisCount: 3, crossAxisSpacing: 10, mainAxisSpacing: 10, children: ['نمر 🐯', 'حديقة gogo 🎰', 'طماع 💎', 'هدف عالمي ⚽', 'الفرعون 👑', 'أوليمبوس ⚡', 'السكر 🍬', 'الفيفا 🏆', '1000 ليلة 🕌'].map((g) => Container(decoration: BoxDecoration(color: kCard, borderRadius: BorderRadius.circular(14)), child: Center(child: Text(g, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold))))).toList());

  Widget _momentsTab(Map<String, dynamic> u) => Center(child: ElevatedButton.icon(style: ElevatedButton.styleFrom(backgroundColor: kCyan, foregroundColor: Colors.black), onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('ساحة اللحظات نشطة'))), icon: const Icon(Icons.auto_awesome), label: const Text('ساحة اللحظات والمنشورات')));

  Widget _msgTab() => ListView(padding: const EdgeInsets.all(14), children: const [ListTile(tileColor: kCard, leading: Icon(Icons.verified_user, color: kCyan), title: Text('إدارة تطبيق gogo', textAlign: TextAlign.right), subtitle: Text('أهلاً بك في الواجهة الليلية الفخمة!', textAlign: TextAlign.right))]);
}

