import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:livekit_client/livekit_client.dart' hide ConnectionState;

const _supabaseUrl = 'https://phjqluxvybldyfeqekaw.supabase.co';
const _supabaseKey = 'sb_publishable_slWw4keLmF4A3DeoRyyZbA_FD2p0RAK';
const _roomId = 'semsema-lobby';
const _bg = Color(0xFF100B20), _panel = Color(0xFF211638);
const _purple = Color(0xFF9B63FF), _pink = Color(0xFFE45CB5), _muted = Color(0xFFB9A9D0);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: _supabaseUrl, publishableKey: _supabaseKey);
  await LiveKitClient.initialize();
  runApp(const SeMoApp());
}
class SeMoApp extends StatelessWidget {
  const SeMoApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false, title: 'SeMo Chat',
    theme: ThemeData(brightness: Brightness.dark, scaffoldBackgroundColor: _bg,
      colorScheme: ColorScheme.fromSeed(seedColor: _purple, brightness: Brightness.dark), useMaterial3: true),
    home: const AuthGate());
}
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});
  @override
  Widget build(BuildContext context) {
    final client = Supabase.instance.client;
    return StreamBuilder<AuthState>(stream: client.auth.onAuthStateChange, builder: (context, snapshot) {
      if (client.auth.currentSession != null) return const RoomScreen();
      if (snapshot.connectionState == ConnectionState.waiting) return const Scaffold(body: Center(child: CircularProgressIndicator()));
      return const LoginScreen();
    });
  }
}
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}
class _LoginScreenState extends State<LoginScreen> {
  final email = TextEditingController(), password = TextEditingController();
  bool busy = false;
  String? error;
  Future<void> login() async {
    if (email.text.trim().isEmpty || password.text.isEmpty) { setState(() => error = 'اكتب البريد الإلكتروني وكلمة المرور.'); return; }
    setState(() { busy = true; error = null; });
    try {
      await Supabase.instance.client.auth.signInWithPassword(email: email.text.trim(), password: password.text);
    } on AuthException catch (e) { if (mounted) setState(() => error = e.message); }
    catch (e) { if (mounted) setState(() => error = 'تعذر تسجيل الدخول: $e'); }
    finally { if (mounted) setState(() => busy = false); }
  }
  @override
  void dispose() { email.dispose(); password.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Scaffold(body: Center(child: SingleChildScrollView(
    padding: const EdgeInsets.all(24), child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.nightlife, color: _pink, size: 64), const SizedBox(height: 12),
        const Text('SeMo Chat', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
        const SizedBox(height: 22),
        TextField(controller: email, keyboardType: TextInputType.emailAddress, textDirection: TextDirection.ltr,
          decoration: const InputDecoration(labelText: 'البريد الإلكتروني', border: OutlineInputBorder())),
        const SizedBox(height: 12),
        TextField(controller: password, obscureText: true, textDirection: TextDirection.ltr,
          decoration: const InputDecoration(labelText: 'كلمة المرور', border: OutlineInputBorder())),
        if (error != null) Padding(padding: const EdgeInsets.only(top: 12),
          child: Text(error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.redAccent))),
        const SizedBox(height: 18),
        SizedBox(width: double.infinity, child: FilledButton(onPressed: busy ? null : login, child: Text(busy ? 'جاري الدخول...' : 'دخول'))),
      ])))));
}
class RoomScreen extends StatefulWidget {
  const RoomScreen({super.key});
  @override
  State<RoomScreen> createState() => _RoomScreenState();
}
class _RoomScreenState extends State<RoomScreen> {
  Room? room;
  StreamSubscription<RoomEvent>? events;
  bool connecting = true, connected = false, micAllowed = false, micOn = false, micBusy = false, locked = false;
  int seatCount = 20;
  String title = '𝑺𝒆𝑴𝒐 Management', description = 'غرفة صوتية عالمية';
  String? error;
  List<dynamic> get participants {
    final r = room;
    if (r == null) return const [];
    return [if (r.localParticipant != null) r.localParticipant!, ...r.remoteParticipants.values];
  }
  @override
  void initState() { super.initState(); connectRoom(); }
  Future<String?> askPassword() async {
    final c = TextEditingController();
    final result = await showDialog<String>(context: context, barrierDismissible: false, builder: (ctx) => AlertDialog(
      backgroundColor: _panel, title: const Text('الغرفة مقفولة'),
      content: TextField(controller: c, autofocus: true, obscureText: true, decoration: const InputDecoration(labelText: 'كلمة المرور')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(ctx, c.text), child: const Text('دخول')),
      ]));
    c.dispose(); return result;
  }
  Future<void> connectRoom() async {
    try {
      final client = Supabase.instance.client;
      if (client.auth.currentSession == null) throw Exception('سجّل الدخول أولاً.');
      final settings = await client.from('rooms').select('title,description,is_locked,mic_seat_count').eq('room_id', _roomId).maybeSingle();
      if (settings == null) throw Exception('إعدادات الغرفة غير موجودة في Supabase.');
      final isLocked = settings['is_locked'] == true;
      var password = '';
      if (isLocked) {
        final entered = await askPassword();
        if (!mounted) return;
        if (entered == null || entered.isEmpty) throw Exception('تم إلغاء دخول الغرفة.');
        password = entered;
      }
      final response = await client.functions.invoke('livekit-token', body: {'roomName': _roomId, 'roomPassword': password});
      final data = response.data;
      if (data is! Map || data['serverUrl'] == null || data['participantToken'] == null) throw Exception('بيانات اتصال LiveKit غير صالحة.');
      final liveRoom = Room();
      await liveRoom.connect(data['serverUrl'] as String, data['participantToken'] as String,
        roomOptions: const RoomOptions(adaptiveStream: true, dynacast: true));
      if (!mounted) { await liveRoom.disconnect(); return; }
      events = liveRoom.events.listen((_) { if (mounted) setState(() {}); });
      setState(() {
        room = liveRoom; connected = true; connecting = false; micAllowed = data['microphoneAllowed'] == true;
        title = (settings['title'] as String?)?.trim().isNotEmpty == true ? settings['title'] as String : title;
        description = (settings['description'] as String?) ?? description; locked = isLocked;
        final n = settings['mic_seat_count']; seatCount = n is num ? n.toInt().clamp(1, 30).toInt() : 20;
      });
    } catch (e) {
      if (mounted) setState(() { connecting = false; error = e.toString().replaceFirst('Exception: ', ''); });
    }
  }
  Future<void> toggleMic() async {
    if (room == null || !connected || !micAllowed || micBusy) return;
    setState(() => micBusy = true);
    try {
      final next = !micOn; await room!.localParticipant?.setMicrophoneEnabled(next);
      if (mounted) setState(() => micOn = next);
    } catch (e) { if (mounted) setState(() => error = 'تعذر تغيير حالة المايك: $e'); }
    finally { if (mounted) setState(() => micBusy = false); }
  }
  Widget setting(String label, String value) => Padding(padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(children: [Expanded(child: Text(value, textAlign: TextAlign.left)), const SizedBox(width: 10), Text(label, style: const TextStyle(color: _muted))]));
  void showSettings() => showDialog<void>(context: context, builder: (ctx) => AlertDialog(
    backgroundColor: _panel, title: const Text('إعدادات الغرفة من Supabase'),
    content: Column(mainAxisSize: MainAxisSize.min, children: [
      setting('اسم الغرفة', title), setting('الوصف', description), setting('عدد المايكات', '$seatCount'), setting('الحالة', locked ? 'مقفولة' : 'مفتوحة')]),
    actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إغلاق'))]));
  Future<void> leave() async => Supabase.instance.client.auth.signOut();
  Widget seat(int i) {
    final list = participants, p = i < list.length ? list[i] : null;
    final mine = p != null && room?.localParticipant?.identity == p.identity;
    final speaking = p?.isSpeaking == true;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 49, height: 49, decoration: BoxDecoration(shape: BoxShape.circle,
        gradient: p == null ? null : const LinearGradient(colors: [Color(0xFF9C5CEB), Color(0xFF4B2C79)]),
        color: p == null ? const Color(0xFF2A2039) : null,
        border: Border.all(color: speaking ? const Color(0xFF55E6A5) : (mine ? const Color(0xFFFFD36A) : _purple), width: speaking || mine ? 2.4 : 1.2),
        boxShadow: speaking ? [BoxShadow(color: const Color(0xFF55E6A5).withOpacity(.35), blurRadius: 12)] : null),
        child: Icon(p == null ? Icons.mic_off_outlined : (speaking ? Icons.graphic_eq : Icons.person), color: p == null ? _muted : Colors.white, size: 23)),
      const SizedBox(height: 4),
      Text(p == null ? 'فارغ' : (mine ? 'أنت' : (p.name?.toString().isNotEmpty == true ? p.name.toString() : 'عضو')),
        maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 9, color: p == null ? _muted : Colors.white)),
      Text('#' + (i + 1).toString(), style: const TextStyle(fontSize: 9, color: Color(0xFF9B87B5))),
    ]);
  }
  @override
  void dispose() { events?.cancel(); room?.disconnect(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final count = participants.length;
    return Scaffold(
      appBar: AppBar(backgroundColor: _panel, titleSpacing: 12,
        title: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('SeMo Chat  •  DS', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
          Text('غرفة صوتية عالمية', style: TextStyle(fontSize: 11, color: _muted))]),
        actions: [
          IconButton(tooltip: 'إعدادات Supabase', onPressed: showSettings, icon: const Icon(Icons.settings_outlined)),
          IconButton(tooltip: 'مغادرة', onPressed: leave, icon: const Icon(Icons.close_rounded))]),
      body: SafeArea(child: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(12, 12, 12, 8), child: Container(width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(15), border: Border.all(color: const Color(0xFF493263))),
          child: Row(children: [
            const Icon(Icons.meeting_room_outlined, color: _pink), const SizedBox(width: 8),
            Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w700))),
            Icon(locked ? Icons.lock : Icons.lock_open, color: _muted, size: 16), const SizedBox(width: 8),
            Text(connecting ? 'اتصال...' : (connected ? '$count/$seatCount' : 'غير متصل'), style: const TextStyle(color: _muted, fontSize: 10))]))),
        if (error != null) Padding(padding: const EdgeInsets.all(8), child: Text(error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.redAccent))),
        Expanded(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(8, 6, 8, 12),
          child: Container(padding: const EdgeInsets.fromLTRB(8, 14, 8, 12),
            decoration: BoxDecoration(color: const Color(0x661B112D), borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0x334F3470))),
            child: GridView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), itemCount: seatCount,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 5, mainAxisSpacing: 10, crossAxisSpacing: 5, childAspectRatio: .76),
              itemBuilder: (ctx, i) => seat(i))))),
        Container(padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
          decoration: const BoxDecoration(color: _panel, border: Border(top: BorderSide(color: Color(0xFF493263)))),
          child: FilledButton.icon(onPressed: connected && micAllowed && !micBusy ? toggleMic : null,
            style: FilledButton.styleFrom(backgroundColor: micOn ? Colors.redAccent : _purple, padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 13)),
            icon: Icon(micOn ? Icons.mic_off : Icons.mic),
            label: Text(micBusy ? 'انتظر...' : (micOn ? 'كتم المايك' : 'افتح المايك')))),
      ])));
  }
}
