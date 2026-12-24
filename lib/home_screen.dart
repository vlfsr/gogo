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
  int _tabIndex = 0;
  String _topFilter = 'الكل';
  String _selectedCountry = 'العراق';

  static const Color kBgDark = Color(0xFF0A0E1A);
  static const Color kCardDark = Color(0xFF131A2B);
  static const Color kAccentGold = Color(0xFFFFD700);
  static const Color kAccentCyan = Color(0xFF00E5FF);

  final List<Map<String, String>> _countries = [
    {'name': 'الكل', 'flag': '🌍'},
    {'name': 'العراق', 'flag': '🇮🇶'},
    {'name': 'سوريا', 'flag': '🇸🇾'},
    {'name': 'الأردن', 'flag': '🇯🇴'},
    {'name': 'السعودية', 'flag': '🇸🇦'},
    {'name': 'مصر', 'flag': '🇪🇬'},
    {'name': 'الإمارات', 'flag': '🇦🇪'},
  ];

  void _openCreateRoom(Map<String, dynamic> userData) {
    final titleCtrl = TextEditingController(text: 'الغرفة الرسمية ${userData['name'] ?? ''}');
    String country = userData['country'] ?? 'العراق';
    String tag = 'دردشة';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: kCardDark,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('إنشاء غرفتي الصوتية', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: kAccentGold)),
              const SizedBox(height: 14),
              TextField(controller: titleCtrl, textAlign: TextAlign.right, decoration: const InputDecoration(labelText: 'اسم الغرفة', border: OutlineInputBorder())),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: country,
                    dropdownColor: kCardDark,
                    decoration: const InputDecoration(labelText: 'الدولة', border: OutlineInputBorder()),
                    items: _countries.where((c) => c['name'] != 'الكل').map((c) => DropdownMenuItem(value: c['name'], child: Text('${c['flag']} ${c['name']}'))).toList(),
                    onChanged: (v) => setS(() => country = v ?? 'العراق'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: tag,
                    dropdownColor: kCardDark,
                    decoration: const InputDecoration(labelText: 'التصنيف', border: OutlineInputBorder()),
                    items: ['دردشة', 'بابجي', 'غناء', 'كرة القدم', 'مسابقات'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                    onChanged: (v) => setS(() => tag = v ?? 'دردشة'),
                  ),
                ),
              ]),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: kAccentGold, foregroundColor: Colors.black, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                  onPressed: () async {
                    final uid = FirebaseAuth.instance.currentUser!.uid;
                    final roomId = 'room_${uid.substring(0, 6)}_${DateTime.now().millisecondsSinceEpoch % 10000}';
                    await FirebaseFirestore.instance.collection('rooms').doc(roomId).set({
                      'roomId': roomId,
                      'hostId': uid,
                      'hostName': userData['name'] ?? 'مضيف',
                      'title': titleCtrl.text.trim(),
                      'country': country,
                      'category': tag,
                      'photoB64': userData['photoB64'] ?? '',
                      'isLive': true,
                      'popularity': 105,
                      'createdAt': FieldValue.serverTimestamp(),
                    });
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (mounted) {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => AudioRoomPage(roomId: roomId, hostId: uid, isHost: true, userName: userData['name'] ?? 'مضيف')));
                    }
                  },
                  child: const Text('دخول وبدء البث المباشر', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('users').doc(uid).snapshots(),
      builder: (context, snap) {
        final userData = (snap.data?.data() as Map<String, dynamic>?) ?? {'uid': uid, 'name': 'مستخدم gogo', 'coins': 1000, 'vip': 0, 'shortId': '3824366'};
        final pages = [
          _buildRoomTab(userData),
          _buildDiscoverTab(),
          _buildMomentsTab(userData),
          _buildMessagesTab(),
          ProfileScreen(userData: userData),
        ];
        return Scaffold(
          backgroundColor: kBgDark,
          body: SafeArea(child: pages[_tabIndex]),
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: _tabIndex,
            onTap: (i) => setState(() => _tabIndex = i),
            type: BottomNavigationBarType.fixed,
            backgroundColor: const Color(0xFF0E1424),
            selectedItemColor: kAccentGold,
            unselectedItemColor: Colors.white54,
            selectedFontSize: 12,
            unselectedFontSize: 11,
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

  // 1. تبويب الغرفة (مطابق لهيكل الصورة 1 باللون الكحلي الداكن والأسود)
  Widget _buildRoomTab(Map<String, dynamic> userData) {
    return SingleChildScrollView(
      child: Column(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [Color(0xFF16213E), Color(0xFF0A0E1A)], begin: Alignment.topCenter, end: Alignment.bottomCenter),
            ),
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(icon: const Icon(Icons.search, color: Colors.white), onPressed: () {}),
                    IconButton(icon: const Icon(Icons.add_home_work_outlined, color: kAccentGold), onPressed: () => _openCreateRoom(userData)),
                    const Spacer(),
                    for (final t in ['متعلق', 'الشائع', 'الكل'])
                      GestureDetector(
                        onTap: () => setState(() => _topFilter = t),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Text(t, style: TextStyle(fontSize: _topFilter == t ? 20 : 15, fontWeight: FontWeight.bold, color: _topFilter == t ? kAccentGold : Colors.white70)),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // عمود الترتيب الجانبي
                    Container(
                      width: 62,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(color: kCardDark.withValues(alpha: 0.9), borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white12)),
                      child: Column(
                        children: [
                          const Text('الترتيب', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: kAccentGold)),
                          const SizedBox(height: 6),
                          for (int i = 0; i < 3; i++)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: CircleAvatar(radius: 17, backgroundColor: i == 0 ? kAccentGold : Colors.blueGrey, child: Icon(Icons.person, size: 18, color: i == 0 ? Colors.black : Colors.white)),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    // بنر غرفة الحفلة الرئيسي
                    Expanded(
                      child: GestureDetector(
                        onTap: () => _openCreateRoom(userData),
                        child: Container(
                          height: 155,
                          decoration: BoxDecoration(
