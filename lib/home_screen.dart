import 'dart:math';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'audio_room_page.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _selectedCountry = 'الشائع';
  final _countries = [
    {'name': 'الشائع', 'flag': '🔥'}, {'name': 'العراق', 'flag': '🇮🇶'}, {'name': 'السعودية', 'flag': '🇸🇦'},
    {'name': 'مصر', 'flag': '🇪🇬'}, {'name': 'الأردن', 'flag': '🇯🇴'}, {'name': 'الإمارات', 'flag': '🇦🇪'}, {'name': 'سوريا', 'flag': '🇸🇾'},
  ];

  void _createRoom(Map<String, dynamic> userData) {
    final titleCtrl = TextEditingController(text: 'غرفة ${userData['name'] ?? 'gogo'}');
    String country = 'العراق', cat = 'دردشة';
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          backgroundColor: const Color(0xFF1A1B36),
          title: const Text('إنشاء غرفة صوتية', textAlign: TextAlign.right),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: titleCtrl, textAlign: TextAlign.right, decoration: const InputDecoration(labelText: 'عنوان الغرفة')),
            DropdownButtonFormField<String>(
              value: country, dropdownColor: const Color(0xFF1A1B36), decoration: const InputDecoration(labelText: 'الدولة'),
              items: ['العراق', 'السعودية', 'مصر', 'الأردن', 'الإمارات', 'سوريا'].map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
              onChanged: (v) => setS(() => country = v!),
            ),
            DropdownButtonFormField<String>(
              value: cat, dropdownColor: const Color(0xFF1A1B36), decoration: const InputDecoration(labelText: 'التصنيف'),
              items: ['دردشة', 'ألعاب', 'موسيقى', 'مسابقات'].map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
              onChanged: (v) => setS(() => cat = v!),
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF7C4DFF)),
              onPressed: () async {
                final roomId = 'room_${10000 + Random().nextInt(89999)}';
                final uid = FirebaseAuth.instance.currentUser!.uid;
                await FirebaseFirestore.instance.collection('rooms').doc(roomId).set({
                  'roomId': roomId, 'title': titleCtrl.text.trim().isEmpty ? 'غرفة صوتية' : titleCtrl.text.trim(),
                  'hostId': uid, 'hostName': userData['name'] ?? 'مضيف', 'country': country, 'category': cat, 'isLive': true, 'createdAt': FieldValue.serverTimestamp(),
                });
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => AudioRoomPage(roomId: roomId, hostId: uid, isHost: true, userName: userData['name'] ?? 'مضيف')));
                }
              },
              child: const Text('ابدأ البث'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('users').doc(uid).snapshots(),
      builder: (context, uSnap) {
        final userData = (uSnap.data?.data() as Map<String, dynamic>?) ?? {'coins': 0};
        return Scaffold(
          appBar: AppBar(
            backgroundColor: const Color(0xFF15162E),
            title: Row(children: [
              const Text('gogo', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 24)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(color: Colors.amber.withOpacity(0.15), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.amber)),
                child: Row(children: [const Icon(Icons.monetization_on, color: Colors.amber, size: 18), const SizedBox(width: 5), Text('${userData['coins'] ?? 0}', style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.bold))]),
              ),
              IconButton(icon: const Icon(Icons.logout, color: Colors.white70), onPressed: () => FirebaseAuth.instance.signOut()),
            ]),
          ),
          body: Column(children: [
            Container(
              height: 52, color: const Color(0xFF15162E),
              child: ListView.builder(
                scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 8), itemCount: _countries.length,
                itemBuilder: (context, i) {
                  final item = _countries[i];
                  final sel = _selectedCountry == item['name'];
                  return GestureDetector(
                    onTap: () => setState(() => _selectedCountry = item['name']!),
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 5, vertical: 7), padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(color: sel ? const Color(0xFF7C4DFF) : const Color(0xFF222447), borderRadius: BorderRadius.circular(20)),
                      child: Row(children: [Text(item['flag']!), const SizedBox(width: 6), Text(item['name']!, style: TextStyle(fontWeight: sel ? FontWeight.bold : FontWeight.normal))]),
                    ),
                  );
                },
              ),
            ),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: _selectedCountry == 'الشائع'
                    ? FirebaseFirestore.instance.collection('rooms').where('isLive', isEqualTo: true).snapshots()
                    : FirebaseFirestore.instance.collection('rooms').where('isLive', isEqualTo: true).where('country', isEqualTo: _selectedCountry).snapshots(),
                builder: (context, rSnap) {
                  if (rSnap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                  final docs = rSnap.data?.docs ?? [];
                  if (docs.isEmpty) return Center(child: Text('لا توجد غرف في $_selectedCountry حالياً\nاضغط بالأسفل لإنشاء غرفة!', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white60)));
                  return GridView.builder(
                    padding: const EdgeInsets.all(12),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: 0.95, crossAxisSpacing: 12, mainAxisSpacing: 12),
                    itemCount: docs.length,
                    itemBuilder: (context, i) {
                      final r = docs[i].data() as Map<String, dynamic>;
                      return GestureDetector(
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AudioRoomPage(roomId: r['roomId'], hostId: r['hostId'] ?? '', isHost: r['hostId'] == uid, userName: userData['name'] ?? 'مستمع'))),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF252850), Color(0xFF181A36)]), borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.white12)),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                              Text('${r['country'] ?? '🔥'}', style: const TextStyle(fontSize: 11)),
                              Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), decoration: BoxDecoration(color: const Color(0xFF7C4DFF), borderRadius: BorderRadius.circular(10)), child: Text(r['category'] ?? 'دردشة', style: const TextStyle(fontSize: 11))),
                            ]),
                            const Spacer(),
                            const Center(child: CircleAvatar(radius: 26, backgroundColor: Color(0xFF7C4DFF), child: Icon(Icons.headset_mic, color: Colors.white))),
                            const Spacer(),
                            Text(r['title'] ?? 'غرفة gogo', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold)),
                            Text('المضيف: ${r['hostName'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white60, fontSize: 12)),
                          ]),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ]),
          floatingActionButton: FloatingActionButton.extended(backgroundColor: const Color(0xFF7C4DFF), onPressed: () => _createRoom(userData), icon: const Icon(Icons.add_call), label: const Text('إنشاء غرفة')),
          floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
        );
      },
    );
  }
}
