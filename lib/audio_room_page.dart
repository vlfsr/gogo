import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:zego_uikit_prebuilt_live_audio_room/zego_uikit_prebuilt_live_audio_room.dart';

const int zegoAppID = 1570507309;
const String zegoAppSign = '10017d475c162c616aea2813e40e86cbf91adba39a0b1114dd48f70e51fc97a0';

class AudioRoomPage extends StatelessWidget {
  final String roomId, hostId, userName;
  final bool isHost;
  const AudioRoomPage({super.key, required this.roomId, required this.hostId, required this.isHost, required this.userName});

  String _safeZegoId(String rawUid) {
    final clean = rawUid.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
    return clean.length > 20 ? clean.substring(0, 20) : (clean.isEmpty ? 'user12345' : clean);
  }

  void _giftSheet(BuildContext context) {
    final gifts = [
      {'name': 'وردة 🌹', 'cost': 10},
      {'name': 'قلب ذهبي 💛', 'cost': 50},
      {'name': 'تاج الملك 👑', 'cost': 200},
      {'name': 'سيارة رياضية 🏎️', 'cost': 500},
    ];
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1B36),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('إرسال هدية ودعم الغرفة', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            itemCount: gifts.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: 2.4, crossAxisSpacing: 10, mainAxisSpacing: 10),
            itemBuilder: (context, i) {
              final g = gifts[i];
              return ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF282A52)),
                onPressed: () async {
                  final uid = FirebaseAuth.instance.currentUser!.uid;
                  final cost = g['cost'] as int;
                  final ref = FirebaseFirestore.instance.collection('users').doc(uid);
                  final cur = ((await ref.get()).data()?['coins'] ?? 0) as int;
                  if (cur < cost) {
                    if (ctx.mounted) {
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('رصيد الكوينزات غير كافٍ!')));
                    }
                    return;
                  }
                  await ref.update({'coins': FieldValue.increment(-cost)});
                  if (hostId.isNotEmpty && hostId != uid) {
                    await FirebaseFirestore.instance.collection('users').doc(hostId).update({'coins': FieldValue.increment(cost)});
                  }
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(backgroundColor: Colors.amber.shade800, content: Text('تم إرسال ${g['name']} (-$cost كوين)!')));
                  }
                },
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(g['name'] as String),
                  Text('${g['cost']} كوين', style: const TextStyle(color: Colors.amber, fontSize: 12)),
                ]),
              );
            },
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rawUid = FirebaseAuth.instance.currentUser?.uid ?? 'guest001';
    final zegoUserId = _safeZegoId(rawUid);
    final safeName = userName.trim().isEmpty ? 'مستخدم gogo' : userName.trim();

    return PopScope(
      onPopInvokedWithResult: (didPop, _) async {
        if (isHost) {
          await FirebaseFirestore.instance.collection('rooms').doc(roomId).update({'isLive': false});
        }
      },
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: SafeArea(
          child: Stack(children: [
            ZegoUIKitPrebuiltLiveAudioRoom(
              appID: zegoAppID,
              appSign: zegoAppSign,
              userID: zegoUserId,
              userName: safeName,
              roomID: roomId,
              config: isHost ? ZegoUIKitPrebuiltLiveAudioRoomConfig.host() : ZegoUIKitPrebuiltLiveAudioRoomConfig.audience(),
            ),
            Positioned(
              bottom: 85,
              right: 16,
              child: FloatingActionButton(
                heroTag: 'giftBtn',
                backgroundColor: Colors.amber,
                onPressed: () => _giftSheet(context),
                child: const Icon(Icons.card_giftcard, color: Colors.black),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
