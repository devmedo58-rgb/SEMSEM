import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:livekit_client/livekit_client.dart' hide ConnectionState;

const _supabaseUrl = 'https://phjqluxvybldyfeqekaw.supabase.co';
const _supabasePublishableKey = 'sb_publishable_slWw4keLmF4A3DeoRyyZbA_FD2p0RAK';
const _liveKitRoomId = 'semsema-lobby';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: _supabaseUrl, publishableKey: _supabasePublishableKey);
  await LiveKitClient.initialize();
  runApp(const SemoRoomApp());
}

const _bg = Color(0xFF100B20);
const _panel = Color(0xFF211638);
const _panel2 = Color(0xFF2C1D45);
const _purple = Color(0xFF9B63FF);
const _pink = Color(0xFFE45CB5);
const _mutedColor = Color(0xFFB9A9D0);

class SemoRoomApp extends StatelessWidget {
  const SemoRoomApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'SeMo Chat Room',
        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: _bg,
          colorScheme: ColorScheme.fromSeed(seedColor: _purple, brightness: Brightness.dark),
          useMaterial3: true,
        ),
        home: const AuthGate(),
      );
}


class AuthGate extends StatelessWidget {
  const AuthGate({super.key});
  @override
  Widget build(BuildContext context) {
    final client = Supabase.instance.client;
    return StreamBuilder<AuthState>(
      stream: client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        if (client.auth.currentSession != null) return const BannerScreen();
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        return const LoginScreen();
      },
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  Future<void> _signIn() async {
    if (_email.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() => _error = 'اكتب البريد الإلكتروني وكلمة المرور.');
      return;
    }
    setState(() { _busy = true; _error = null; });
    try {
      await Supabase.instance.client.auth.signInWithPassword(
        email: _email.text.trim(), password: _password.text,
      );
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = 'تعذر تسجيل الدخول: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() { _email.dispose(); _password.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.nightlife, color: _pink, size: 64),
          const SizedBox(height: 12),
          const Text('SeMo Chat', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text('سجّل دخولك بحسابك الحالي', style: TextStyle(color: _mutedColor)),
          const SizedBox(height: 24),
          TextField(controller: _email, keyboardType: TextInputType.emailAddress,
            textDirection: TextDirection.ltr, decoration: const InputDecoration(
              labelText: 'البريد الإلكتروني', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          TextField(controller: _password, obscureText: true,
            textDirection: TextDirection.ltr, decoration: const InputDecoration(
              labelText: 'كلمة المرور', border: OutlineInputBorder())),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.redAccent)),
          ],
          const SizedBox(height: 18),
          SizedBox(width: double.infinity, child: FilledButton(
            onPressed: _busy ? null : _signIn,
            child: Text(_busy ? 'جاري تسجيل الدخول...' : 'تسجيل الدخول'),
          )),
        ]),
      ),
    )),
  );
}

class BannerScreen extends StatefulWidget {
  const BannerScreen({super.key});
  @override
  State<BannerScreen> createState() => _BannerScreenState();
}

class _BannerScreenState extends State<BannerScreen> {
  int _seconds = 3;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_seconds <= 1) {
        timer.cancel();
        _enterRoom();
      } else {
        setState(() => _seconds--);
      }
    });
  }

  void _enterRoom() {
    _timer?.cancel();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const RoomScreen()),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Stack(fit: StackFit.expand, children: [
      const DecoratedBox(decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [Color(0xFF39205C), Color(0xFF100B20), Color(0xFF1D1235)]))),
      const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.nightlife, size: 76, color: Color(0xFFE45CB5)),
        SizedBox(height: 14),
        Text('SeMo Chat', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
        SizedBox(height: 6),
        Text('غرفة صوتية عالمية', style: TextStyle(color: _mutedColor)),
      ])),
      Positioned(top: 48, right: 18, child: TextButton(
        onPressed: _enterRoom,
        style: TextButton.styleFrom(backgroundColor: Colors.black45, foregroundColor: Colors.white),
        child: Text('تخطي  $_seconds ث'),
      )),
    ]),
  );
}

class RoomScreen extends StatefulWidget {
  const RoomScreen({super.key});

  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  final Set<int> _occupied = {1, 4, 7, 12, 16};
  int? _mySeat;
  bool _muted = false;
  bool _showGifts = false;
  String _notice = 'أهلاً بيكم في غرفة SeMo Chat ❤️';
  String _roomName = '𝑺𝒆𝑴𝒐 Management';
  String _roomPasscode = '';
  int _seatCount = 20;
  int _backgroundChoice = 0;
  bool _soundEnabled = true;
  bool _showEntranceEffects = true;
  bool _showGiftEffects = true;
  bool _roomLocked = false;
  Room? _liveKitRoom;
  bool _liveKitConnected = false;
  bool _microphoneAllowed = false;
  bool _connecting = true;
  Timer? _roomRefreshTimer;
  bool _refreshingRoom = false;
  bool _isOwner = false;
  bool _isManager = false;
  bool _micOpenForAll = false;
  String? _myIdentity;
  String _myDisplayName = 'عضو';
  int _memberCount = 0;
  int _xcoins = 0;
  int _diamonds = 0;
  String? _giftRecipientId;
  final Map<int, String> _seatNames = {};
  final Map<int, String> _seatIds = {};
  List<Map<String, dynamic>> _members = [];
  List<Map<String, dynamic>> _chatItems = [];
  final TextEditingController _chatController = TextEditingController();

  Future<Map<String, dynamic>> _invokeMic(String action, [Map<String, dynamic> extra = const {}]) async {
    final result = await Supabase.instance.client.functions.invoke(
      'mic-control', body: {'roomName': _liveKitRoomId, 'action': action, ...extra});
    if (result.data is Map) {
      final data = Map<String, dynamic>.from(result.data as Map);
      if (data['error'] != null) throw Exception(data['error'].toString());
      return data;
    }
    throw Exception('استجابة إدارة المايك غير مفهومة');
  }

  Future<Map<String, dynamic>> _invokeWallet(String action, [Map<String, dynamic> extra = const {}]) async {
    final result = await Supabase.instance.client.functions.invoke(
      'room-wallet', body: {'roomName': _liveKitRoomId, 'action': action, ...extra});
    if (result.data is Map) {
      final data = Map<String, dynamic>.from(result.data as Map);
      if (data['error'] != null) throw Exception(data['error'].toString());
      return data;
    }
    throw Exception('استجابة المحفظة غير مفهومة');
  }

  Future<void> _loadWallet() async {
    try {
      final data = await _invokeWallet('balance');
      if (!mounted) return;
      setState(() {
        _xcoins = (data['balance'] as num?)?.toInt() ?? 0;
        _diamonds = (data['diamonds'] as num?)?.toInt() ?? 0;
      });
    } catch (e) {
      if (mounted) setState(() => _notice = 'تعذر تحميل المحفظة: $e');
    }
  }

  Future<void> _loadRoomChat() async {
    try {
      final data = await _invokeWallet('room_chat_history');
      final raw = data['events'];
      if (!mounted || raw is! List) return;
      setState(() => _chatItems = raw.whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e)).toList());
    } catch (_) {}
  }

  Future<void> _sendRoomMessage() async {
    final text = _chatController.text.trim();
    final room = _liveKitRoom;
    final identity = _myIdentity;
    if (text.isEmpty || room == null || identity == null) return;
    final sid = room.localParticipant.sid;
    if (sid == null || sid.isEmpty) {
      setState(() => _notice = 'اتصال الغرفة غير جاهز لإرسال الرسائل.');
      return;
    }
    try {
      await _invokeWallet('room_chat_log', {
        'eventType': 'message', 'actorId': identity, 'actorName': _myDisplayName,
        'message': text, 'participantSid': sid,
        'eventKey': 'message:$identity:${DateTime.now().microsecondsSinceEpoch}',
      });
      _chatController.clear();
      await _loadRoomChat();
    } catch (e) {
      if (mounted) setState(() => _notice = 'تعذر إرسال الرسالة: $e');
    }
  }

  Future<void> _sendRoomGift(String giftName) async {
    final recipientId = _giftRecipientId;
    if (recipientId == null || recipientId.isEmpty) {
      setState(() => _notice = 'اختار عضو موجود في الغرفة الأول.');
      return;
    }
    try {
      final giftId = '${_myIdentity ?? 'user'}-${DateTime.now().microsecondsSinceEpoch}';
      await _invokeWallet('gift', {
        'giftId': giftId, 'giftName': giftName, 'recipientIdentity': recipientId,
      });
      await _loadWallet();
      if (mounted) setState(() {
        _showGifts = false;
        _notice = 'تم إرسال $giftName بنجاح 🎁';
      });
    } catch (e) {
      if (mounted) setState(() => _notice = 'تعذر إرسال الهدية: $e');
    }
  }

  Future<void> _refreshRoomState() async {
    if (_refreshingRoom || !_liveKitConnected || _liveKitRoom == null) return;
    _refreshingRoom = true;
    try {
      final client = Supabase.instance.client;
      final status = await _invokeMic('my_status');
      final approvedRows = await client.from('room_mic_requests')
          .select('user_id,display_name,seat_number,status')
          .eq('room_id', _liveKitRoomId).eq('status', 'approved');
      final room = _liveKitRoom!;
      final participants = <dynamic>[room.localParticipant, ...room.remoteParticipants.values];
      final ids = participants.map((p) => p.identity.toString()).toSet().toList();
      final profileRows = ids.isEmpty ? <dynamic>[] : await client.from('semsema_public_profiles')
          .select('id,display_name,avatar_url').inFilter('id', ids);
      final profiles = <String, Map<String, dynamic>>{};
      for (final row in profileRows) {
        final item = Map<String, dynamic>.from(row as Map);
        profiles[item['id'].toString()] = item;
      }
      final members = <Map<String, dynamic>>[];
      for (final participant in participants) {
        final id = participant.identity.toString();
        final profile = profiles[id] ?? const <String, dynamic>{};
        members.add({'id': id, 'name': (profile['display_name'] ?? participant.name ?? 'عضو').toString(),
          'avatar': profile['avatar_url']});
      }
      final names = <int, String>{};
      final seatIds = <int, String>{};
      for (final row in approvedRows) {
        final id = row['user_id']?.toString();
        final value = row['seat_number'];
        if (id == null || value is! num || !ids.contains(id)) continue;
        final seat = value.toInt();
        if (seat < 1 || seat > 30 || names.containsKey(seat)) continue;
        String label = row['display_name']?.toString() ?? 'عضو';
        for (final member in members) { if (member['id'] == id) { label = member['name'].toString(); break; } }
        names[seat] = label;
        seatIds[seat] = id;
      }
      if (!mounted) return;
      setState(() {
        _isManager = status['isManager'] == true;
        _micOpenForAll = status['micOpenForAll'] == true;
        _microphoneAllowed = status['microphoneAllowed'] == true;
        _seatCount = (status['micSeatCount'] as num?)?.toInt() ?? _seatCount;
        _members = members;
        _memberCount = members.length;
        _seatNames..clear()..addAll(names);
        _seatIds..clear()..addAll(seatIds);
        _occupied..clear()..addAll(names.keys);
        _mySeat = null;
        for (final entry in names.entries) {
          if (members.any((m) => m['id'] == _myIdentity && m['name'] == entry.value)) {
            _mySeat = entry.key;
          }
        }
        if (_giftRecipientId == null || !members.any((m) => m['id'] == _giftRecipientId)) {
          _giftRecipientId = members.where((m) => m['id'] != _myIdentity).isEmpty
              ? null : members.firstWhere((m) => m['id'] != _myIdentity)['id'].toString();
        }
      });
    } catch (e) {
      if (mounted) setState(() => _notice = 'تعذر تحديث أعضاء الغرفة: $e');
    } finally {
      _refreshingRoom = false;
    }
  }

  Future<void> _requestMicSeat(int seat) async {
    if (_roomLocked) { setState(() => _notice = 'الغرفة مقفولة حالياً 🔒'); return; }
    final room = _liveKitRoom;
    if (room == null || !_liveKitConnected) { setState(() => _notice = 'استنى لحد ما الاتصال يكتمل.'); return; }
    try {
      if (_isManager || _micOpenForAll || _microphoneAllowed) {
        await room.localParticipant.setMicrophoneEnabled(true);
        if (!mounted) return;
        setState(() {
          _muted = false; _mySeat = seat; _occupied.add(seat);
          _seatNames[seat] = _myDisplayName;
          _notice = 'المايك مفتوح. تم اختيار المقعد $seat على جهازك.';
        });
      } else {
        await _invokeMic('request', {'displayName': _myDisplayName, 'seatNumber': seat});
        if (mounted) setState(() => _notice = 'طلب المايك اتبعت للإدارة، استنى الموافقة 💜');
      }
      await _refreshRoomState();
    } catch (e) {
      if (mounted) setState(() => _notice = 'تعذر طلب المايك: $e');
    }
  }

  Future<void> _toggleAllMics() async {
    try {
      final data = await _invokeMic('set_open', {'open': !_micOpenForAll});
      if (!mounted) return;
      setState(() {
        _micOpenForAll = data['open'] == true;
        _notice = _micOpenForAll ? 'تم فتح المايكات للجميع 🎙️' : 'تم قفل المايكات للجميع 🔒';
      });
      await _refreshRoomState();
    } catch (e) {
      if (mounted) setState(() => _notice = 'تعذر تغيير صلاحية المايك: $e');
    }
  }

  Future<void> _showMicRequests() async {
    try {
      final data = await _invokeMic('list_requests');
      final requests = (data['requests'] as List? ?? [])
          .whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      if (!mounted) return;
      await showModalBottomSheet<void>(
        context: context, backgroundColor: _panel, showDragHandle: true,
        builder: (sheetContext) => SafeArea(
          child: requests.isEmpty
              ? const Padding(padding: EdgeInsets.all(24), child: Text('لا توجد طلبات مايك معلقة.', textAlign: TextAlign.center))
              : ListView.builder(
                  shrinkWrap: true, itemCount: requests.length,
                  itemBuilder: (_, index) {
                    final req = requests[index];
                    final id = req['user_id'].toString();
                    return ListTile(
                      title: Text('${req['display_name'] ?? id} • مقعد ${req['seat_number'] ?? '—'}'),
                      trailing: Wrap(children: [
                        IconButton(icon: const Icon(Icons.check_circle, color: Colors.green), onPressed: () async {
                          try { await _invokeMic('approve', {'targetIdentity': id});
                            if (sheetContext.mounted) Navigator.pop(sheetContext); await _refreshRoomState();
                          } catch (e) { if (mounted) setState(() => _notice = 'تعذرت الموافقة: $e'); }
                        }),
                        IconButton(icon: const Icon(Icons.cancel, color: Colors.redAccent), onPressed: () async {
                          try { await _invokeMic('reject', {'targetIdentity': id});
                            if (sheetContext.mounted) Navigator.pop(sheetContext); await _refreshRoomState();
                          } catch (e) { if (mounted) setState(() => _notice = 'تعذر الرفض: $e'); }
                        }),
                      ]),
                    );
                  },
                ),
        ),
      );
    } catch (e) {
      if (mounted) setState(() => _notice = 'طلبات المايك للمالك والأدمن فقط: $e');
    }
  }

  Future<void> _setRoomLock() async {
    if (!_isOwner) { setState(() => _notice = 'قفل وفتح الغرفة من صلاحية المالك فقط.'); return; }
    if (_roomLocked) {
      try { await _invokeMic('set_room_lock', {'locked': false});
        if (mounted) setState(() { _roomLocked = false; _notice = 'تم فتح الغرفة.'; });
      } catch (e) { if (mounted) setState(() => _notice = 'تعذر فتح الغرفة: $e'); }
      return;
    }
    final controller = TextEditingController();
    final password = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _panel, title: const Text('قفل الغرفة'),
        content: TextField(controller: controller, keyboardType: TextInputType.number, maxLength: 3,
          decoration: const InputDecoration(labelText: 'كلمة مرور من 3 أرقام')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text), child: const Text('قفل')),
        ],
      ),
    );
    controller.dispose();
    if (password == null) return;
    try { await _invokeMic('set_room_lock', {'locked': true, 'password': password});
      if (mounted) setState(() { _roomLocked = true; _notice = 'تم قفل الغرفة بكلمة المرور.'; });
    } catch (e) { if (mounted) setState(() => _notice = 'تعذر قفل الغرفة: $e'); }
  }

  Future<void> _connectLiveKit() async {
    try {
      final client = Supabase.instance.client;
      if (client.auth.currentSession == null) throw Exception('انتهت الجلسة. سجّل الدخول مرة أخرى.');
      final roomRow = await client.from('rooms')
          .select('title,is_locked,owner_id,mic_open_for_all,mic_seat_count')
          .eq('room_id', _liveKitRoomId).maybeSingle();
      if (roomRow == null) throw Exception('الغرفة الأساسية غير موجودة في قاعدة البيانات.');
      var roomPassword = '';
      final currentUser = client.auth.currentUser;
      final ownerOfRoom = roomRow['owner_id'] == currentUser?.id;
      if (roomRow['is_locked'] == true && !ownerOfRoom) {
        final controller = TextEditingController();
        final entered = await showDialog<String>(
          context: context, barrierDismissible: false,
          builder: (dialogContext) => AlertDialog(
            backgroundColor: _panel, title: const Text('🔒 الغرفة مقفولة'),
            content: TextField(controller: controller, keyboardType: TextInputType.number,
              maxLength: 3, decoration: const InputDecoration(labelText: 'كلمة المرور المكونة من 3 أرقام')),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('إلغاء')),
              FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text), child: const Text('دخول')),
            ],
          ),
        );
        controller.dispose();
        if (entered == null) throw Exception('تم إلغاء دخول الغرفة.');
        if (!RegExp(r'^\\d{3}
      final data = tokenResult.data;
      if (data is! Map || data['serverUrl'] == null || data['participantToken'] == null) {
        throw Exception('سيرفر LiveKit لم يرجع بيانات اتصال صالحة.');
      }
      final room = Room();
      await room.connect(
        data['serverUrl'] as String,
        data['participantToken'] as String,
        roomOptions: const RoomOptions(adaptiveStream: true, dynacast: true),
      );
      if (!mounted) { await room.disconnect(); return; }
      final user = client.auth.currentUser;
      final profile = user == null ? null : await client.from('semsema_public_profiles')
          .select('display_name').eq('id', user.id).maybeSingle();
      setState(() {
        _liveKitRoom = room;
        _liveKitConnected = true;
        _myIdentity = user?.id;
        _isOwner = roomRow['owner_id'] == user?.id;
        _roomLocked = roomRow['is_locked'] == true;
        _isManager = data['isManager'] == true;
        _micOpenForAll = data['micOpenForAll'] == true;
        _microphoneAllowed = data['microphoneAllowed'] == true;
        _seatCount = (roomRow['mic_seat_count'] as num?)?.toInt() ?? _seatCount;
        _myDisplayName = (profile?['display_name'] as String?)?.trim().isNotEmpty == true
            ? (profile!['display_name'] as String).trim() : 'عضو';
        _connecting = false;
        _roomName = (roomRow['title'] as String?) ?? _roomName;
        _notice = 'متصل بالغرفة الحقيقية عبر LiveKit';
      });
      await _loadWallet();
      await _refreshRoomState();
      await _loadRoomChat();
      _roomRefreshTimer?.cancel();
      _roomRefreshTimer = Timer.periodic(const Duration(seconds: 5), (_) {
        _refreshRoomState();
        _loadRoomChat();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() { _connecting = false; _liveKitConnected = false; _notice = 'فشل اتصال الغرفة: $e'; });
    }
  }

  Future<void> _toggleMicrophone() async {
    final room = _liveKitRoom;
    if (!_liveKitConnected || room == null) {
      setState(() => _notice = 'الغرفة غير متصلة بالصوت حالياً.');
      return;
    }
    if (!_microphoneAllowed) {
      setState(() => _notice = 'المايك غير مسموح لحسابك حتى يوافق المالك أو يفتح المايكات.');
      return;
    }
    try {
      final enabled = _muted;
      await room.localParticipant?.setMicrophoneEnabled(enabled);
      if (mounted) setState(() { _muted = !enabled; _notice = enabled ? 'الميكروفون مفتوح 🎙️' : 'تم كتم الميكروفون'; });
    } catch (e) {
      if (mounted) setState(() => _notice = 'تعذر تشغيل المايك: $e');
    }
  }

  @override
  void initState() {
    super.initState();
    _connectLiveKit();
  }

  @override
  void dispose() {
    _roomRefreshTimer?.cancel();
    _chatController.dispose();
    _liveKitRoom?.disconnect();
    super.dispose();
  }

  Future<void> _editWelcomeMessage() async {
    final controller = TextEditingController(text: _notice);
    final value = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _panel,
      showDragHandle: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(
          18, 8, 18, MediaQuery.of(sheetContext).viewInsets.bottom + 22,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('رسالة ترحيب الغرفة', textAlign: TextAlign.center,
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 14),
            TextField(controller: controller, maxLines: 3, minLines: 2,
              textAlign: TextAlign.right,
              decoration: const InputDecoration(
                hintText: 'اكتب رسالة الترحيب', filled: true,
                border: OutlineInputBorder(),
              )),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: () => Navigator.pop(sheetContext, controller.text),
              child: const Text('حفظ الرسالة'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (!mounted || value == null) return;
    setState(() => _notice = value.trim().isEmpty
        ? 'أهلاً بيكم في غرفة SeMo Chat ❤️' : value.trim());
  }

  Future<void> _openSeatMode() async {
    final count = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: _panel,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(14),
              child: Text('عدد المايكات',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            ),
            for (final option in [10, 15, 20, 25, 30])
              ListTile(
                title: Text('$option مايك'),
                trailing: _seatCount == option
                    ? const Icon(Icons.check, color: _pink) : null,
                onTap: () => Navigator.pop(sheetContext, option),
              ),
          ],
        ),
      ),
    );
    if (!mounted || count == null) return;
    try {
      await _invokeMic('set_mic_seat_count', {'micSeatCount': count});
      setState(() {
        _seatCount = count;
        _occupied.removeWhere((seat) => seat > count);
        _seatNames.removeWhere((seat, _) => seat > count);
        if (_mySeat != null && _mySeat! > count) _mySeat = null;
        _notice = 'تم حفظ عدد المايكات: $count';
      });
    } catch (e) {
      if (mounted) setState(() => _notice = 'تغيير عدد المايكات للمالك فقط: $e');
    }
  }

  void _openRoomTools() {
    final tools = <Map<String, Object>>[
      {'icon': Icons.sports_martial_arts, 'name': 'PK'},
      {'icon': Icons.card_giftcard, 'name': 'Red Envelope'},
      {'icon': Icons.sports_esports, 'name': 'Game Center'},
      {'icon': Icons.cleaning_services, 'name': 'Clean Text'},
      {'icon': Icons.music_note, 'name': 'Music'},
      {'icon': Icons.graphic_eq, 'name': 'Voice Effect'},
      {'icon': Icons.lock_outline, 'name': 'Lock Room'},
      {'icon': Icons.mic, 'name': 'Mic Mode'},
      {'icon': Icons.wallpaper, 'name': 'Background'},
      {'icon': Icons.history, 'name': 'Kick Record'},
      {'icon': Icons.auto_awesome, 'name': 'Visual Effect'},
      {'icon': Icons.share, 'name': 'Share'},
      {'icon': Icons.volume_up, 'name': _soundEnabled ? 'Sound On' : 'Sound Off'},
      {'icon': Icons.emoji_events, 'name': 'Scoreboard'},
      {'icon': Icons.notifications_active, 'name': 'Notifications'},
      {'icon': Icons.how_to_reg, 'name': 'Mic Requests'},
      {'icon': Icons.mic_external_on, 'name': 'Open/Close Mics'},
    ];
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _panel,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('🧰 أدوات الغرفة',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Flexible(
                child: GridView.builder(
                  shrinkWrap: true,
                  itemCount: tools.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3, mainAxisSpacing: 8,
                    crossAxisSpacing: 8, childAspectRatio: 1.18),
                  itemBuilder: (context, index) {
                    final item = tools[index];
                    return InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        final name = item['name'] as String;
                        Navigator.pop(sheetContext);
                        if (name == 'Mic Mode') {
                          _openSeatMode();
                        } else if (name == 'Background') {
                          setState(() => _backgroundChoice = (_backgroundChoice + 1) % 3);
                          setState(() => _notice = 'تم تغيير خلفية الغرفة (محلياً)');
                        } else if (name == 'Visual Effect') {
                          _openVisualEffects();
                        } else if (name == 'Music') {
                          _showFeature(name, 'لوحة الموسيقى التجريبية');
                        } else if (name == 'Game Center') {
                          _showFeature(name, 'مركز الألعاب التجريبي');
                        } else if (name == 'Red Envelope') {
                          _showFeature(name, 'إعدادات إرسال الظرف التجريبية');
                        } else if (name == 'Voice Effect') {
                          _showFeature(name, 'مؤثرات الصوت التجريبية');
                        } else if (name == 'Share') {
                          _showFeature(name, 'مشاركة رابط الغرفة غير مربوطة بعد');
                        } else if (name == 'Sound On' || name == 'Sound Off') {
                          setState(() {
                            _soundEnabled = !_soundEnabled;
                            _notice = _soundEnabled
                                ? 'تم تشغيل الصوت على هذا الجهاز'
                                : 'تم كتم الصوت على هذا الجهاز';
                          });
                        } else if (name == 'Lock Room') {
                          _setRoomLock();
                        } else if (name == 'Mic Requests') {
                          _showMicRequests();
                        } else if (name == 'Open/Close Mics') {
                          _toggleAllMics();
                        } else if (name == 'Clean Text') {
                          _clearRoomChat();
                        } else if (name == 'Kick Record') {
                          _showKickRecords();
                        } else if (name == 'Scoreboard') {
                          _showScoreboard();
                        } else if (name == 'PK' || name == 'Notifications') {
                          _showFeature(name, 'الربط الكامل لهذه الأداة ضمن دفعة الترتيب والألعاب.');
                        }
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: _panel2,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFF493263))),
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(item['icon'] as IconData, color: _pink, size: 25),
                            const SizedBox(height: 6),
                            Text(item['name'] as String, textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 10)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openVisualEffects() {
    showModalBottomSheet<void>(
      context: context, backgroundColor: _panel, showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Padding(padding: EdgeInsets.all(14),
            child: Text('✨ التحكم في المؤثرات',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold))),
          SwitchListTile(
            value: _showEntranceEffects,
            title: const Text('مؤثرات الدخول'),
            subtitle: const Text('إخفاء مؤثرات دخول الأعضاء على جهازك'),
            onChanged: (v) => setState(() => _showEntranceEffects = v)),
          SwitchListTile(
            value: _showGiftEffects,
            title: const Text('مؤثرات الهدايا'),
            subtitle: const Text('إخفاء مؤثرات الهدايا على جهازك'),
            onChanged: (v) => setState(() => _showGiftEffects = v)),
          const SizedBox(height: 12),
        ]),
      ),
    );
  }

  void _showFeature(String name, String message) {
    setState(() => _notice = '$name: $message');
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _panel,
        title: Text(name, textAlign: TextAlign.right),
        content: Text(message, textAlign: TextAlign.right),
        actions: [TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('تمام'))],
      ),
    );
  }

  void _openSettings() {
    showModalBottomSheet<void>(
      context: context, isScrollControlled: true, backgroundColor: _panel,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('إعدادات الغرفة', textAlign: TextAlign.center,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          Center(child: CircleAvatar(radius: 43, backgroundColor: _panel2,
            child: const Icon(Icons.camera_alt_outlined, color: _pink, size: 30))),
          const SizedBox(height: 8),
          const Text('صورة الغرفة (قريباً)', textAlign: TextAlign.center,
            style: TextStyle(color: _mutedColor, fontSize: 11)),
          const SizedBox(height: 12),
          _settingsTile(Icons.edit, 'اسم الغرفة', _roomName, () => _editRoomName()),
          _settingsTile(Icons.waving_hand_outlined, 'رسالة الترحيب', 'تعديل رسالة الترحيب', _editWelcomeMessage),
          _settingsTile(Icons.lock_outline, 'رمز دخول الغرفة', _roomPasscode.isEmpty ? 'غير مفعّل' : '••••••', _editPasscode),
          _settingsTile(Icons.mic, 'وضع المايكات', '$_seatCount مايك', _openSeatMode),
          _settingsTile(Icons.block, 'قائمة المحظورين', 'عرض القائمة (تجريبي)', () {
            Navigator.pop(sheetContext);
            setState(() => _notice = 'قائمة المحظورين: لا يوجد أعضاء محظورون في التجربة');
          }),
          _settingsTile(Icons.close, 'إغلاق الغرفة', 'إنهاء الغرفة الحالية', () {
            Navigator.pop(sheetContext);
            _showLeaveDialog();
          }),
          _settingsTile(Icons.wallpaper_outlined, 'تغيير الخلفية', 'اختيار مظهر الغرفة', () {
            setState(() => _backgroundChoice = (_backgroundChoice + 1) % 3);
            Navigator.pop(sheetContext);
            setState(() => _notice = 'تم تغيير مظهر خلفية الغرفة');
          }),
        ]),
      )),
    );
  }

  Widget _settingsTile(IconData icon, String title, String subtitle, VoidCallback action) => ListTile(
    contentPadding: EdgeInsets.zero, leading: Icon(icon, color: _pink),
    title: Text(title, textAlign: TextAlign.right, style: const TextStyle(fontSize: 14)),
    subtitle: Text(subtitle, textAlign: TextAlign.right, style: const TextStyle(color: _mutedColor, fontSize: 11)),
    trailing: const Icon(Icons.chevron_left, color: _mutedColor), onTap: action,
  );

  Future<void> _editRoomName() async {
    final controller = TextEditingController(text: _roomName);
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _panel,
        title: const Text('اسم الغرفة'),
        content: TextField(controller: controller,
          textAlign: TextAlign.right, maxLength: 40),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext),
            child: const Text('إلغاء')),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (!mounted || value == null || value.trim().isEmpty) return;
    setState(() => _roomName = value.trim());
  }

  Future<void> _editPasscode() async {
    final controller = TextEditingController(text: _roomPasscode);
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _panel,
        title: const Text('رمز دخول الغرفة'),
        content: TextField(
          controller: controller,
          textAlign: TextAlign.right,
          keyboardType: TextInputType.number,
          obscureText: true,
          decoration: const InputDecoration(hintText: 'أدخل رمز الدخول'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext),
            child: const Text('إلغاء')),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (!mounted || value == null) return;
    setState(() => _roomPasscode = value.trim());
  }

  Future<void> _clearRoomChat() async {
    if (!_isManager) { setState(() => _notice = 'مسح الشات متاح للمالك والأدمن فقط.'); return; }
    try {
      final result = await Supabase.instance.client.rpc('clear_room_chat_history',
        params: {'p_room_id': _liveKitRoomId});
      if (result is Map && result['ok'] != true) throw Exception('لم يتم تأكيد مسح سجل الشات.');
      if (mounted) setState(() { _chatItems.clear(); _notice = 'تم مسح شات الغرفة.'; });
    } catch (e) { if (mounted) setState(() => _notice = 'تعذر مسح الشات: $e'); }
  }

  Future<void> _showScoreboard() async {
    try {
      final result = await Supabase.instance.client.rpc('get_room_gift_leaderboard',
        params: {'p_room_id': _liveKitRoomId});
      final rows = (result as List? ?? []).whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e)).toList();
      if (!mounted) return;
      await showModalBottomSheet<void>(
        context: context, backgroundColor: _panel, showDragHandle: true,
        builder: (context) => SafeArea(
          child: rows.isEmpty
            ? const Padding(padding: EdgeInsets.all(24), child: Text('لا توجد هدايا مسجلة حتى الآن.', textAlign: TextAlign.center))
            : ListView.builder(
                shrinkWrap: true, itemCount: rows.length,
                itemBuilder: (_, i) => ListTile(
                  leading: CircleAvatar(child: Text('${i + 1}')),
                  title: Text('${rows[i]['display_name'] ?? 'عضو'}'),
                  trailing: Text('${rows[i]['total_received'] ?? 0}'),
                ),
              ),
        ),
      );
    } catch (e) { if (mounted) setState(() => _notice = 'تعذر تحميل الترتيب: $e'); }
  }

  Future<void> _showKickRecords() async {
    try {
      final data = await _invokeMic('list_kick_records');
      final rows = (data['records'] as List? ?? [])
          .whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      if (!mounted) return;
      await showModalBottomSheet<void>(
        context: context, backgroundColor: _panel, showDragHandle: true,
        builder: (context) => SafeArea(
          child: rows.isEmpty
              ? const Padding(padding: EdgeInsets.all(24), child: Text('لا توجد سجلات طرد.', textAlign: TextAlign.center))
              : ListView.builder(
                  shrinkWrap: true, itemCount: rows.length,
                  itemBuilder: (_, i) => ListTile(
                    title: Text('${rows[i]['kicked_name'] ?? 'عضو'}'),
                    subtitle: Text('بواسطة: ${rows[i]['kicker_name'] ?? 'الإدارة'}'),
                  ),
                ),
        ),
      );
    } catch (e) {
      if (mounted) setState(() => _notice = 'سجلات الطرد للمالك والأدمن فقط: $e');
    }
  }

  void _openSeat(int seat) {
    final name = _seatNames[seat];
    showModalBottomSheet<void>(
      context: context, backgroundColor: _panel, showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(name == null ? 'المايك رقم $seat • فارغ' : 'المايك رقم $seat • $name',
              textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 14),
            if (name == null)
              _sheetAction(Icons.mic, 'اطلب المايك', () { Navigator.pop(sheetContext); _requestMicSeat(seat); })
            else ...[
              _sheetAction(Icons.person, 'عرض العضو', () { Navigator.pop(sheetContext); setState(() => _notice = 'العضو: $name'); }),
              if (_isManager)
                _sheetAction(Icons.volume_off, 'كتم المقعد', () async {
                  Navigator.pop(sheetContext);
                  final id = _seatIds[seat];
                  try {
                    await _invokeMic('set_seat_mute', {'seatNumber': seat, 'muted': true,
                      if (id != null) 'targetIdentity': id});
                    if (mounted) setState(() => _notice = 'تم كتم المقعد $seat.');
                  } catch (e) { if (mounted) setState(() => _notice = 'تعذر كتم المقعد: $e'); }
                }),
              if (_isManager)
                _sheetAction(Icons.lock_open, 'فتح المقعد للمايك', () async {
                  Navigator.pop(sheetContext);
                  try {
                    await _invokeMic('set_seat_override', {'seatNumber': seat, 'open': true});
                    if (mounted) setState(() => _notice = 'تم فتح المقعد $seat.');
                  } catch (e) { if (mounted) setState(() => _notice = 'تعذر فتح المقعد: $e'); }
                }),
              if (_isOwner)
                _sheetAction(Icons.admin_panel_settings, 'تعيين / إزالة أدمن', () async {
                  Navigator.pop(sheetContext);
                  final id = _seatIds[seat];
                  if (id == null) return;
                  try {
                    final admins = await _invokeMic('get_admins');
                    final isAdmin = (admins['admins'] as List? ?? []).contains(id);
                    await _invokeMic('set_admin', {'targetIdentity': id, 'enabled': !isAdmin});
                    if (mounted) setState(() => _notice = isAdmin ? 'تمت إزالة صلاحية الأدمن.' : 'تم تعيين العضو أدمن.');
                  } catch (e) { if (mounted) setState(() => _notice = 'تعذر تعديل الأدمن: $e'); }
                }),
              if (_isOwner)
                _sheetAction(Icons.block, 'حظر العضو نهائياً', () async {
                  Navigator.pop(sheetContext);
                  final id = _seatIds[seat];
                  if (id == null) return;
                  try {
                    await _invokeMic('ban_member', {'targetIdentity': id, 'durationMinutes': 0});
                    if (mounted) setState(() => _notice = 'تم حظر العضو بواسطة المالك.');
                    await _refreshRoomState();
                  } catch (e) { if (mounted) setState(() => _notice = 'الحظر للمالك فقط: $e'); }
                }),
            ],
            _sheetAction(Icons.close, 'إغلاق', () => Navigator.pop(sheetContext)),
          ]),
        ),
      ),
    );
  }

  Widget _sheetAction(IconData icon, String label, VoidCallback onTap) => ListTile(
        leading: Icon(icon, color: _purple),
        title: Text(label),
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      );

  void _showLeaveDialog() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _panel,
        title: const Text('مغادرة الغرفة؟', textAlign: TextAlign.right),
        content: const Text('هل تريد مغادرة الغرفة الحالية؟', textAlign: TextAlign.right),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('رجوع')),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              setState(() {
                if (_mySeat != null) _occupied.remove(_mySeat);
                _mySeat = null;
                _notice = 'غادرت المايك';
              });
            },
            child: const Text('مغادرة'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              _header(),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                  child: Column(
                    children: [
                      _roomInfo(),
                      const SizedBox(height: 14),
                      _seatGrid(),
                      const SizedBox(height: 12),
                      _chatPreview(),
                      if (_showGifts) _giftPanel(),
                    ],
                  ),
                ),
              ),
              _bottomBar(),
            ],
          ),
        ),
      );

  Widget _header() => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: const BoxDecoration(
          gradient: LinearGradient(colors: [Color(0xFF39205C), Color(0xFF1C1230)]),
          border: Border(bottom: BorderSide(color: Color(0xFF573B79))),
        ),
        child: Row(
          children: [
            const CircleAvatar(radius: 19, backgroundColor: _purple,
                child: Icon(Icons.nightlife, color: Colors.white)),
            const SizedBox(width: 10),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('SeMo Chat  •  DS',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  SizedBox(height: 2),
                  Text('غرفة صوتية عالمية', style: TextStyle(color: _mutedColor, fontSize: 11)),
                ],
              ),
            ),
            IconButton(
              tooltip: 'مشاركة',
              onPressed: () => setState(() => _notice = 'مشاركة الغرفة قريباً'),
              icon: const Icon(Icons.share_outlined),
            ),
            IconButton(
              tooltip: 'أدوات الغرفة',
              onPressed: _openRoomTools,
              icon: const Icon(Icons.grid_view_rounded),
            ),
            IconButton(
              tooltip: 'إعدادات',
              onPressed: _openSettings,
              icon: const Icon(Icons.settings_outlined),
            ),
            IconButton(
              tooltip: 'مغادرة',
              onPressed: _showLeaveDialog,
              icon: const Icon(Icons.close_rounded, color: Colors.white),
            ),
          ],
        ),
      );

  Widget _roomInfo() => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF493263)),
        ),
        child: Row(
          children: [
            const Icon(Icons.meeting_room_outlined, color: _pink, size: 19),
            const SizedBox(width: 8),
            Expanded(
              child: Text(_roomName, style: TextStyle(fontWeight: FontWeight.w700)),
            ),
            if (_roomLocked) ...[
              const Icon(Icons.lock, color: _pink, size: 15),
              const SizedBox(width: 5),
            ],
            const Icon(Icons.people_alt_outlined, color: _mutedColor, size: 17),
            const SizedBox(width: 5),
            Text(_connecting ? 'اتصال...' : (_liveKitConnected ? 'متصل • $_memberCount عضو • ${_occupied.length}/$_seatCount مايك' : 'غير متصل'), style: const TextStyle(color: _mutedColor, fontSize: 10)),
          ],
        ),
      );

  Widget _seatGrid() => Container(
        padding: const EdgeInsets.fromLTRB(8, 14, 8, 12),
        decoration: BoxDecoration(
          color: [const Color(0x661B112D), const Color(0x66301A48), const Color(0x6620183D)][_backgroundChoice],
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0x334F3470)),
        ),
        child: GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _seatCount,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 5,
            mainAxisSpacing: 10,
            crossAxisSpacing: 5,
            childAspectRatio: .76,
          ),
          itemBuilder: (context, index) {
            final seat = index + 1;
            final occupied = _occupied.contains(seat);
            final mine = _mySeat == seat;
            return InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _openSeat(seat),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 49,
                    height: 49,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: occupied
                          ? const LinearGradient(colors: [Color(0xFF9C5CEB), Color(0xFF4B2C79)])
                          : null,
                      color: occupied ? null : const Color(0xFF2A2039),
                      border: Border.all(
                        color: mine ? const Color(0xFFFFD36A)
                            : (occupied ? _pink : const Color(0xFF65517C)),
                        width: mine ? 2.5 : 1.2,
                      ),
                      boxShadow: occupied
                          ? [BoxShadow(color: _purple.withOpacity(.22), blurRadius: 10)]
                          : null,
                    ),
                    child: Icon(
                      occupied ? (mine && _muted ? Icons.mic_off : Icons.person)
                          : (_roomLocked ? Icons.lock : Icons.add),
                      color: occupied ? Colors.white : _mutedColor,
                      size: 23,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    occupied ? (_seatNames[seat] ?? (mine ? 'أنت' : 'عضو $seat')) : 'فارغ',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 9,
                        color: occupied ? Colors.white : _mutedColor,
                        fontWeight: mine ? FontWeight.bold : FontWeight.normal),
                  ),
                  Text('#$seat', style: const TextStyle(fontSize: 9, color: Color(0xFF9B87B5))),
                ],
              ),
            );
          },
        ),
      );

  Widget _chatPreview() => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(15)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            const Icon(Icons.chat_bubble_outline, color: _pink, size: 18),
            const SizedBox(width: 8),
            const Expanded(child: Text('شات الغرفة', style: TextStyle(fontWeight: FontWeight.bold))),
            Text('${_chatItems.length} رسالة', style: const TextStyle(color: _mutedColor, fontSize: 10)),
          ]),
          const SizedBox(height: 8),
          if (_chatItems.isEmpty)
            const Text('ابدأ المحادثة مع الموجودين في الغرفة 💜',
              textAlign: TextAlign.right, style: TextStyle(color: _mutedColor, fontSize: 11))
          else
            ..._chatItems.reversed.take(3).toList().reversed.map((item) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Text('${item['actor_name'] ?? 'عضو'}: ${item['message'] ?? ''}',
                textAlign: TextAlign.right, maxLines: 2, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, color: _mutedColor)),
            )),
          const SizedBox(height: 8),
          Row(children: [
            IconButton(onPressed: _sendRoomMessage, icon: const Icon(Icons.send_rounded, color: _pink)),
            Expanded(child: TextField(
              controller: _chatController, textAlign: TextAlign.right, maxLength: 180,
              decoration: const InputDecoration(counterText: '', hintText: 'اكتب رسالة للغرفة...',
                isDense: true, border: OutlineInputBorder()),
              onSubmitted: (_) => _sendRoomMessage(),
            )),
          ]),
          if (_notice.isNotEmpty)
            Padding(padding: const EdgeInsets.only(top: 5),
              child: Text(_notice, textAlign: TextAlign.right,
                style: const TextStyle(color: _mutedColor, fontSize: 10))),
        ]),
      );

  Widget _giftPanel() => Container(
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: _panel2, borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _purple.withOpacity(.5)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Row(children: [
            const Expanded(child: Text('إرسال هدية', style: TextStyle(fontWeight: FontWeight.bold))),
            Text('$_xcoins Xcoins • $_diamonds Diamonds',
              style: const TextStyle(color: _mutedColor, fontSize: 10)),
          ]),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: _giftRecipientId, isExpanded: true,
            decoration: const InputDecoration(labelText: 'اختار العضو المستلم',
              border: OutlineInputBorder(), isDense: true),
            items: _members.where((m) => m['id'] != _myIdentity).map((m) =>
              DropdownMenuItem<String>(value: m['id'].toString(),
                child: Text(m['name'].toString(), overflow: TextOverflow.ellipsis))).toList(),
            onChanged: (value) => setState(() => _giftRecipientId = value),
          ),
          const SizedBox(height: 10),
          Wrap(alignment: WrapAlignment.spaceAround, spacing: 12, runSpacing: 10, children: [
            _giftButton('🌹', 'Rose', 10), _giftButton('❤️', 'Heart', 20),
            _giftButton('👑', 'Crown', 50), _giftButton('⭐', 'Star', 100),
          ]),
        ]),
      );

  Widget _giftButton(String icon, String name, int price) => InkWell(
        onTap: _members.where((m) => m['id'] != _myIdentity).isEmpty
            ? null : () => _sendRoomGift(name),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 62, padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _purple.withOpacity(.35))),
          child: Column(children: [
            Text(icon, style: const TextStyle(fontSize: 23)),
            Text(name, style: const TextStyle(fontSize: 10)),
            Text('$price X', style: const TextStyle(fontSize: 9, color: _mutedColor)),
          ]),
        ),
      );

  Widget _bottomBar() => Container(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
        decoration: const BoxDecoration(
          color: Color(0xFF1B122B),
          border: Border(top: BorderSide(color: Color(0xFF493263))),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _bottomAction(Icons.mic, _muted ? 'فتح' : 'كتم', _toggleMicrophone),
            _bottomAction(Icons.card_giftcard, 'الهدايا',
                () => setState(() => _showGifts = !_showGifts)),
            _bottomAction(Icons.mail_outline, 'رسائل', _loadRoomChat),
            _bottomAction(Icons.account_balance_wallet_outlined, 'المحفظة', _loadWallet),
            _bottomAction(Icons.more_horiz, 'أدوات الغرفة', _openRoomTools),
          ],
        ),
      );

  Widget _bottomAction(IconData icon, String label, VoidCallback onTap) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: _purple, size: 22),
              const SizedBox(height: 3),
              Text(label, style: const TextStyle(fontSize: 10, color: _mutedColor)),
            ],
          ),
        ),
      );
}

class _Gift extends StatelessWidget {
  const _Gift({required this.icon, required this.label, required this.price});
  final String icon;
  final String label;
  final String price;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Text(icon, style: const TextStyle(fontSize: 25)),
          Text(label, style: const TextStyle(fontSize: 10)),
          Text(price, style: const TextStyle(fontSize: 9, color: _mutedColor)),
        ],
      );
}
).hasMatch(entered)) throw Exception('كلمة المرور لازم تكون 3 أرقام بالضبط.');
        roomPassword = entered;
      }
      final tokenResult = await client.functions.invoke('livekit-token',
          body: {'roomName': _liveKitRoomId, 'roomPassword': roomPassword});
      final data = tokenResult.data;
      if (data is! Map || data['serverUrl'] == null || data['participantToken'] == null) {
        throw Exception('سيرفر LiveKit لم يرجع بيانات اتصال صالحة.');
      }
      final room = Room();
      await room.connect(
        data['serverUrl'] as String,
        data['participantToken'] as String,
        roomOptions: const RoomOptions(adaptiveStream: true, dynacast: true),
      );
      if (!mounted) { await room.disconnect(); return; }
      final user = client.auth.currentUser;
      final profile = user == null ? null : await client.from('semsema_public_profiles')
          .select('display_name').eq('id', user.id).maybeSingle();
      setState(() {
        _liveKitRoom = room;
        _liveKitConnected = true;
        _myIdentity = user?.id;
        _isOwner = roomRow['owner_id'] == user?.id;
        _isManager = data['isManager'] == true;
        _micOpenForAll = data['micOpenForAll'] == true;
        _microphoneAllowed = data['microphoneAllowed'] == true;
        _seatCount = (roomRow['mic_seat_count'] as num?)?.toInt() ?? _seatCount;
        _myDisplayName = (profile?['display_name'] as String?)?.trim().isNotEmpty == true
            ? (profile!['display_name'] as String).trim() : 'عضو';
        _connecting = false;
        _roomName = (roomRow['title'] as String?) ?? _roomName;
        _notice = 'متصل بالغرفة الحقيقية عبر LiveKit';
      });
      await _loadWallet();
      await _refreshRoomState();
      await _loadRoomChat();
      _roomRefreshTimer?.cancel();
      _roomRefreshTimer = Timer.periodic(const Duration(seconds: 5), (_) {
        _refreshRoomState();
        _loadRoomChat();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() { _connecting = false; _liveKitConnected = false; _notice = 'فشل اتصال الغرفة: $e'; });
    }
  }

  Future<void> _toggleMicrophone() async {
    final room = _liveKitRoom;
    if (!_liveKitConnected || room == null) {
      setState(() => _notice = 'الغرفة غير متصلة بالصوت حالياً.');
      return;
    }
    if (!_microphoneAllowed) {
      setState(() => _notice = 'المايك غير مسموح لحسابك حتى يوافق المالك أو يفتح المايكات.');
      return;
    }
    try {
      final enabled = _muted;
      await room.localParticipant?.setMicrophoneEnabled(enabled);
      if (mounted) setState(() { _muted = !enabled; _notice = enabled ? 'الميكروفون مفتوح 🎙️' : 'تم كتم الميكروفون'; });
    } catch (e) {
      if (mounted) setState(() => _notice = 'تعذر تشغيل المايك: $e');
    }
  }

  @override
  void initState() {
    super.initState();
    _connectLiveKit();
  }

  @override
  void dispose() {
    _roomRefreshTimer?.cancel();
    _chatController.dispose();
    _liveKitRoom?.disconnect();
    super.dispose();
  }

  Future<void> _editWelcomeMessage() async {
    final controller = TextEditingController(text: _notice);
    final value = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _panel,
      showDragHandle: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(
          18, 8, 18, MediaQuery.of(sheetContext).viewInsets.bottom + 22,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('رسالة ترحيب الغرفة', textAlign: TextAlign.center,
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 14),
            TextField(controller: controller, maxLines: 3, minLines: 2,
              textAlign: TextAlign.right,
              decoration: const InputDecoration(
                hintText: 'اكتب رسالة الترحيب', filled: true,
                border: OutlineInputBorder(),
              )),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: () => Navigator.pop(sheetContext, controller.text),
              child: const Text('حفظ الرسالة'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (!mounted || value == null) return;
    setState(() => _notice = value.trim().isEmpty
        ? 'أهلاً بيكم في غرفة SeMo Chat ❤️' : value.trim());
  }

  Future<void> _openSeatMode() async {
    final count = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: _panel,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(14),
              child: Text('عدد المايكات',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            ),
            for (final option in [10, 15, 20, 25, 30])
              ListTile(
                title: Text('$option مايك'),
                trailing: _seatCount == option
                    ? const Icon(Icons.check, color: _pink) : null,
                onTap: () => Navigator.pop(sheetContext, option),
              ),
          ],
        ),
      ),
    );
    if (!mounted || count == null) return;
    try {
      await _invokeMic('set_mic_seat_count', {'micSeatCount': count});
      setState(() {
        _seatCount = count;
        _occupied.removeWhere((seat) => seat > count);
        _seatNames.removeWhere((seat, _) => seat > count);
        if (_mySeat != null && _mySeat! > count) _mySeat = null;
        _notice = 'تم حفظ عدد المايكات: $count';
      });
    } catch (e) {
      if (mounted) setState(() => _notice = 'تغيير عدد المايكات للمالك فقط: $e');
    }
  }

  void _openRoomTools() {
    final tools = <Map<String, Object>>[
      {'icon': Icons.sports_martial_arts, 'name': 'PK'},
      {'icon': Icons.card_giftcard, 'name': 'Red Envelope'},
      {'icon': Icons.sports_esports, 'name': 'Game Center'},
      {'icon': Icons.cleaning_services, 'name': 'Clean Text'},
      {'icon': Icons.music_note, 'name': 'Music'},
      {'icon': Icons.graphic_eq, 'name': 'Voice Effect'},
      {'icon': Icons.lock_outline, 'name': 'Lock Room'},
      {'icon': Icons.mic, 'name': 'Mic Mode'},
      {'icon': Icons.wallpaper, 'name': 'Background'},
      {'icon': Icons.history, 'name': 'Kick Record'},
      {'icon': Icons.auto_awesome, 'name': 'Visual Effect'},
      {'icon': Icons.share, 'name': 'Share'},
      {'icon': Icons.volume_up, 'name': _soundEnabled ? 'Sound On' : 'Sound Off'},
      {'icon': Icons.emoji_events, 'name': 'Scoreboard'},
      {'icon': Icons.notifications_active, 'name': 'Notifications'},
      {'icon': Icons.how_to_reg, 'name': 'Mic Requests'},
      {'icon': Icons.mic_external_on, 'name': 'Open/Close Mics'},
    ];
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _panel,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('🧰 أدوات الغرفة',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Flexible(
                child: GridView.builder(
                  shrinkWrap: true,
                  itemCount: tools.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3, mainAxisSpacing: 8,
                    crossAxisSpacing: 8, childAspectRatio: 1.18),
                  itemBuilder: (context, index) {
                    final item = tools[index];
                    return InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        final name = item['name'] as String;
                        Navigator.pop(sheetContext);
                        if (name == 'Mic Mode') {
                          _openSeatMode();
                        } else if (name == 'Background') {
                          setState(() => _backgroundChoice = (_backgroundChoice + 1) % 3);
                          setState(() => _notice = 'تم تغيير خلفية الغرفة (محلياً)');
                        } else if (name == 'Visual Effect') {
                          _openVisualEffects();
                        } else if (name == 'Music') {
                          _showFeature(name, 'لوحة الموسيقى التجريبية');
                        } else if (name == 'Game Center') {
                          _showFeature(name, 'مركز الألعاب التجريبي');
                        } else if (name == 'Red Envelope') {
                          _showFeature(name, 'إعدادات إرسال الظرف التجريبية');
                        } else if (name == 'Voice Effect') {
                          _showFeature(name, 'مؤثرات الصوت التجريبية');
                        } else if (name == 'Share') {
                          _showFeature(name, 'مشاركة رابط الغرفة غير مربوطة بعد');
                        } else if (name == 'Sound On' || name == 'Sound Off') {
                          setState(() {
                            _soundEnabled = !_soundEnabled;
                            _notice = _soundEnabled
                                ? 'تم تشغيل الصوت على هذا الجهاز'
                                : 'تم كتم الصوت على هذا الجهاز';
                          });
                        } else if (name == 'Lock Room') {
                          _setRoomLock();
                        } else if (name == 'Mic Requests') {
                          _showMicRequests();
                        } else if (name == 'Open/Close Mics') {
                          _toggleAllMics();
                        } else if (name == 'Clean Text') {
                          setState(() => _notice = 'أهلاً بيكم في غرفة SeMo Chat ❤️');
                        } else if (name == 'Kick Record') {
                          _showKickRecords();
                        } else if (name == 'Scoreboard' || name == 'PK' || name == 'Notifications') {
                          _showFeature(name, 'الربط الكامل لهذه الأداة ضمن دفعة الترتيب والألعاب.');
                        }
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: _panel2,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFF493263))),
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(item['icon'] as IconData, color: _pink, size: 25),
                            const SizedBox(height: 6),
                            Text(item['name'] as String, textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 10)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openVisualEffects() {
    showModalBottomSheet<void>(
      context: context, backgroundColor: _panel, showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Padding(padding: EdgeInsets.all(14),
            child: Text('✨ التحكم في المؤثرات',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold))),
          SwitchListTile(
            value: _showEntranceEffects,
            title: const Text('مؤثرات الدخول'),
            subtitle: const Text('إخفاء مؤثرات دخول الأعضاء على جهازك'),
            onChanged: (v) => setState(() => _showEntranceEffects = v)),
          SwitchListTile(
            value: _showGiftEffects,
            title: const Text('مؤثرات الهدايا'),
            subtitle: const Text('إخفاء مؤثرات الهدايا على جهازك'),
            onChanged: (v) => setState(() => _showGiftEffects = v)),
          const SizedBox(height: 12),
        ]),
      ),
    );
  }

  void _showFeature(String name, String message) {
    setState(() => _notice = '$name: $message');
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _panel,
        title: Text(name, textAlign: TextAlign.right),
        content: Text(message, textAlign: TextAlign.right),
        actions: [TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('تمام'))],
      ),
    );
  }

  void _openSettings() {
    showModalBottomSheet<void>(
      context: context, isScrollControlled: true, backgroundColor: _panel,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('إعدادات الغرفة', textAlign: TextAlign.center,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          Center(child: CircleAvatar(radius: 43, backgroundColor: _panel2,
            child: const Icon(Icons.camera_alt_outlined, color: _pink, size: 30))),
          const SizedBox(height: 8),
          const Text('صورة الغرفة (قريباً)', textAlign: TextAlign.center,
            style: TextStyle(color: _mutedColor, fontSize: 11)),
          const SizedBox(height: 12),
          _settingsTile(Icons.edit, 'اسم الغرفة', _roomName, () => _editRoomName()),
          _settingsTile(Icons.waving_hand_outlined, 'رسالة الترحيب', 'تعديل رسالة الترحيب', _editWelcomeMessage),
          _settingsTile(Icons.lock_outline, 'رمز دخول الغرفة', _roomPasscode.isEmpty ? 'غير مفعّل' : '••••••', _editPasscode),
          _settingsTile(Icons.mic, 'وضع المايكات', '$_seatCount مايك', _openSeatMode),
          _settingsTile(Icons.block, 'قائمة المحظورين', 'عرض القائمة (تجريبي)', () {
            Navigator.pop(sheetContext);
            setState(() => _notice = 'قائمة المحظورين: لا يوجد أعضاء محظورون في التجربة');
          }),
          _settingsTile(Icons.close, 'إغلاق الغرفة', 'إنهاء الغرفة الحالية', () {
            Navigator.pop(sheetContext);
            _showLeaveDialog();
          }),
          _settingsTile(Icons.wallpaper_outlined, 'تغيير الخلفية', 'اختيار مظهر الغرفة', () {
            setState(() => _backgroundChoice = (_backgroundChoice + 1) % 3);
            Navigator.pop(sheetContext);
            setState(() => _notice = 'تم تغيير مظهر خلفية الغرفة');
          }),
        ]),
      )),
    );
  }

  Widget _settingsTile(IconData icon, String title, String subtitle, VoidCallback action) => ListTile(
    contentPadding: EdgeInsets.zero, leading: Icon(icon, color: _pink),
    title: Text(title, textAlign: TextAlign.right, style: const TextStyle(fontSize: 14)),
    subtitle: Text(subtitle, textAlign: TextAlign.right, style: const TextStyle(color: _mutedColor, fontSize: 11)),
    trailing: const Icon(Icons.chevron_left, color: _mutedColor), onTap: action,
  );

  Future<void> _editRoomName() async {
    final controller = TextEditingController(text: _roomName);
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _panel,
        title: const Text('اسم الغرفة'),
        content: TextField(controller: controller,
          textAlign: TextAlign.right, maxLength: 40),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext),
            child: const Text('إلغاء')),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (!mounted || value == null || value.trim().isEmpty) return;
    setState(() => _roomName = value.trim());
  }

  Future<void> _editPasscode() async {
    final controller = TextEditingController(text: _roomPasscode);
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _panel,
        title: const Text('رمز دخول الغرفة'),
        content: TextField(
          controller: controller,
          textAlign: TextAlign.right,
          keyboardType: TextInputType.number,
          obscureText: true,
          decoration: const InputDecoration(hintText: 'أدخل رمز الدخول'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext),
            child: const Text('إلغاء')),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (!mounted || value == null) return;
    setState(() => _roomPasscode = value.trim());
  }

  Future<void> _showKickRecords() async {
    try {
      final data = await _invokeMic('list_kick_records');
      final rows = (data['records'] as List? ?? [])
          .whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      if (!mounted) return;
      await showModalBottomSheet<void>(
        context: context, backgroundColor: _panel, showDragHandle: true,
        builder: (context) => SafeArea(
          child: rows.isEmpty
              ? const Padding(padding: EdgeInsets.all(24), child: Text('لا توجد سجلات طرد.', textAlign: TextAlign.center))
              : ListView.builder(
                  shrinkWrap: true, itemCount: rows.length,
                  itemBuilder: (_, i) => ListTile(
                    title: Text('${rows[i]['kicked_name'] ?? 'عضو'}'),
                    subtitle: Text('بواسطة: ${rows[i]['kicker_name'] ?? 'الإدارة'}'),
                  ),
                ),
        ),
      );
    } catch (e) {
      if (mounted) setState(() => _notice = 'سجلات الطرد للمالك والأدمن فقط: $e');
    }
  }

  void _openSeat(int seat) {
    final name = _seatNames[seat];
    showModalBottomSheet<void>(
      context: context, backgroundColor: _panel, showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(name == null ? 'المايك رقم $seat • فارغ' : 'المايك رقم $seat • $name',
              textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 14),
            if (name == null)
              _sheetAction(Icons.mic, 'اطلب المايك', () { Navigator.pop(sheetContext); _requestMicSeat(seat); })
            else
              _sheetAction(Icons.person, 'عرض العضو', () { Navigator.pop(sheetContext); setState(() => _notice = 'العضو: $name'); }),
            _sheetAction(Icons.close, 'إغلاق', () => Navigator.pop(sheetContext)),
          ]),
        ),
      ),
    );
  }

  Widget _sheetAction(IconData icon, String label, VoidCallback onTap) => ListTile(
        leading: Icon(icon, color: _purple),
        title: Text(label),
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      );

  void _showLeaveDialog() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _panel,
        title: const Text('مغادرة الغرفة؟', textAlign: TextAlign.right),
        content: const Text('هل تريد مغادرة الغرفة الحالية؟', textAlign: TextAlign.right),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('رجوع')),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              setState(() {
                if (_mySeat != null) _occupied.remove(_mySeat);
                _mySeat = null;
                _notice = 'غادرت المايك';
              });
            },
            child: const Text('مغادرة'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              _header(),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                  child: Column(
                    children: [
                      _roomInfo(),
                      const SizedBox(height: 14),
                      _seatGrid(),
                      const SizedBox(height: 12),
                      _chatPreview(),
                      if (_showGifts) _giftPanel(),
                    ],
                  ),
                ),
              ),
              _bottomBar(),
            ],
          ),
        ),
      );

  Widget _header() => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: const BoxDecoration(
          gradient: LinearGradient(colors: [Color(0xFF39205C), Color(0xFF1C1230)]),
          border: Border(bottom: BorderSide(color: Color(0xFF573B79))),
        ),
        child: Row(
          children: [
            const CircleAvatar(radius: 19, backgroundColor: _purple,
                child: Icon(Icons.nightlife, color: Colors.white)),
            const SizedBox(width: 10),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('SeMo Chat  •  DS',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  SizedBox(height: 2),
                  Text('غرفة صوتية عالمية', style: TextStyle(color: _mutedColor, fontSize: 11)),
                ],
              ),
            ),
            IconButton(
              tooltip: 'مشاركة',
              onPressed: () => setState(() => _notice = 'مشاركة الغرفة قريباً'),
              icon: const Icon(Icons.share_outlined),
            ),
            IconButton(
              tooltip: 'أدوات الغرفة',
              onPressed: _openRoomTools,
              icon: const Icon(Icons.grid_view_rounded),
            ),
            IconButton(
              tooltip: 'إعدادات',
              onPressed: _openSettings,
              icon: const Icon(Icons.settings_outlined),
            ),
            IconButton(
              tooltip: 'مغادرة',
              onPressed: _showLeaveDialog,
              icon: const Icon(Icons.close_rounded, color: Colors.white),
            ),
          ],
        ),
      );

  Widget _roomInfo() => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF493263)),
        ),
        child: Row(
          children: [
            const Icon(Icons.meeting_room_outlined, color: _pink, size: 19),
            const SizedBox(width: 8),
            Expanded(
              child: Text(_roomName, style: TextStyle(fontWeight: FontWeight.w700)),
            ),
            if (_roomLocked) ...[
              const Icon(Icons.lock, color: _pink, size: 15),
              const SizedBox(width: 5),
            ],
            const Icon(Icons.people_alt_outlined, color: _mutedColor, size: 17),
            const SizedBox(width: 5),
            Text(_connecting ? 'اتصال...' : (_liveKitConnected ? 'متصل • $_memberCount عضو • ${_occupied.length}/$_seatCount مايك' : 'غير متصل'), style: const TextStyle(color: _mutedColor, fontSize: 10)),
          ],
        ),
      );

  Widget _seatGrid() => Container(
        padding: const EdgeInsets.fromLTRB(8, 14, 8, 12),
        decoration: BoxDecoration(
          color: [const Color(0x661B112D), const Color(0x66301A48), const Color(0x6620183D)][_backgroundChoice],
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0x334F3470)),
        ),
        child: GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _seatCount,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 5,
            mainAxisSpacing: 10,
            crossAxisSpacing: 5,
            childAspectRatio: .76,
          ),
          itemBuilder: (context, index) {
            final seat = index + 1;
            final occupied = _occupied.contains(seat);
            final mine = _mySeat == seat;
            return InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _openSeat(seat),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 49,
                    height: 49,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: occupied
                          ? const LinearGradient(colors: [Color(0xFF9C5CEB), Color(0xFF4B2C79)])
                          : null,
                      color: occupied ? null : const Color(0xFF2A2039),
                      border: Border.all(
                        color: mine ? const Color(0xFFFFD36A)
                            : (occupied ? _pink : const Color(0xFF65517C)),
                        width: mine ? 2.5 : 1.2,
                      ),
                      boxShadow: occupied
                          ? [BoxShadow(color: _purple.withOpacity(.22), blurRadius: 10)]
                          : null,
                    ),
                    child: Icon(
                      occupied ? (mine && _muted ? Icons.mic_off : Icons.person)
                          : (_roomLocked ? Icons.lock : Icons.add),
                      color: occupied ? Colors.white : _mutedColor,
                      size: 23,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    occupied ? (_seatNames[seat] ?? (mine ? 'أنت' : 'عضو $seat')) : 'فارغ',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 9,
                        color: occupied ? Colors.white : _mutedColor,
                        fontWeight: mine ? FontWeight.bold : FontWeight.normal),
                  ),
                  Text('#$seat', style: const TextStyle(fontSize: 9, color: Color(0xFF9B87B5))),
                ],
              ),
            );
          },
        ),
      );

  Widget _chatPreview() => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(15)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            const Icon(Icons.chat_bubble_outline, color: _pink, size: 18),
            const SizedBox(width: 8),
            const Expanded(child: Text('شات الغرفة', style: TextStyle(fontWeight: FontWeight.bold))),
            Text('${_chatItems.length} رسالة', style: const TextStyle(color: _mutedColor, fontSize: 10)),
          ]),
          const SizedBox(height: 8),
          if (_chatItems.isEmpty)
            const Text('ابدأ المحادثة مع الموجودين في الغرفة 💜',
              textAlign: TextAlign.right, style: TextStyle(color: _mutedColor, fontSize: 11))
          else
            ..._chatItems.reversed.take(3).toList().reversed.map((item) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Text('${item['actor_name'] ?? 'عضو'}: ${item['message'] ?? ''}',
                textAlign: TextAlign.right, maxLines: 2, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, color: _mutedColor)),
            )),
          const SizedBox(height: 8),
          Row(children: [
            IconButton(onPressed: _sendRoomMessage, icon: const Icon(Icons.send_rounded, color: _pink)),
            Expanded(child: TextField(
              controller: _chatController, textAlign: TextAlign.right, maxLength: 180,
              decoration: const InputDecoration(counterText: '', hintText: 'اكتب رسالة للغرفة...',
                isDense: true, border: OutlineInputBorder()),
              onSubmitted: (_) => _sendRoomMessage(),
            )),
          ]),
          if (_notice.isNotEmpty)
            Padding(padding: const EdgeInsets.only(top: 5),
              child: Text(_notice, textAlign: TextAlign.right,
                style: const TextStyle(color: _mutedColor, fontSize: 10))),
        ]),
      );

  Widget _giftPanel() => Container(
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: _panel2, borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _purple.withOpacity(.5)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Row(children: [
            const Expanded(child: Text('إرسال هدية', style: TextStyle(fontWeight: FontWeight.bold))),
            Text('$_xcoins Xcoins • $_diamonds Diamonds',
              style: const TextStyle(color: _mutedColor, fontSize: 10)),
          ]),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: _giftRecipientId, isExpanded: true,
            decoration: const InputDecoration(labelText: 'اختار العضو المستلم',
              border: OutlineInputBorder(), isDense: true),
            items: _members.where((m) => m['id'] != _myIdentity).map((m) =>
              DropdownMenuItem<String>(value: m['id'].toString(),
                child: Text(m['name'].toString(), overflow: TextOverflow.ellipsis))).toList(),
            onChanged: (value) => setState(() => _giftRecipientId = value),
          ),
          const SizedBox(height: 10),
          Wrap(alignment: WrapAlignment.spaceAround, spacing: 12, runSpacing: 10, children: [
            _giftButton('🌹', 'Rose', 10), _giftButton('❤️', 'Heart', 20),
            _giftButton('👑', 'Crown', 50), _giftButton('⭐', 'Star', 100),
          ]),
        ]),
      );

  Widget _giftButton(String icon, String name, int price) => InkWell(
        onTap: _members.where((m) => m['id'] != _myIdentity).isEmpty
            ? null : () => _sendRoomGift(name),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 62, padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _purple.withOpacity(.35))),
          child: Column(children: [
            Text(icon, style: const TextStyle(fontSize: 23)),
            Text(name, style: const TextStyle(fontSize: 10)),
            Text('$price X', style: const TextStyle(fontSize: 9, color: _mutedColor)),
          ]),
        ),
      );

  Widget _bottomBar() => Container(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
        decoration: const BoxDecoration(
          color: Color(0xFF1B122B),
          border: Border(top: BorderSide(color: Color(0xFF493263))),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _bottomAction(Icons.mic, _muted ? 'فتح' : 'كتم', _toggleMicrophone),
            _bottomAction(Icons.card_giftcard, 'الهدايا',
                () => setState(() => _showGifts = !_showGifts)),
            _bottomAction(Icons.mail_outline, 'رسائل', _loadRoomChat),
            _bottomAction(Icons.account_balance_wallet_outlined, 'المحفظة', _loadWallet),
            _bottomAction(Icons.more_horiz, 'أدوات الغرفة', _openRoomTools),
          ],
        ),
      );

  Widget _bottomAction(IconData icon, String label, VoidCallback onTap) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: _purple, size: 22),
              const SizedBox(height: 3),
              Text(label, style: const TextStyle(fontSize: 10, color: _mutedColor)),
            ],
          ),
        ),
      );
}

class _Gift extends StatelessWidget {
  const _Gift({required this.icon, required this.label, required this.price});
  final String icon;
  final String label;
  final String price;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Text(icon, style: const TextStyle(fontSize: 25)),
          Text(label, style: const TextStyle(fontSize: 10)),
          Text(price, style: const TextStyle(fontSize: 9, color: _mutedColor)),
        ],
      );
}
