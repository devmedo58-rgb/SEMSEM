import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  Widget build(BuildContext context) => Scaffold(
    body: Stack(children: [
      Positioned.fill(child: DecoratedBox(decoration: const BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [Color(0xFF281343), Color(0xFF100B20), Color(0xFF090711)])))),
      Positioned(top: -95, left: -55, child: Container(width: 260, height: 260,
        decoration: BoxDecoration(shape: BoxShape.circle, color: _purple.withOpacity(.16)))),
      Positioned(top: 55, right: -65, child: Container(width: 210, height: 210,
        decoration: BoxDecoration(shape: BoxShape.circle, color: _pink.withOpacity(.12)))),
      SafeArea(child: LayoutBuilder(builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(26, 24, 26, 20),
        child: ConstrainedBox(constraints: BoxConstraints(minHeight: constraints.maxHeight - 44),
          child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Column(children: [
              const SizedBox(height: 26),
              SizedBox(height: 245, child: Stack(alignment: Alignment.center, children: [
                Container(width: 205, height: 205, decoration: BoxDecoration(shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [_purple.withOpacity(.32), Colors.transparent]))),
                Container(width: 142, height: 142, decoration: BoxDecoration(shape: BoxShape.circle,
                  border: Border.all(color: _purple.withOpacity(.65), width: 1.5),
                  boxShadow: [BoxShadow(color: _purple.withOpacity(.24), blurRadius: 30, spreadRadius: 8)]),
                  child: const Icon(Icons.graphic_eq_rounded, size: 78, color: Colors.white)),
                const Positioned(top: 22, right: 42, child: Icon(Icons.star_rounded, color: Color(0xFFFFD36A), size: 25)),
                const Positioned(bottom: 24, left: 42, child: Icon(Icons.music_note_rounded, color: _pink, size: 28)),
              ])),
              const Text('Every Voice Matters', textAlign: TextAlign.center,
                style: TextStyle(fontSize: 27, fontWeight: FontWeight.w700, color: Colors.white)),
              const SizedBox(height: 10),
              const Text('Join voice rooms, meet new friends\\nand be yourself.',
                textAlign: TextAlign.center, style: TextStyle(fontSize: 14, height: 1.5, color: Color(0xFFBDAFCF))),
            ]),
            const SizedBox(height: 30),
            Column(children: [
              TextField(controller: email, keyboardType: TextInputType.emailAddress,
                textDirection: TextDirection.ltr, style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(prefixIcon: const Icon(Icons.email_outlined),
                  labelText: 'البريد الإلكتروني', filled: true, fillColor: Colors.white.withOpacity(.08),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: BorderSide.none))),
              const SizedBox(height: 12),
              TextField(controller: password, obscureText: true, textDirection: TextDirection.ltr,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(prefixIcon: const Icon(Icons.lock_outline),
                  labelText: 'كلمة المرور', filled: true, fillColor: Colors.white.withOpacity(.08),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: BorderSide.none))),
              if (error != null) Padding(padding: const EdgeInsets.only(top: 12),
                child: Text(error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.redAccent))),
              const SizedBox(height: 18),
              SizedBox(width: double.infinity, height: 50, child: FilledButton(
                onPressed: busy ? null : login,
                style: FilledButton.styleFrom(backgroundColor: _purple,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13))),
                child: Text(busy ? 'جاري الدخول...' : 'تسجيل الدخول',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)))),
              const SizedBox(height: 18),
              const Text('بالمتابعة، أنت توافق على شروط الاستخدام وسياسة الخصوصية',
                textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: Color(0xFF9E8DB3))),
            ]),
          ]))))),
    ]));
}
class RoomScreen extends StatefulWidget {
  const RoomScreen({super.key});
  @override
  State<RoomScreen> createState() => _RoomScreenState();
}
class _RoomScreenState extends State<RoomScreen> {
  Room? room;
  Future<void> Function()? events;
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
  Future<void> showAdminRoomSettings() async {
    await showModalBottomSheet<void>(context: context, isScrollControlled: true,
      backgroundColor: _panel, shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => SafeArea(child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 22),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [const Spacer(), const Text('إعدادات الغرفة',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const Spacer(), IconButton(onPressed: () => Navigator.pop(ctx),
              icon: const Icon(Icons.close))]),
          const SizedBox(height: 10),
          Center(child: Container(width: 108, height: 108,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _purple, width: 2),
              gradient: const LinearGradient(colors: [Color(0xFF54347C), Color(0xFF241633)])),
            child: const Icon(Icons.meeting_room_rounded, size: 48, color: Colors.white70))),
          const SizedBox(height: 16),
          _roomSettingLabel('اسم الغرفة'),
          _roomSettingValue(title, Icons.edit_outlined,
            () { Navigator.pop(ctx); showRoomNameSheet(); }),
          const SizedBox(height: 12),
          _roomSettingLabel('رسالة ترحيب الغرفة'),
          _roomSettingValue('اضغط لإضافة أو تعديل رسالة الترحيب',
            Icons.edit_outlined, () { Navigator.pop(ctx); showWelcomeMessageSheet(); }),
          const SizedBox(height: 12),
          _roomSettingLabel('كلمة مرور الغرفة'),
          _roomSettingValue(locked ? 'الغرفة مقفولة •••' : 'الغرفة مفتوحة',
            Icons.edit_outlined, () { Navigator.pop(ctx); showChangeRoomPasscodeSheet(); }),
          const SizedBox(height: 16),
          _roomSettingRow('وضع المقاعد', '$seatCount مقعد', Icons.mic,
            () { Navigator.pop(ctx); showSeatModeSheet(); }),
          const Divider(color: Color(0x554F3470)),
          _roomSettingRow('قائمة المحظورين', 'إدارة الحظر للمالك فقط',
            Icons.block_outlined, () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content: Text('قائمة المحظورين لم يتم ربطها بقاعدة البيانات بعد.')));
            }),
          const Divider(color: Color(0x554F3470)),
          _roomSettingRow('إغلاق الغرفة', 'إغلاق/فتح الغرفة غير مربوط بعد',
            Icons.lock_outline, () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content: Text('إجراء إغلاق الغرفة يحتاج ربطًا آمنًا بصلاحية المالك.')));
            }),
          const Divider(color: Color(0x554F3470)),
          _roomSettingRow('تغيير خلفية الغرفة', 'اختيار خلفية', Icons.wallpaper_outlined, () {
            Navigator.pop(ctx);
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('رفع واختيار خلفية الغرفة لم يُربط بعد.')));
          }),
        ]),
      )),
    );
  }

  Widget _roomSettingLabel(String label) => Padding(
    padding: const EdgeInsetsDirectional.only(start: 4, bottom: 6),
    child: Text(label, style: const TextStyle(color: _muted, fontSize: 12)));

  Widget _roomSettingValue(String value, IconData icon, VoidCallback onTap) =>
    InkWell(onTap: onTap, borderRadius: BorderRadius.circular(12),
      child: Container(width: double.infinity, padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(color: const Color(0xFF302344),
          borderRadius: BorderRadius.circular(12)),
        child: Row(children: [Expanded(child: Text(value, maxLines: 2,
          overflow: TextOverflow.ellipsis)), Icon(icon, color: _muted, size: 19)])));

  Widget _roomSettingRow(String label, String detail, IconData icon, VoidCallback onTap) =>
    ListTile(contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      leading: Icon(icon, color: _muted), title: Text(label),
      subtitle: Text(detail, style: const TextStyle(color: _muted, fontSize: 12)),
      trailing: const Icon(Icons.chevron_right), onTap: onTap);

  Future<void> showWelcomeMessageSheet() async {
    final client = Supabase.instance.client;
    final controller = TextEditingController();
    var saving = false;
    try {
      final row = await client.from('rooms').select('welcome_message')
        .eq('room_id', _roomId).maybeSingle();
      controller.text = (row?['welcome_message'] as String?) ?? '';
    } catch (_) {
      // Keep the editor usable; save will show the precise schema/permission error.
    }
    await showModalBottomSheet<void>(context: context, isScrollControlled: true,
      backgroundColor: _panel, shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (sheetContext) => StatefulBuilder(builder: (ctx, refresh) =>
        SafeArea(child: Padding(
          padding: EdgeInsets.fromLTRB(16, 10, 16, 18 + MediaQuery.of(ctx).viewInsets.bottom),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(children: [const Spacer(), const Text('رسالة ترحيب الغرفة',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const Spacer(), IconButton(onPressed: saving ? null : () => Navigator.pop(ctx),
                icon: const Icon(Icons.close))]),
            const SizedBox(height: 8),
            TextField(controller: controller, minLines: 3, maxLines: 5,
              maxLength: 300, textAlignVertical: TextAlignVertical.top,
              decoration: InputDecoration(hintText: 'اكتب رسالة الترحيب',
                filled: true, fillColor: const Color(0xFF302344),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none))),
            const SizedBox(height: 10),
            SizedBox(width: double.infinity, child: FilledButton(
              onPressed: saving ? null : () async {
                final message = controller.text.trim();
                refresh(() => saving = true);
                try {
                  final result = await client.from('rooms')
                    .update({'welcome_message': message.isEmpty ? null : message})
                    .eq('room_id', _roomId).select('room_id').maybeSingle();
                  if (result == null) throw Exception('لم يتم حفظ الرسالة. تحقق من صلاحيات الغرفة.');
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('تم حفظ رسالة الترحيب.')));
                } catch (e) {
                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('تعذر حفظ رسالة الترحيب: $e')));
                } finally {
                  if (ctx.mounted) refresh(() => saving = false);
                }
              },
              child: saving ? const SizedBox(width: 18, height: 18,
                child: CircularProgressIndicator(strokeWidth: 2)) : const Text('حفظ'),
            )),
          ]),
        )),
      ),
    );
    controller.dispose();
  }

  Future<void> showChangeRoomPasscodeSheet() async {
    final controller = TextEditingController();
    var saving = false;
    await showModalBottomSheet<void>(context: context, isScrollControlled: true,
      backgroundColor: _panel, shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (sheetContext) => StatefulBuilder(builder: (ctx, refresh) =>
        SafeArea(child: Padding(
          padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(children: [const Spacer(), const Text('تغيير كلمة مرور الغرفة',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const Spacer(), IconButton(onPressed: saving ? null : () => Navigator.pop(ctx),
                icon: const Icon(Icons.close))]),
            const SizedBox(height: 12),
            TextField(controller: controller, autofocus: true, keyboardType: TextInputType.number,
              maxLength: 3, obscureText: true, textAlign: TextAlign.center,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(hintText: 'اكتب كلمة المرور الجديدة (3 أرقام)',
                filled: true, fillColor: const Color(0xFF302344),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none))),
            const SizedBox(height: 12),
            SizedBox(width: double.infinity, child: FilledButton(
              onPressed: saving ? null : () async {
                final pass = controller.text.trim();
                if (!RegExp(r'^\\d{3}
    await showModalBottomSheet<void>(context: context, isScrollControlled: true,
      backgroundColor: _panel, shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (sheetContext) => SafeArea(child: SizedBox(height: 400,
        child: Column(children: [
          Padding(padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
            child: Row(children: [const Spacer(), const Text('وضع المقاعد',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const Spacer(), IconButton(onPressed: () => Navigator.pop(sheetContext),
                icon: const Icon(Icons.close))])),
          Expanded(child: ListView(
            padding: const EdgeInsets.fromLTRB(15, 4, 15, 18),
            children: [8, 12, 16].map((count) {
              final selected = seatCount == count;
              return Padding(padding: const EdgeInsets.only(bottom: 10),
                child: InkWell(borderRadius: BorderRadius.circular(12),
                  onTap: () async {
                    try {
                      final result = await Supabase.instance.client.from('rooms')
                        .update({'mic_seat_count': count}).eq('room_id', _roomId)
                        .select('room_id').maybeSingle();
                      if (result == null) throw Exception('لا توجد صلاحية لتعديل إعدادات الغرفة.');
                      if (mounted) setState(() => seatCount = count);
                      if (sheetContext.mounted) Navigator.pop(sheetContext);
                      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('تم ضبط الغرفة على $count مقعد.')));
                    } catch (e) {
                      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('تعذر حفظ وضع المقاعد: $e')));
                    }
                  },
                  child: Container(height: count == 8 ? 145 : count == 12 ? 175 : 190,
                    decoration: BoxDecoration(color: const Color(0xFF21172F),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: selected ? _purple : const Color(0x554F3470),
                        width: selected ? 2 : 1)),
                    child: Stack(children: [
                      Positioned(left: 9, top: 8, child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(color: Colors.black54,
                          borderRadius: BorderRadius.circular(20)),
                        child: Text('$count مقعد', style: const TextStyle(fontSize: 12)))),
                      Center(child: Wrap(alignment: WrapAlignment.center,
                        spacing: 12, runSpacing: 8,
                        children: List.generate(count, (i) => Container(width: 23, height: 23,
                          decoration: BoxDecoration(shape: BoxShape.circle,
                            color: selected ? _purple : const Color(0xFF59436F),
                            border: Border.all(color: Colors.white54)),
                          child: const Icon(Icons.mic, size: 12, color: Colors.white)))),
                      Positioned(bottom: 0, left: 0, right: 0,
                        child: Container(height: 34, alignment: Alignment.center,
                          decoration: const BoxDecoration(color: Colors.black54,
                            borderRadius: BorderRadius.vertical(bottom: Radius.circular(11))),
                          child: Text(selected ? 'مُستخدم حاليًا ✓' : 'استخدام',
                            style: const TextStyle(fontWeight: FontWeight.w600)))),
                    ]),
                  )),
              );
            }).toList(),
          )),
        ]))),
    );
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
    actions: [
      TextButton(onPressed: () { Navigator.pop(ctx); showRoomNameSheet(); }, child: const Text('تعديل الاسم')),
      TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إغلاق'))]));

  Future<void> showRoomNameSheet() async {
    final controller = TextEditingController(text: title);
    await showModalBottomSheet<void>(context: context, isScrollControlled: true,
      backgroundColor: _panel, shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => SafeArea(child: Padding(
        padding: EdgeInsets.fromLTRB(18, 12, 18, 18 + MediaQuery.of(ctx).viewInsets.bottom),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [const Spacer(), const Text('اسم الغرفة', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const Spacer(), IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close))]),
          const SizedBox(height: 8),
          TextField(controller: controller, autofocus: true, maxLength: 40, textDirection: TextDirection.rtl,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => saveRoomName(ctx, controller.text),
            decoration: InputDecoration(hintText: 'اكتب اسم الغرفة', filled: true,
              fillColor: const Color(0xFF302344), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none))),
          const SizedBox(height: 12), SizedBox(width: double.infinity,
            child: FilledButton(onPressed: () => saveRoomName(ctx, controller.text), child: const Text('حفظ'))),
        ]))),
    );
    controller.dispose();
  }

  Future<void> saveRoomName(BuildContext sheetContext, String value) async {
    final next = value.trim();
    if (next.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اكتب اسم الغرفة أولاً.')));
      return;
    }
    try {
      final row = await Supabase.instance.client.from('rooms').update({'title': next})
        .eq('room_id', _roomId).select('room_id').maybeSingle();
      if (row == null) throw Exception('لم يسمح Supabase بتعديل اسم الغرفة. تأكد من صلاحية المالك.');
      if (mounted) setState(() => title = next);
      if (sheetContext.mounted) Navigator.pop(sheetContext);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تحديث اسم الغرفة.')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر حفظ الاسم: $e')));
    }
  }
  Future<void> leave() async => Supabase.instance.client.auth.signOut();
  Widget seat(int i) {
    final list = participants, p = i < list.length ? list[i] : null;
    final mine = p != null && room?.localParticipant?.identity == p.identity;
    final speaking = p?.isSpeaking == true;
    final displayName = p == null ? 'فارغ' : (mine ? 'أنت' :
      (p.name?.toString().trim().isNotEmpty == true ? p.name.toString() : 'عضو'));
    return Column(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(height: 70, child: Center(child: Stack(alignment: Alignment.center, children: [
        AnimatedContainer(duration: const Duration(milliseconds: 220),
          width: speaking ? 68 : 62, height: speaking ? 68 : 62,
          decoration: BoxDecoration(shape: BoxShape.circle,
            border: Border.all(color: speaking ? const Color(0xFF55E6A5) : _purple,
              width: speaking ? 3 : 1.4),
            boxShadow: speaking ? [BoxShadow(color: const Color(0xFF55E6A5).withOpacity(.42), blurRadius: 13, spreadRadius: 2)] : null)),
        Container(width: 56, height: 56,
          decoration: BoxDecoration(shape: BoxShape.circle,
            gradient: p == null ? null : const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [Color(0xFF9C5CEB), Color(0xFF4B2C79)]),
            color: p == null ? const Color(0xFF2A2039) : null,
            border: Border.all(color: mine ? const Color(0xFFFFD36A) : const Color(0xFFB98AFF), width: 1.5)),
          child: Icon(p == null ? Icons.mic_none_rounded : Icons.person_rounded,
            color: p == null ? _muted : Colors.white, size: 27)),
        if (mine && !micOn)
          Positioned(right: 1, bottom: 1, child: Container(width: 21, height: 21,
            decoration: BoxDecoration(color: const Color(0xFF28152F), shape: BoxShape.circle,
              border: Border.all(color: _pink, width: 1.2)),
            child: const Icon(Icons.mic_off_rounded, size: 12, color: Colors.white))),
        if (mine && micOn)
          const Positioned(right: 1, bottom: 1, child: CircleAvatar(radius: 10,
            backgroundColor: Color(0xFF321C4C), child: Icon(Icons.mic_rounded, size: 12, color: Colors.white))),
      ]))),
      const SizedBox(height: 2),
      Container(constraints: const BoxConstraints(maxWidth: 76),
        child: Text(displayName, maxLines: 1, overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 10, fontWeight: mine ? FontWeight.bold : FontWeight.w500,
            color: p == null ? _muted : Colors.white))),
      Text('#' + (i + 1).toString(), style: const TextStyle(fontSize: 9, color: Color(0xFF9B87B5))),
    ]);
  }
  @override
  void dispose() { events?.call(); room?.disconnect(); super.dispose(); }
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
          IconButton(tooltip: 'إعدادات الغرفة', onPressed: showAdminRoomSettings, icon: const Icon(Icons.tune_rounded)),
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
).hasMatch(pass)) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('كلمة المرور لازم تكون 3 أرقام بالضبط.')));
                  return;
                }
                refresh(() => saving = true);
                try {
                  final result = await Supabase.instance.client.functions.invoke('mic-control',
                    body: {'roomName': _roomId, 'action': 'set_room_lock',
                      'locked': true, 'password': pass});
                  final data = result.data;
                  if (data is! Map || data['ok'] != true) {
                    throw Exception(data is Map ? (data['error'] ?? 'لم يتم تأكيد تغيير كلمة المرور.') : 'استجابة غير صالحة من الخادم.');
                  }
                  if (mounted) setState(() => locked = true);
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('تم حفظ كلمة مرور الغرفة وتفعيل القفل.')));
                } catch (e) {
                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('تعذر تغيير كلمة المرور: $e')));
                } finally {
                  if (ctx.mounted) refresh(() => saving = false);
                }
              },
              child: saving ? const SizedBox(width: 18, height: 18,
                child: CircularProgressIndicator(strokeWidth: 2)) : const Text('حفظ'),
            )),
          ]),
        )),
      ),
    );
    controller.dispose();
  }

  Future<void> showSeatModeSheet() async {
    await showModalBottomSheet<void>(context: context, isScrollControlled: true,
      backgroundColor: _panel, shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (sheetContext) => SafeArea(child: SizedBox(height: 400,
        child: Column(children: [
          Padding(padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
            child: Row(children: [const Spacer(), const Text('وضع المقاعد',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const Spacer(), IconButton(onPressed: () => Navigator.pop(sheetContext),
                icon: const Icon(Icons.close))])),
          Expanded(child: ListView(
            padding: const EdgeInsets.fromLTRB(15, 4, 15, 18),
            children: [8, 12, 16].map((count) {
              final selected = seatCount == count;
              return Padding(padding: const EdgeInsets.only(bottom: 10),
                child: InkWell(borderRadius: BorderRadius.circular(12),
                  onTap: () async {
                    try {
                      final result = await Supabase.instance.client.from('rooms')
                        .update({'mic_seat_count': count}).eq('room_id', _roomId)
                        .select('room_id').maybeSingle();
                      if (result == null) throw Exception('لا توجد صلاحية لتعديل إعدادات الغرفة.');
                      if (mounted) setState(() => seatCount = count);
                      if (sheetContext.mounted) Navigator.pop(sheetContext);
                      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('تم ضبط الغرفة على $count مقعد.')));
                    } catch (e) {
                      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('تعذر حفظ وضع المقاعد: $e')));
                    }
                  },
                  child: Container(height: count == 8 ? 145 : count == 12 ? 175 : 190,
                    decoration: BoxDecoration(color: const Color(0xFF21172F),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: selected ? _purple : const Color(0x554F3470),
                        width: selected ? 2 : 1)),
                    child: Stack(children: [
                      Positioned(left: 9, top: 8, child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(color: Colors.black54,
                          borderRadius: BorderRadius.circular(20)),
                        child: Text('$count مقعد', style: const TextStyle(fontSize: 12)))),
                      Center(child: Wrap(alignment: WrapAlignment.center,
                        spacing: 12, runSpacing: 8,
                        children: List.generate(count, (i) => Container(width: 23, height: 23,
                          decoration: BoxDecoration(shape: BoxShape.circle,
                            color: selected ? _purple : const Color(0xFF59436F),
                            border: Border.all(color: Colors.white54)),
                          child: const Icon(Icons.mic, size: 12, color: Colors.white)))),
                      Positioned(bottom: 0, left: 0, right: 0,
                        child: Container(height: 34, alignment: Alignment.center,
                          decoration: const BoxDecoration(color: Colors.black54,
                            borderRadius: BorderRadius.vertical(bottom: Radius.circular(11))),
                          child: Text(selected ? 'مُستخدم حاليًا ✓' : 'استخدام',
                            style: const TextStyle(fontWeight: FontWeight.w600)))),
                    ]),
                  )),
              );
            }).toList(),
          )),
        ]))),
    );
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
    actions: [
      TextButton(onPressed: () { Navigator.pop(ctx); showRoomNameSheet(); }, child: const Text('تعديل الاسم')),
      TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إغلاق'))]));

  Future<void> showRoomNameSheet() async {
    final controller = TextEditingController(text: title);
    await showModalBottomSheet<void>(context: context, isScrollControlled: true,
      backgroundColor: _panel, shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => SafeArea(child: Padding(
        padding: EdgeInsets.fromLTRB(18, 12, 18, 18 + MediaQuery.of(ctx).viewInsets.bottom),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [const Spacer(), const Text('اسم الغرفة', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const Spacer(), IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close))]),
          const SizedBox(height: 8),
          TextField(controller: controller, autofocus: true, maxLength: 40, textDirection: TextDirection.rtl,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => saveRoomName(ctx, controller.text),
            decoration: InputDecoration(hintText: 'اكتب اسم الغرفة', filled: true,
              fillColor: const Color(0xFF302344), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none))),
          const SizedBox(height: 12), SizedBox(width: double.infinity,
            child: FilledButton(onPressed: () => saveRoomName(ctx, controller.text), child: const Text('حفظ'))),
        ]))),
    );
    controller.dispose();
  }

  Future<void> saveRoomName(BuildContext sheetContext, String value) async {
    final next = value.trim();
    if (next.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اكتب اسم الغرفة أولاً.')));
      return;
    }
    try {
      final row = await Supabase.instance.client.from('rooms').update({'title': next})
        .eq('room_id', _roomId).select('room_id').maybeSingle();
      if (row == null) throw Exception('لم يسمح Supabase بتعديل اسم الغرفة. تأكد من صلاحية المالك.');
      if (mounted) setState(() => title = next);
      if (sheetContext.mounted) Navigator.pop(sheetContext);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تحديث اسم الغرفة.')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر حفظ الاسم: $e')));
    }
  }
  Future<void> leave() async => Supabase.instance.client.auth.signOut();
  Widget seat(int i) {
    final list = participants, p = i < list.length ? list[i] : null;
    final mine = p != null && room?.localParticipant?.identity == p.identity;
    final speaking = p?.isSpeaking == true;
    final displayName = p == null ? 'فارغ' : (mine ? 'أنت' :
      (p.name?.toString().trim().isNotEmpty == true ? p.name.toString() : 'عضو'));
    return Column(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(height: 70, child: Center(child: Stack(alignment: Alignment.center, children: [
        AnimatedContainer(duration: const Duration(milliseconds: 220),
          width: speaking ? 68 : 62, height: speaking ? 68 : 62,
          decoration: BoxDecoration(shape: BoxShape.circle,
            border: Border.all(color: speaking ? const Color(0xFF55E6A5) : _purple,
              width: speaking ? 3 : 1.4),
            boxShadow: speaking ? [BoxShadow(color: const Color(0xFF55E6A5).withOpacity(.42), blurRadius: 13, spreadRadius: 2)] : null)),
        Container(width: 56, height: 56,
          decoration: BoxDecoration(shape: BoxShape.circle,
            gradient: p == null ? null : const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [Color(0xFF9C5CEB), Color(0xFF4B2C79)]),
            color: p == null ? const Color(0xFF2A2039) : null,
            border: Border.all(color: mine ? const Color(0xFFFFD36A) : const Color(0xFFB98AFF), width: 1.5)),
          child: Icon(p == null ? Icons.mic_none_rounded : Icons.person_rounded,
            color: p == null ? _muted : Colors.white, size: 27)),
        if (mine && !micOn)
          Positioned(right: 1, bottom: 1, child: Container(width: 21, height: 21,
            decoration: BoxDecoration(color: const Color(0xFF28152F), shape: BoxShape.circle,
              border: Border.all(color: _pink, width: 1.2)),
            child: const Icon(Icons.mic_off_rounded, size: 12, color: Colors.white))),
        if (mine && micOn)
          const Positioned(right: 1, bottom: 1, child: CircleAvatar(radius: 10,
            backgroundColor: Color(0xFF321C4C), child: Icon(Icons.mic_rounded, size: 12, color: Colors.white))),
      ]))),
      const SizedBox(height: 2),
      Container(constraints: const BoxConstraints(maxWidth: 76),
        child: Text(displayName, maxLines: 1, overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 10, fontWeight: mine ? FontWeight.bold : FontWeight.w500,
            color: p == null ? _muted : Colors.white))),
      Text('#' + (i + 1).toString(), style: const TextStyle(fontSize: 9, color: Color(0xFF9B87B5))),
    ]);
  }
  @override
  void dispose() { events?.call(); room?.disconnect(); super.dispose(); }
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
          IconButton(tooltip: 'إعدادات الغرفة', onPressed: showAdminRoomSettings, icon: const Icon(Icons.tune_rounded)),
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
