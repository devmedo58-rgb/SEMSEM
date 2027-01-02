import 'dart:async';
import 'dart:convert';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:just_audio/just_audio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:livekit_client/livekit_client.dart' hide ConnectionState;
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'widgets/profile_mini_card.dart';
import 'widgets/member_user_action_row.dart';
import 'widgets/mini_member_profile_card.dart';
import 'widgets/gift_panel_item.dart';
import 'widgets/room_gift_ticker_card.dart';
import 'widgets/member_showcase_screen.dart';
import 'widgets/room_event_banner.dart';
import 'widgets/profile_details_sections.dart';
import 'widgets/member_profile_card.dart';

const _supabaseUrl = 'https://phjqluxvybldyfeqekaw.supabase.co';
const _supabaseKey = 'sb_publishable_slWw4keLmF4A3DeoRyyZbA_FD2p0RAK';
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
    home: const HomeWebViewScreen());
}
class BannerSplashScreen extends StatefulWidget {
  const BannerSplashScreen({super.key});

  @override
  State<BannerSplashScreen> createState() => _BannerSplashScreenState();
}

class _BannerSplashScreenState extends State<BannerSplashScreen> {
  Timer? _timer;
  int _seconds = 3;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _leaving) return;
      if (_seconds <= 1) {
        timer.cancel();
        _openLogin();
      } else {
        setState(() => _seconds--);
      }
    });
  }

  void _openLogin() {
    if (!mounted || _leaving) return;
    _leaving = true;
    _timer?.cancel();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const AuthGate()),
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
      const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF321653), Color(0xFF160D2B), Color(0xFF080711)],
          ),
        ),
      ),
      Positioned(top: -100, left: -65, child: Container(
        width: 300, height: 300,
        decoration: BoxDecoration(shape: BoxShape.circle,
          color: _purple.withOpacity(.22),
          boxShadow: [BoxShadow(color: _purple.withOpacity(.2), blurRadius: 80, spreadRadius: 24)]),
      )),
      Positioned(bottom: -115, right: -75, child: Container(
        width: 310, height: 310,
        decoration: BoxDecoration(shape: BoxShape.circle,
          color: _pink.withOpacity(.15),
          boxShadow: [BoxShadow(color: _pink.withOpacity(.16), blurRadius: 85, spreadRadius: 20)]),
      )),
      Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 150, height: 150,
          decoration: BoxDecoration(shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withOpacity(.22), width: 1.5),
            gradient: RadialGradient(colors: [_purple.withOpacity(.42), _panel.withOpacity(.55)]),
            boxShadow: [BoxShadow(color: _purple.withOpacity(.28), blurRadius: 38, spreadRadius: 5)]),
          child: const Icon(Icons.graphic_eq_rounded, size: 82, color: Colors.white),
        ),
        const SizedBox(height: 24),
        const Text('SeMo Chat',
          style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800,
            letterSpacing: 1.2, color: Colors.white)),
        const SizedBox(height: 8),
        const Text('غرفة صوتية عالمية',
          style: TextStyle(fontSize: 14, color: Color(0xFFD4C5E8))),
      ])),
      SafeArea(child: Align(
        alignment: AlignmentDirectional.topEnd,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(top: 18, end: 16),
          child: Material(
            color: const Color(0xAA211638),
            borderRadius: BorderRadius.circular(24),
            child: InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: _openLogin,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text('تخطي  $_seconds',
                    style: const TextStyle(fontSize: 12, color: Colors.white,
                      fontWeight: FontWeight.w600)),
                  const SizedBox(width: 6),
                  const Icon(Icons.arrow_forward_ios_rounded, size: 12, color: Colors.white),
                ]),
              ),
            ),
          ),
        ),
      )),
    ]),
  );
}


class HomeWebViewScreen extends StatefulWidget {
  const HomeWebViewScreen({super.key, this.openGameCenter = false});
  final bool openGameCenter;

  @override
  State<HomeWebViewScreen> createState() => _HomeWebViewScreenState();
}

class _HomeWebViewScreenState extends State<HomeWebViewScreen> with WidgetsBindingObserver {
  late final WebViewController _controller;
  bool _loading = true;
  bool _gameCenterOpened = false;
  bool _openingRoom = false;
  bool _showRoomReturnPill = RoomScreen.roomMinimized;
  String? _pageError;
  static const MethodChannel _roomBubbleChannel = MethodChannel('semo/room_bubble');

  static const String _homeUrl = 'https://devmedo58-rgb.github.io/SEMSEM/?semo_build=google-oauth-20270101';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    RoomScreen.openOwnProfile = () async {
      if (!mounted) return;
      try { await _controller.runJavaScript("if (typeof window.openProfile === 'function') { window.openProfile(); }"); } catch (_) {}
    };
    _roomBubbleChannel.setMethodCallHandler((call) async {
      if (call.method == 'restoreRoom' && mounted && RoomScreen.roomMinimized) {
        _restoreMinimizedRoomAndReturn();
        try { await _roomBubbleChannel.invokeMethod<void>('hide'); } catch (_) {}
      }
    });
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel('SeMoBridge',
          onMessageReceived: _handleBridgeMessage)
      ..addJavaScriptChannel('SeMoGoogleBridge',
          onMessageReceived: _handleGoogleBridgeMessage)
      ..setNavigationDelegate(NavigationDelegate(
        onPageStarted: (_) {
          if (mounted) setState(() { _loading = true; _pageError = null; });
        },
        onPageFinished: (_) async {
          if (mounted) setState(() => _loading = false);
          await _installRoomBridge();
          if (widget.openGameCenter && !_gameCenterOpened) {
            _gameCenterOpened = true;
            try { await _controller.runJavaScript("document.querySelectorAll('.tab-view').forEach((el) => el.hidden = el.id !== 'gameView'); document.getElementById('gameView')?.scrollIntoView();"); } catch (_) {}
          }
        },
        onWebResourceError: (error) {
          if (error.isForMainFrame == true && mounted) {
            setState(() { _loading = false; _pageError = error.description; });
          }
        },
      ))
      ..loadRequest(Uri.parse(_homeUrl));
  }

  Future<void> _installRoomBridge() async {
    const googleScript = r"""
      (function () {
        if (window.SemsemGoogleSignIn) return;
        window.SemsemGoogleSignIn = {
          start: function () { window.SeMoGoogleBridge.postMessage('start'); },
          clearState: function () { window.SeMoGoogleBridge.postMessage('clearState'); }
        };
      })();
    """;
    try { await _controller.runJavaScript(googleScript); } catch (_) {}
    const script = r"""
      (function () {
        if (window.__semoNativeRoomBridgeInstalled) return;
        if (typeof window.openRoom !== 'function') return;
        const originalOpenRoom = window.openRoom;
        window.openRoom = function (roomName) {
          const roomId = String(roomName || '').trim();
          if (!roomId) return;
          (async function () {
            try {
              const result = await supabaseClient.auth.getSession();
              if (result.error) throw result.error;
              const session = result.data && result.data.session;
              if (session && session.refresh_token && window.SeMoBridge) {
                window.SeMoBridge.postMessage(JSON.stringify({
                  type: 'openRoom',
                  roomId: roomId,
                  refreshToken: session.refresh_token
                }));
                return;
              }
            } catch (error) {
              console.warn('Native room bridge could not read the login session', error);
            }
            originalOpenRoom.call(window, roomId);
          })();
        };
        window.__semoNativeRoomBridgeInstalled = true;
      })();
    """;
    try {
      await _controller.runJavaScript(script);
    } catch (_) {}
  }

  Future<void> _handleGoogleBridgeMessage(JavaScriptMessage message) async {
    const channel = MethodChannel('semo/google_sign_in');
    if (message.message == 'clearState') {
      try {
        await channel.invokeMethod<void>('clearState');
      } catch (_) {
        // Supabase sign-out should still complete if Google state cannot clear.
      }
      return;
    }
    if (message.message != 'start') return;

    try {
      // Open Android's native Google account picker. Do not fall back to a
      // browser OAuth page: the requested UX is selecting an account already
      // present on the device.
      final nativeResult =
          await channel.invokeMapMethod<String, dynamic>('start');
      final payload = jsonEncode(nativeResult ??
          <String, dynamic>{
            'status': 'error',
            'message': 'لم يرجع اختيار حساب Google أي نتيجة. حاول مرة أخرى.',
          });
      await _controller.runJavaScript(
        "if (typeof window.onNativeGoogleSignIn === 'function') "
        "window.onNativeGoogleSignIn(${jsonEncode(payload)});"
      );
    } catch (error) {
      final payload = jsonEncode(<String, dynamic>{
        'status': 'error',
        'message': 'تعذر فتح حسابات Google على الجهاز: ${error.toString()}',
      });
      try {
        await _controller.runJavaScript(
          "if (typeof window.onNativeGoogleSignIn === 'function') "
          "window.onNativeGoogleSignIn(${jsonEncode(payload)});"
        );
      } catch (_) {}
    }
  }

  void _restoreMinimizedRoomAndReturn() {
    if (!RoomScreen.roomMinimized) return;
    RoomScreen.restoreMinimizedRoom?.call();
    if (mounted) setState(() => _showRoomReturnPill = false);
    // The minimized room stays mounted underneath this home route. Pop only
    // the temporary home route so the existing LiveKit room is revealed.
    if (mounted && Navigator.of(context).canPop()) Navigator.of(context).pop();
  }

  Future<void> _handleBridgeMessage(JavaScriptMessage message) async {
    if (_openingRoom) return;
    // Never create a second LiveKit connection while a room is minimized.
    // Tapping any room entry while minimized restores the existing room.
    if (RoomScreen.roomMinimized) {
      _restoreMinimizedRoomAndReturn();
      return;
    }
    try {
      final payload = jsonDecode(message.message);
      if (payload is! Map || payload['type'] != 'openRoom') return;
      final roomId = payload['roomId']?.toString().trim() ?? '';
      final refreshToken = payload['refreshToken']?.toString() ?? '';
      if (roomId.isEmpty || refreshToken.isEmpty) return;
      setState(() { _openingRoom = true; _pageError = null; });
      await Supabase.instance.client.auth.setSession(refreshToken);
      if (!mounted) return;
      await Navigator.of(context).push(PageRouteBuilder<void>(
        opaque: false,
        // No modal barrier: home controls remain interactive behind this room.
        pageBuilder: (_, __, ___) => RoomScreen(
          roomId: roomId,
          onMinimized: () {
            if (mounted) setState(() {
              _openingRoom = false;
              _showRoomReturnPill = true;
            });
          },
        ),
      ));
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر فتح الغرفة: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _openingRoom = false);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (RoomScreen.roomMinimized && state == AppLifecycleState.resumed) {
      _roomBubbleChannel.invokeMethod<void>('hide').catchError((_) {});
    }
  }

  Future<void> _handleHomeBack() async {
    var profileOpen = false;
    try {
      final value = await _controller.runJavaScriptReturningResult(
        "(function(){var e=document.getElementById('profileBox');return !!e && getComputedStyle(e).display !== 'none';})()",
      );
      profileOpen = value == true || value.toString().toLowerCase() == 'true';
    } catch (_) {}
    if (profileOpen) {
      try { await _controller.runJavaScript("if (typeof closeProfile === 'function') closeProfile();"); } catch (_) {}
      return;
    }
    if (RoomScreen.roomMinimized) {
      _restoreMinimizedRoomAndReturn();
      return;
    }
    await SystemNavigator.pop();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    RoomScreen.openOwnProfile = null;
    super.dispose();
  }

  Future<void> _reload() async {
    setState(() { _loading = true; _pageError = null; });
    await _controller.reload();  }

  @override
  Widget build(BuildContext context) {
    return PopScope<void>(canPop: false,
      onPopInvokedWithResult: (didPop, result) { if (!didPop) _handleHomeBack(); },
      child: Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Stack(
          children: [
            WebViewWidget(controller: _controller),
            if (_showRoomReturnPill && RoomScreen.roomMinimized)
              Positioned(top: 8, left: 0, right: 0,
                child: Center(child: Material(
                  color: const Color(0xEE39245A), borderRadius: BorderRadius.circular(22),
                  child: InkWell(borderRadius: BorderRadius.circular(22),
                    onTap: _restoreMinimizedRoomAndReturn,
                    child: const Padding(padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.graphic_eq_rounded, size: 16, color: Colors.white), SizedBox(width: 7),
                        Text('العودة للغرفة', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                      ])),
                  ),
                )),
              ),
            if (_loading)
              const Align(
                alignment: Alignment.topCenter,
                child: LinearProgressIndicator(
                  minHeight: 2,
                  color: _purple,
                  backgroundColor: _panel,
                ),
              ),
            if (_openingRoom)
              Container(
                color: Colors.black.withOpacity(.42),
                alignment: Alignment.center,
                child: const CircularProgressIndicator(color: _purple),
              ),
            if (_pageError != null)
              Center(
                child: Container(
                  margin: const EdgeInsets.all(24),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: _panel,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: _purple.withOpacity(.5)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.wifi_off_rounded, size: 42, color: _pink),
                      const SizedBox(height: 12),
                      const Text('تعذر تحميل الصفحة الرئيسية',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Text(_pageError!, textAlign: TextAlign.center,
                          style: const TextStyle(color: _muted, fontSize: 12)),
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        onPressed: _reload,
                        icon: const Icon(Icons.refresh),
                        label: const Text('إعادة المحاولة'),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    ));
  }
}

class GiftVideoOverlay extends StatefulWidget {
  const GiftVideoOverlay({super.key, required this.url, required this.count, required this.onFinished});
  final String url;
  final int count;
  final VoidCallback onFinished;
  @override
  State<GiftVideoOverlay> createState() => _GiftVideoOverlayState();
}
class _GiftVideoOverlayState extends State<GiftVideoOverlay> {
  late final VideoPlayerController _controller = VideoPlayerController.networkUrl(Uri.parse(widget.url));
  bool _reported = false;
  @override
  void initState() {
    super.initState();
    _controller.initialize().then((_) async {
      if (!mounted) return;
      await _controller.setLooping(false);
      await _controller.play();
      setState(() {});
    }).catchError((_) {
      if (mounted && !_reported) { _reported = true; widget.onFinished(); }
    });
    _controller.addListener(() {
      if (!_reported && _controller.value.isInitialized &&
          _controller.value.duration > Duration.zero &&
          _controller.value.position >= _controller.value.duration) {
        _reported = true;
        widget.onFinished();
      }
    });
  }
  @override
  void dispose() { _controller.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: widget.onFinished,
    child: Container(color: Colors.black.withOpacity(.72),
      alignment: Alignment.center,
      child: Stack(alignment: Alignment.center, children: [
        _controller.value.isInitialized
          ? AspectRatio(aspectRatio: _controller.value.aspectRatio, child: VideoPlayer(_controller))
          : const CircularProgressIndicator(),
        Positioned(top: 42, child: DecoratedBox(
          decoration: BoxDecoration(color: const Color(0xEE39245A), borderRadius: BorderRadius.circular(22)),
          child: Padding(padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
            child: Text('×${widget.count}', style: const TextStyle(
              color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900))),
        )),
      ]),
    ),
  );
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

/// Profile loading placeholder based on the supplied shimmer_home layout.
/// It is intentionally reusable; wire it to the profile fetch state when the
/// actual profile screen/data flow is added.
class ProfileShimmer extends StatefulWidget {
  const ProfileShimmer({super.key});
  @override
  State<ProfileShimmer> createState() => _ProfileShimmerState();
}

class _ProfileShimmerState extends State<ProfileShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this, duration: const Duration(milliseconds: 1250),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _block({double? width, double height = 14, double radius = 8}) =>
      AnimatedBuilder(
        animation: _controller,
        builder: (context, child) => ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            final x = -1.5 + (_controller.value * 3);
            return LinearGradient(
              begin: Alignment(x, 0), end: Alignment(x + 1, 0),
              colors: const [Color(0xFF282039), Color(0xFF514269), Color(0xFF282039)],
              stops: const [0.1, 0.5, 0.9],
            ).createShader(bounds);
          },
          child: child,
        ),
        child: Container(
          width: width, height: height,
          decoration: BoxDecoration(
            color: const Color(0xFF393047),
            borderRadius: BorderRadius.circular(radius),
          ),
        ),
      );

  Widget _circle(double size) => _block(width: size, height: size, radius: size);

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _bg,
    body: SafeArea(
      child: Column(children: [
        Expanded(child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(12, 18, 12, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              _circle(30), const SizedBox(width: 9),
              Expanded(child: _block(height: 38, radius: 12)),
              const SizedBox(width: 7), _block(width: 30, height: 30, radius: 9),
              const SizedBox(width: 7), _block(width: 30, height: 30, radius: 9),
            ]),
            const SizedBox(height: 16),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              _block(width: 58, height: 20, radius: 10),
              const SizedBox(width: 7), _block(width: 58, height: 20, radius: 10),
              const SizedBox(width: 7), _block(width: 48, height: 20, radius: 10),
            ]),
            const SizedBox(height: 12),
            _block(height: 130, radius: 18),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: _block(height: 36, radius: 10)),
              const SizedBox(width: 8), Expanded(child: _block(height: 36, radius: 10)),
              const SizedBox(width: 8), Expanded(child: _block(height: 36, radius: 10)),
            ]),
            const SizedBox(height: 14),
            for (var row = 0; row < 2; row++) ...[
              Row(children: [
                Expanded(child: _block(height: 190, radius: 12)),
                const SizedBox(width: 10),
                Expanded(child: _block(height: 190, radius: 12)),
              ]),
              if (row == 0) const SizedBox(height: 10),
            ],
          ]),
        )),
        _block(height: 40, radius: 0),
      ]),
    ),
  );
}


/// Reusable room leaderboard row based on item_room_ranklist.xml.
/// Values are supplied by the caller; this widget does not invent ranking data.
class RoomRankListItem extends StatelessWidget {
  const RoomRankListItem({
    super.key,
    required this.rank,
    required this.name,    required this.diamonds,
    this.level,
    this.avatarUrl,
    this.onTap,
  });

  final int rank;
  final String name;
  final String diamonds;
  final int? level;
  final String? avatarUrl;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    elevation: 0,
    color: Colors.white.withOpacity(.08),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(children: [
          SizedBox(
            width: 28,
            child: Text('$rank',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
          ),
          const SizedBox(width: 10),
          CircleAvatar(
            radius: 22.5,
            backgroundColor: const Color(0xFF493263),
            backgroundImage: avatarUrl != null && avatarUrl!.trim().isNotEmpty
                ? NetworkImage(avatarUrl!)
                : null,
            child: avatarUrl == null || avatarUrl!.trim().isEmpty
                ? const Icon(Icons.person_rounded, color: Colors.white70, size: 24)
                : null,
          ),
          const SizedBox(width: 16),
          Expanded(child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white)),
              if (level != null) ...[
                const SizedBox(height: 5),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFF604080),
                    borderRadius: BorderRadius.circular(8)),
                  child: Text('Lv. $level',
                    style: const TextStyle(fontSize: 10, color: Colors.white)),
                ),
              ],
            ],
          )),
          const SizedBox(width: 8),
          Container(
            margin: const EdgeInsetsDirectional.only(end: 2),
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0x332B1B40),
              borderRadius: BorderRadius.circular(8)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.diamond_rounded, size: 15, color: Color(0xFFFFD36A)),
              const SizedBox(width: 4),
              Text(diamonds,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFFFFD36A))),
            ]),
          ),
        ]),
      ),
    ),
  );
}


/// Floating room-user bubble based on the supplied item XML.
/// The original room_keep Lottie asset was not supplied, so a native
/// Flutter animated halo is used until that asset is added.
class RoomFloatingUserBubble extends StatefulWidget {
  const RoomFloatingUserBubble({
    super.key,
    required this.avatarUrl,
    required this.onClose,
    this.onTap,
  });

  final String? avatarUrl;
  final VoidCallback onClose;
  final VoidCallback? onTap;

  @override
  State<RoomFloatingUserBubble> createState() => _RoomFloatingUserBubbleState();
}

class _RoomFloatingUserBubbleState extends State<RoomFloatingUserBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 76,
    height: 76,
    child: Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        AnimatedBuilder(
          animation: _pulse,
          builder: (context, child) => Container(
            width: 53 + (_pulse.value * 5),
            height: 53 + (_pulse.value * 5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: _purple.withOpacity(.35 + (_pulse.value * .55)),
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: _purple.withOpacity(.12 + (_pulse.value * .22)),
                  blurRadius: 9 + (_pulse.value * 8),
                  spreadRadius: 1 + (_pulse.value * 2),
                ),
              ],
            ),
          ),
        ),
        GestureDetector(
          onTap: widget.onTap,
          child: Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withOpacity(.8), width: 1.5),
            ),
            child: ClipOval(
              child: widget.avatarUrl != null && widget.avatarUrl!.trim().isNotEmpty
                  ? Image.network(
                      widget.avatarUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const ColoredBox(
                        color: Color(0xFF493263),
                        child: Icon(Icons.person_rounded, color: Colors.white, size: 28),
                      ),
                    )
                  : const ColoredBox(
                      color: Color(0xFF493263),
                      child: Icon(Icons.person_rounded, color: Colors.white, size: 28),
                    ),
            ),
          ),
        ),
        Positioned(
          top: -1,
          right: -1,
          child: Material(
            color: const Color(0xFFE6E1EB),
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: widget.onClose,
              child: const SizedBox(
                width: 19,
                height: 19,
                child: Icon(Icons.close_rounded, size: 14, color: Color(0xFF625B6B)),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}


/// A real-data entry for the room contributor leaderboard.
class RoomRankingEntry {
  const RoomRankingEntry({
    required this.name,
    required this.coins,
    this.avatarUrl,
  });

  final String name;
  final int coins;
  final String? avatarUrl;
}

/// Bottom-sheet content for daily, weekly, and monthly room rankings.
/// Supply actual entries from Supabase; an empty period shows an empty state.
class RoomRankingSheet extends StatefulWidget {
  const RoomRankingSheet({
    super.key,
    required this.rankings,
  });

  /// Keys: daily, weekly, monthly. Each list must already be sorted by coins.
  final Map<String, List<RoomRankingEntry>> rankings;

  @override
  State<RoomRankingSheet> createState() => _RoomRankingSheetState();
}

class _RoomRankingSheetState extends State<RoomRankingSheet> {
  int selectedPeriod = 0;
  static const _periodKeys = ['daily', 'weekly', 'monthly'];
  static const _periodLabels = ['يومي', 'أسبوعي', 'شهري'];

  List<RoomRankingEntry> get entries =>
      widget.rankings[_periodKeys[selectedPeriod]] ?? const [];

  String _formatCoins(int value) {
    if ( value >= 1000000) return '${(value / 1000000).toStringAsFixed(1)}M';
    if (value >= 1000) return '${(value / 1000).toStringAsFixed(1)}K';
    return value.toString();
  }

  Widget _podiumCard(RoomRankingEntry? entry, int place) {
    final isFirst = place == 1;
    final height = isFirst ? 178.0 : 158.0;
    final width = isFirst ? 126.0 : 112.0;
    final colors = place == 1
        ? const [Color(0xFFB987FF), Color(0xFF6336A1)]
        : place == 2
            ? const [Color(0xFF9CA9C4), Color(0xFF46516D)]
            : const [Color(0xFFC98A68), Color(0xFF70402F)];
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          Positioned(
            top: 18,
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(7, 25, 7, 9),
              decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colors),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: Colors.white.withOpacity(.24)),
                boxShadow: [BoxShadow(color: colors.first.withOpacity(.2), blurRadius: 12)],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircleAvatar(
                    radius: isFirst ? 22 : 19,
                    backgroundColor: const Color(0xFF322344),
                    backgroundImage: entry?.avatarUrl != null && entry!.avatarUrl!.isNotEmpty
                        ? NetworkImage(entry.avatarUrl!)
                        : null,
                    child: entry == null || entry.avatarUrl == null || entry.avatarUrl!.isEmpty
                        ? const Icon(Icons.person_rounded, color: Colors.white)
                        : null,
                  ),
                  const SizedBox(height: 5),
                  Text(entry?.name ?? '—', maxLines: 1, overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 3),
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.monetization_on_rounded, color: Color(0xFFFFD36A), size: 12),
                    const SizedBox(width: 3),
                    Text(entry == null ? '—' : _formatCoins(entry.coins),
                      style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                  ]),
                ],
              ),
            ),
          ),
          Container(
            width: 29, height: 29,
            decoration: BoxDecoration(shape: BoxShape.circle, color: colors.first,
              border: Border.all(color: Colors.white, width: 1.5)),
            alignment: Alignment.center,
            child: Text('$place', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final top1 = entries.isNotEmpty ? entries[0] : null;
    final top2 = entries.length > 1 ? entries[1] : null;
    final top3 = entries.length > 2 ? entries[2] : null;
    final rest = entries.length > 3 ? entries.sublist(3) : const <RoomRankingEntry>[];
    return Container(
      height: 650,      decoration: const BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [Color(0xFF302044), Color(0xFF160F25)]),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(children: [
        const SizedBox(height: 18),
        const Text('ترتيب مساهمي الغرفة',
          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(color: Colors.white.withOpacity(.12), borderRadius: BorderRadius.circular(18)),
          child: Row(mainAxisSize: MainAxisSize.min, children: List.generate(3, (i) {
            final active = selectedPeriod == i;
            return GestureDetector(
              onTap: () => setState(() => selectedPeriod = i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 8),
                decoration: BoxDecoration(
                  color: active ? const Color(0xFFF1E9FF) : Colors.transparent,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Text(_periodLabels[i],
                  style: TextStyle(color: active ? const Color(0xFF38224F) : Colors.white70,
                    fontSize: 12, fontWeight: active ? FontWeight.bold : FontWeight.w500)),
              ),
            );
          })),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 184,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _podiumCard(top2, 2),
              const SizedBox(width: 3),
              _podiumCard(top1, 1),
              const SizedBox(width: 3),
              _podiumCard(top3, 3),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: rest.isEmpty
              ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.leaderboard_outlined, color: Color(0xFF9B87B5), size: 34),
                  const SizedBox(height: 8),
                  Text(entries.isEmpty ? 'لا توجد بيانات ترتيب لهذه الفترة' : 'لا يوجد أعضاء آخرون في القائمة',
                    style: const TextStyle(color: Color(0xFFB9A9D0), fontSize: 12)),
                ]))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
                  itemCount: rest.length,
                  itemBuilder: (context, index) {
                    final item = rest[index];
                    return RoomRankListItem(
                      rank: index + 4,
                      name: item.name,
                      diamonds: _formatCoins(item.coins),
                      avatarUrl: item.avatarUrl,
                    );
                  },
                ),
        ),
      ]),
    );
  }
}

/// Opens the room leaderboard as a draggable-style modal bottom sheet.
Future<void> showRoomRankingSheet(
  BuildContext context, {
  required Map<String, List<RoomRankingEntry>> rankings,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => RoomRankingSheet(rankings: rankings),
  );
}


/// Reusable party/room card based on the supplied item_party layout.
class PartyRoomCard extends StatelessWidget {
  const PartyRoomCard({
    super.key,
    required this.title,
    required this.description,
    required this.viewerCount,
    this.imageUrl,
    this.isPublic = true,
    this.isLive = false,
    this.onTap,
  });

  final String title;
  final String description;
  final int viewerCount;
  final String? imageUrl;
  final bool isPublic;
  final bool isLive;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      elevation: 0,
      color: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.white.withOpacity(.10)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 90,
          padding: const EdgeInsets.all(8),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF493064), Color(0xFF21162F), Color(0xFF171020)],
            ),
          ),
          child: Row(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 65,
                height: 65,
                child: imageUrl != null && imageUrl!.trim().isNotEmpty
                    ? Image.network(
                        imageUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _partyImageFallback(),
                      )
                    : _partyImageFallback(),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 5),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(
                      color: isPublic ? const Color(0x4439C98A) : const Color(0x44E4A34D),
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(isPublic ? Icons.public_rounded : Icons.lock_rounded,
                        color: Colors.white, size: 14),
                      const SizedBox(width: 4),
                      Text(isPublic ? 'غرفة عامة' : 'غرفة خاصة',
                        style: const TextStyle(color: Colors.white, fontSize: 10)),
                    ]),
                  ),
                  const SizedBox(height: 4),
                  Text(description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Color(0xFFC9BBD8), fontSize: 10, height: 1.2)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xAA100B20),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (isLive) ...[
                  const Icon(Icons.graphic_eq_rounded, color: Color(0xFF63E6B0), size: 15),
                  const SizedBox(width: 3),
                ],
                const Icon(Icons.remove_red_eye_outlined, color: Colors.white70, size: 13),
                const SizedBox(width: 3),
                Text(viewerCount.toString(),
                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _partyImageFallback() => Container(
    color: const Color(0xFF38234D),
    alignment: Alignment.center,
    child: const Icon(Icons.groups_rounded, color: Colors.white70, size: 30),
  );
}

class RoomGiftTicker extends StatefulWidget {
  const RoomGiftTicker({super.key, required this.text, this.rewardText});
  final String text;
  final String? rewardText;
  @override
  State<RoomGiftTicker> createState() => _RoomGiftTickerState();
}
class _RoomGiftTickerState extends State<RoomGiftTicker> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 650));
  Timer? _holdTimer;
  @override
  void initState() { super.initState(); _startTicker(); }
  @override
  void didUpdateWidget(covariant RoomGiftTicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text || oldWidget.rewardText != widget.rewardText) _startTicker();
  }
  void _startTicker() {
    _holdTimer?.cancel();
    _controller.stop();
    _controller.value = 0;
    unawaited(_controller.forward().then((_) {
      if (!mounted) return;
      _holdTimer = Timer(const Duration(seconds: 5), () {
        if (mounted) unawaited(_controller.reverse());
      });
    }));
  }
  @override
  void dispose() { _holdTimer?.cancel(); _controller.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 48,
    child: LayoutBuilder(builder: (context, constraints) => AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => Transform.translate(
        offset: Offset((constraints.maxWidth + 290) * (1 - _controller.value), 0), child: child),
      child: Align(alignment: Alignment.center, child: Container(
        constraints: const BoxConstraints(maxWidth: 290),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: const Color(0xEE39245A), borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0x889B63FF)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(.24), blurRadius: 10)]),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(widget.text, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white)),
          if (widget.rewardText != null) Text(widget.rewardText!, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFFFFD36A))),
        ]),
      )),
    )),
  );
}

class RoomScreen extends StatefulWidget {
  const RoomScreen({super.key, this.roomId = 'semsema-lobby', this.onMinimized});
  final VoidCallback? onMinimized;
  static bool roomMinimized = false;
  static String minimizedRoomTitle = 'SeMo Chat';
  static String? minimizedRoomImageUrl;
  static VoidCallback? restoreMinimizedRoom;
  static Future<void> Function()? openOwnProfile;
  final String roomId;
  @override
  State<RoomScreen> createState() => _RoomScreenState();
}
class _RoomScreenState extends State<RoomScreen> {
  String get _roomId => widget.roomId;
  final TextEditingController _commentController = TextEditingController();
  final List<Map<String, dynamic>> _roomMessages = [];
  final Map<String, String> _avatarByIdentity = {};
  final Map<String, String> _displayNameByIdentity = {};
  Set<String> _lastParticipantIds = {};
  Timer? _chatRefreshTimer;
  Timer? _roomClockTimer;
  DateTime _roomEnteredAt = DateTime.now();
  RealtimeChannel? _giftChannel;
  String? _giftNotice;
  String? _giftTickerRoomId;
  int? _walletBalance;
  String? _giftTickerName;
  String? _giftTickerMessage;
  String? _giftRewardNotice;
  String? _roomEventTitle;
  String? _roomEventSubtitle;
  bool _showRoomEventBanner = false;
  Timer? _roomEventTimer;
  String? _giftVideoUrl;
  int _giftVideoCount = 1;
  Timer? _giftNoticeTimer;
  Timer? _receivedGiftTimer;
  int _receivedGiftCoins = 0;
  AudioPlayer? _musicPlayer;
  StreamSubscription<PlayerState>? _musicStateSubscription;
  RealtimeChannel? _musicChannel;
  bool _musicChannelReady = false;
  bool _musicPlaying = false;
  double _musicVolume = 0.5;
  bool _personalMusicLoaded = false;
  String? _musicTitle;
  final List<Map<String, String>> _musicPlaylist = [];
  int _currentMusicIndex = -1;
  Room? room;
  void Function()? events;
  bool connecting = true, connected = false, micAllowed = false, micOn = false, micBusy = false, locked = false, isManager = false, micOpenForAll = false;
  bool _hideEntranceEffects = false, _hideGiftEffects = false;
  bool _takeInProgress = false;
  bool _sendingComment = false;
  int seatCount = 20;
  String? _myPublicId, _roomOwnerId, _roomBackgroundUrl;
  String? _roomOwnerName, _roomOwnerPublicId, _roomOwnerAvatarUrl;
  final Map<String, int> _seatByIdentity = {};
  final Set<String> _roomAdminIds = {};
  final Map<String, String> _seatStatusByIdentity = {};
  String title = '𝑺𝒆𝑴𝒐 Management', description = 'غرفة صوتية عالمية';
  String? error;
  bool get _isRoomOwner => _roomOwnerId != null && (room?.localParticipant?.identity.toString() ?? '') == _roomOwnerId;
  bool get _canManageRoom => _isRoomOwner || isManager;

  List<dynamic> get participants {
    final r = room;
    if (r == null) return const [];
    return [if (r.localParticipant != null) r.localParticipant!, ...r.remoteParticipants.values];
  }

  List<dynamic> get seatParticipants {
    final slots = List<dynamic>.filled(seatCount, null);
    final used = <String>{};
    final all = participants;
    bool eligible(dynamic p) {
      final id = p.identity.toString();
      final status = _seatStatusByIdentity[id];
      if (status == 'rejected') return false;
      // A LiveKit publish permission is not proof that a participant took a seat.
      // No participant, including the owner, is seated automatically on entry.
      // A mic seat requires an explicit approved seat assignment.
      return (status == 'approved' || status == 'muted') &&
          _seatByIdentity.containsKey(id);
    }
    for (final p in all) {
      final id = p.identity.toString();
      final number = _seatByIdentity[id];
      if (eligible(p) && number != null && number >= 1 && number <= seatCount && slots[number - 1] == null) {
        slots[number - 1] = p;
        used.add(id);
      }
    }
    for (final p in all) {
      final id = p.identity.toString();
      if (!used.contains(id) && eligible(p)) {
        final free = slots.indexWhere((value) => value == null);
        if (free >= 0) { slots[free] = p; used.add(id); }
      }
    }
    return slots;
  }
  @override
  void initState() {
    super.initState();
    _roomEnteredAt = DateTime.now();
    _roomClockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
    RoomScreen.restoreMinimizedRoom = () {
      if (mounted) setState(() => RoomScreen.roomMinimized = false);
    };
    connectRoom();
  }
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
      final settings = await client.from('rooms').select('title,description,is_locked,mic_seat_count,owner_id,welcome_message').eq('room_id', _roomId).maybeSingle();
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
      _lastParticipantIds = {
        if (liveRoom.localParticipant != null) liveRoom.localParticipant!.identity,        ...liveRoom.remoteParticipants.values.map((p) => p.identity),
      };
      events = liveRoom.events.listen((event) {
        if (!mounted) return;
        if (event is DataReceivedEvent) {
          try {
            final payload = jsonDecode(utf8.decode(event.data));
            if (payload is Map && payload['type'] == 'MIC_INVITE') {
              setState(() => micAllowed = true);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('وصلك دعوة للمايك 💜 اضغط Take للصعود.')),
              );
            } else if (payload is Map && payload['type'] == 'MIC_MUTE_SYNC') {
              // The server sends this only to the selected participant after a manager mutes them.
              // Disable the local microphone so the UI and LiveKit publication state stay in sync.
              unawaited(() async {
                try {
                  await liveRoom.localParticipant?.setMicrophoneEnabled(false);
                  if (mounted) setState(() => micOn = false);
                } catch (error) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('تم طلب كتم المايك لكن تعذر تحديث الجهاز: $error')),
                    );
                  }
                }
              }());
            }
          } catch (_) {}
        }
        if (event is ParticipantPermissionsUpdatedEvent &&
            event.participant.identity == liveRoom.localParticipant?.identity) {
          setState(() {
            micAllowed = event.permissions.canPublish;
            if (!micAllowed) micOn = false;
          });
        }
        final nowIds = {
          if (liveRoom.localParticipant != null) liveRoom.localParticipant!.identity,
          ...liveRoom.remoteParticipants.values.map((p) => p.identity),
        };
        final joined = nowIds.difference(_lastParticipantIds);
        final left = _lastParticipantIds.difference(nowIds);
        if (joined.isNotEmpty || left.isNotEmpty) {
          _lastParticipantIds = nowIds;
          _loadRoomPresence();
        }
        setState(() {});
      });
      await _loadRoomPresence();
      await _loadRoomChat();
      _chatRefreshTimer?.cancel();
      _chatRefreshTimer = Timer.periodic(const Duration(seconds: 4), (_) { _loadRoomChat(); _loadSeatLayout(); _loadRoomBackground(); });
      final giftChannel = client.channel('global-cannon-announcements',
        opts: const RealtimeChannelConfig(private: true));
      giftChannel.onBroadcast(event: 'red_envelope', callback: (payload) {
        final data = payload['payload'] is Map ? payload['payload'] : payload;
        if (data is Map && data['roomId']?.toString() == _roomId && mounted) {
          final totalValue = data['total'];
          final total = totalValue is num ? totalValue.toInt() : 0;
          setState(() {
            _showRoomEventBanner = true;
            _roomEventTitle = '🧧 صندوق عملات وصل!';
            _roomEventSubtitle = total > 0
                ? 'صندوق بقيمة ' + _formatRoomCoins(total) + ' 💎 متاح في الغرفة'
                : 'فيه صندوق عملات جديد في الغرفة';
          });
          _roomEventTimer?.cancel();
          _roomEventTimer = Timer(const Duration(seconds: 30), () {
            if (mounted) setState(() => _showRoomEventBanner = false);
          });
        }
      });
      giftChannel.onBroadcast(event: 'gift_throw', callback: (payload) {
        final raw = payload['payload'] is Map ? payload['payload'] : payload;
        if (raw is! Map || !mounted) return;
        final data = Map<String, dynamic>.from(raw);
        final sourceRoomId = (data['roomId'] ?? data['room_id'])?.toString().trim() ?? '';
        if (sourceRoomId.isEmpty) return;
        final sender = data['senderName'] ?? data['sender_name'] ?? 'عضو';
        final gift = (data['gift'] ?? data['giftName'] ?? data['gift_name'] ?? 'هدية').toString();
        final giftPrice = _giftPriceFromBroadcast(data, gift);
        final countValue = data['count'];
        final giftCount = countValue is num ? countValue.toInt().clamp(1, 177) : 1;
        final recipientName = data['recipientName']?.toString().trim() ?? '';
        final recipientText = recipientName.isNotEmpty ? ' إلى $recipientName' : '';
        final rewardValue = data['luckyReward'];
        final reward = rewardValue is num ? rewardValue.toInt() : 0;
        final isSourceRoom = sourceRoomId == _roomId;
        setState(() {
          _giftTickerRoomId = sourceRoomId;
          _giftTickerName = sender.toString();
          _giftTickerMessage = 'أرسل $gift$recipientText ×$giftCount';
          _giftNotice = giftPrice >= 10000 ? '$_giftTickerName $_giftTickerMessage' : null;
          _giftRewardNotice = giftPrice >= 10000 && reward > 0
              ? '$sender كسب ${_formatCompactCoins(reward)} Xcoins من Lucky' : null;
          if (isSourceRoom) {
            _giftVideoCount = giftCount;
            _giftVideoUrl = _giftVideoFor(gift);
          }
        });
        _giftNoticeTimer?.cancel();
        if (giftPrice >= 10000) {
          _giftNoticeTimer = Timer(const Duration(seconds: 8), () {
            if (mounted) setState(() { _giftNotice = null; _giftRewardNotice = null; });
          });
        }
        if (isSourceRoom) _refreshReceivedGiftCoins();
      });
      _giftChannel = giftChannel;
      giftChannel.subscribe();
      setState(() {
        room = liveRoom; connected = true; connecting = false; micAllowed = data['microphoneAllowed'] == true;
        isManager = data['isManager'] == true;
        micOpenForAll = data['micOpenForAll'] == true;
        _roomOwnerId = settings['owner_id']?.toString();
        title = (settings['title'] as String?)?.trim().isNotEmpty == true ? settings['title'] as String : title;
        description = (settings['description'] as String?) ?? description; locked = isLocked;
        final n = settings['mic_seat_count']; seatCount = n is num ? n.toInt().clamp(1, 30).toInt() : 20;
      });
      await _loadRoomExtras();
      await _setupRoomMusic();
      await _refreshReceivedGiftCoins();
      _receivedGiftTimer?.cancel();
      _receivedGiftTimer = Timer.periodic(const Duration(seconds: 15), (_) => _refreshReceivedGiftCoins());
      // Clear a persisted seat from a previous session so every re-entry starts
      // in the viewer list. Keep the member's approved/rejected/muted status.
      await _callMicControl({'action': 'clear_seat_on_join'});
      if (mounted) setState(() { micAllowed = false; micOn = false; });
      await _loadSeatLayout();
      await _loadRoomAdminIds();
    } catch (e) {
      if (mounted) setState(() { connecting = false; error = e.toString().replaceFirst('Exception: ', ''); });
    }
  }

  Future<void> _loadRoomExtras() async {
    final client = Supabase.instance.client;
    final userId = client.auth.currentUser?.id;
    try {
      if (userId != null) {
        final profile = await client.from('profiles').select('public_id').eq('id', userId).maybeSingle();
        _myPublicId = profile?['public_id']?.toString();
      }
      final ownerId = _roomOwnerId;
      if (ownerId != null && ownerId.isNotEmpty) {
        final results = await Future.wait([
          client.from('profiles').select('public_id').eq('id', ownerId).maybeSingle(),
          client.from('semsema_public_profiles').select('display_name,avatar_url').eq('id', ownerId).maybeSingle(),
        ]);
        final ownerBasic = results[0];
        final ownerPublic = results[1];
        if (mounted) setState(() {
          _roomOwnerPublicId = ownerBasic?['public_id']?.toString();
          _roomOwnerName = ownerPublic?['display_name']?.toString();
          _roomOwnerAvatarUrl = ownerPublic?['avatar_url']?.toString();
        });
      }
      await _loadRoomBackground();
    } catch (_) {}
  }

  Future<void> _loadRoomBackground() async {
    try {
      final background = await Supabase.instance.client.from('room_backgrounds')
        .select('image_url,full_image_url').eq('room_id', _roomId).maybeSingle();
      final url = (background?['full_image_url'] ?? background?['image_url'])?.toString();
      final nextUrl = (url?.isNotEmpty == true) ? url : null;
      if (mounted && nextUrl != _roomBackgroundUrl) {
        setState(() => _roomBackgroundUrl = nextUrl);
      }
    } catch (_) {}
  }

  Future<void> _loadSeatLayout() async {
    if (!connected) return;
    try {
      final localIdentity = room?.localParticipant?.identity;
      final wasOnMicSeat = localIdentity != null && _seatByIdentity.containsKey(localIdentity);
      final result = await _callMicControl({'action': 'seat_layout'});
      final rows = result['seats'];
      final nextSeats = <String, int>{};
      final nextStatuses = <String, String>{};
      if (rows is List) {
        for (final row in rows) {
          if (row is Map && row['user_id'] != null) {
            final id = row['user_id'].toString();
            final status = row['status']?.toString() ?? '';
            nextStatuses[id] = status;
            if (row['seat_number'] is num && (status == 'approved' || status == 'muted')) {
              nextSeats[id] = (row['seat_number'] as num).toInt();
            }
          }
        }
      }
      if (mounted) setState(() {
        _roomOwnerId = result['ownerId']?.toString() ?? _roomOwnerId;
        _seatByIdentity..clear()..addAll(nextSeats);
        _seatStatusByIdentity..clear()..addAll(nextStatuses);
      });
      if (wasOnMicSeat && !nextSeats.containsKey(localIdentity)) {
        await _stopLocalRoomMusicForMicExit();
      }
    } catch (_) {}
  }

  Future<void> _loadRoomAdminIds() async {
    try {
      final result = await _callMicControl({'action': 'get_admins'});
      final admins = result['admins'];
      if (admins is List && mounted) setState(() {
        _roomAdminIds..clear()..addAll(admins.map((id) => id.toString()));
      });
    } catch (_) {}
  }

  Future<void> _loadRoomPresence() async {
    try {
      final result = await Supabase.instance.client.functions.invoke('room-presence',
        body: {'roomIds': [_roomId]});
      final data = result.data;
      final presence = data is Map ? data['presence'] : null;
      final roomData = presence is Map ? presence[_roomId] : null;
      final members = roomData is Map ? roomData['members'] : null;
      if (members is List && mounted) {
        final identities = <String>[];
        setState(() {
          for (final member in members) {
            if (member is! Map || member['id'] == null) continue;
            final id = member['id'].toString();
            identities.add(id);
            final avatar = member['avatar'] ?? member['avatar_url'];
            if (avatar is String && avatar.isNotEmpty) _avatarByIdentity[id] = avatar;
            final displayName = (member['display_name'] ?? member['name'])?.toString().trim();
            if (displayName != null && displayName.isNotEmpty && displayName != 'عضو') {
              _displayNameByIdentity[id] = displayName;
            }
          }
        });
        if (identities.isNotEmpty) {
          try {
            final profiles = await Supabase.instance.client
              .from('semsema_public_profiles')
              .select('id,display_name,avatar_url')
              .inFilter('id', identities);
            if (mounted) setState(() {
              for (final profile in profiles) {
                if (profile['id'] == null) continue;
                final id = profile['id'].toString();
                final name = profile['display_name']?.toString().trim();
                final avatar = profile['avatar_url']?.toString();
                if (name != null && name.isNotEmpty && name != 'عضو') _displayNameByIdentity[id] = name;
                if (avatar != null && avatar.isNotEmpty) _avatarByIdentity[id] = avatar;
              }
            });
          } catch (_) {}
        }
      }
    } catch (_) {}
  }

  Future<void> _loadRoomChat() async {
    if (!connected || room?.localParticipant == null) return;
    try {
      final result = await Supabase.instance.client.functions.invoke('room-wallet',
        body: {'action': 'room_chat_history', 'roomName': _roomId});
      final data = result.data;
      final eventsList = data is Map ? data['events'] : null;
      if (eventsList is List && mounted) {
        setState(() {
          _roomMessages
            ..clear()
            ..addAll(eventsList.whereType<Map>().map((e) => Map<String, dynamic>.from(e))
              .where((e) => e['event_type'] == 'message'));
          if (_roomMessages.length > 60) {
            _roomMessages.removeRange(0, _roomMessages.length - 60);
          }
        });
      }
    } catch (_) {}
  }

  Future<void> _sendRoomComment() async {
    if (_sendingComment) return;
    final message = _commentController.text.trim();
    final local = room?.localParticipant;
    final userId = Supabase.instance.client.auth.currentUser?.id;
    final participantSid = local?.sid.toString().trim() ?? '';
    if (message.isEmpty || local == null || !connected) return;
    FocusManager.instance.primaryFocus?.unfocus();
    if (userId == null || participantSid.isEmpty || participantSid == 'null') {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر تحديد اتصال الغرفة، أعد الاتصال وحاول مرة أخرى.')));
      return;
    }
    setState(() => _sendingComment = true);
    _commentController.clear();
    try {
      final response = await Supabase.instance.client.functions.invoke('room-wallet',
        body: {'action': 'room_chat_log', 'roomName': _roomId,
          'eventType': 'message', 'actorId': userId,
          'actorName': local.name, 'participantSid': participantSid,
          'eventKey': 'flutter-${DateTime.now().microsecondsSinceEpoch}',
          'message': message});
      final data = response.data;
      if (data is! Map || data['ok'] != true) {
        throw Exception(data is Map ? (data['error'] ?? 'تعذر إرسال التعليق') : 'استجابة غير صالحة');
      }
      await _loadRoomChat();
    } catch (e) {
      if (mounted) {
        if (_commentController.text.isEmpty) _commentController.text = message;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر إرسال التعليق: $e')));
      }
    } finally {
      if (mounted) setState(() => _sendingComment = false);
    }
  }

  String _formatCompactCoins(int value) {
    if (value >= 1000000) {
      final text = (value / 1000000).toStringAsFixed(1);
      return '${text.endsWith('.0') ? text.substring(0, text.length - 2) : text}M';
    }
    if (value >= 1000) {
      final text = (value / 1000).toStringAsFixed(1);
      return '${text.endsWith('.0') ? text.substring(0, text.length - 2) : text}K';
    }
    return value.toString();
  }

  Future<void> _refreshReceivedGiftCoins() async {
    if (!connected || !mounted) return;
    try {
      final response = await Supabase.instance.client.functions.invoke('room-wallet',
        body: {'action': 'room_received_gifts', 'roomName': _roomId,
          'since': _roomEnteredAt.toUtc().toIso8601String()});
      final data = response.data;
      if (data is Map && data['totalReceived'] != null && mounted) {
        final total = (data['totalReceived'] as num).toInt();
        if (total != _receivedGiftCoins) setState(() => _receivedGiftCoins = total);
      }
    } catch (_) {}
  }

  Future<void> _setupRoomMusic() async {
    if (_musicChannel != null) return;
    _musicPlayer ??= AudioPlayer();
    await _musicPlayer!.setVolume(_musicVolume);
    _musicStateSubscription ??= _musicPlayer!.playerStateStream.listen((state) {
      if (mounted && _musicPlaying != state.playing) setState(() => _musicPlaying = state.playing);
    });
    final channel = Supabase.instance.client.channel('room-music-$_roomId',
      opts: const RealtimeChannelConfig(private: false));
    channel.onBroadcast(event: 'music_control', callback: (message) {
      final raw = message['payload'] is Map ? message['payload'] as Map : message;
      final data = Map<String, dynamic>.from(raw);
      if (data['roomId']?.toString() != _roomId) return;
      if (data['senderId']?.toString() == Supabase.instance.client.auth.currentUser?.id) return;
      _handleRoomMusicBroadcast(data);
    });
    _musicChannel = channel;
    final ready = Completer<void>();
    channel.subscribe((status, error) {
      if (status == RealtimeSubscribeStatus.subscribed && !ready.isCompleted) ready.complete();
      else if (error != null && !ready.isCompleted) ready.completeError(error);
    });
    try {
      await ready.future.timeout(const Duration(seconds: 10));
      _musicChannelReady = true;
    } catch (_) { _musicChannelReady = false; }
  }

  Future<void> _handleRoomMusicBroadcast(Map<String, dynamic> data) async {
    final action = data['action']?.toString() ?? '';
    final player = _musicPlayer;
    if (player == null) return;
    if (action == 'play') {
      final url = data['url']?.toString() ?? '';
      final title = data['title']?.toString() ?? 'Music';
      if (url.isEmpty) return;
      var index = _musicPlaylist.indexWhere((item) => item['url'] == url);
      if (index < 0) { _musicPlaylist.add({'title': title, 'url': url}); index = _musicPlaylist.length - 1; }
      try {
        await player.setUrl(url);
        await player.play();
        if (mounted) setState(() { _currentMusicIndex = index; _musicTitle = title; _musicPlaying = true; });
      } catch (error) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر تشغيل أغنية الغرفة: $error')));
      }
    } else if (action == 'pause') {
      await player.pause();
    } else if (action == 'resume') {
      await player.play();
    } else if (action == 'stop') {
      await player.stop();
      if (mounted) setState(() => _musicPlaying = false);
    } else if (action == 'seek') {
      final seconds = (data['seconds'] as num?)?.toDouble();
      if (seconds != null) await player.seek(Duration(milliseconds: (seconds * 1000).round()));
    } else if (action == 'volume') {
      final volume = (data['volume'] as num?)?.toDouble();
      if (volume != null) {
        final safeVolume = volume.clamp(0.0, 1.0).toDouble();
        await player.setVolume(safeVolume);
        if (mounted) setState(() => _musicVolume = safeVolume);
      }
    }
  }

  Future<void> _broadcastMusicControl(String action, {String? url, String? title, double? seconds, double? volume}) async {
    if (!_musicChannelReady || _musicChannel == null) await _setupRoomMusic();
    final channel = _musicChannel;
    if (channel == null || !channel.canPush) throw Exception('اتصال Music بالغرفة لسه مش جاهز، حاول مرة تانية.');
    await channel.sendBroadcastMessage(event: 'music_control', payload: {
      'roomId': _roomId, 'senderId': Supabase.instance.client.auth.currentUser?.id ?? '',
      'action': action, if (url != null) 'url': url, if (title != null) 'title': title,
      if (seconds != null) 'seconds': seconds, if (volume != null) 'volume': volume,
    });
  }

  Future<void> _playMusicItem(int index) async {
    if (!_canManageRoom || index < 0 || index >= _musicPlaylist.length) return;
    final item = _musicPlaylist[index];
    final player = _musicPlayer ??= AudioPlayer();
    try {
      await player.setUrl(item['url']!);
      await _broadcastMusicControl('play', url: item['url'], title: item['title']);
      await player.play();
      if (mounted) setState(() { _currentMusicIndex = index; _musicTitle = item['title']; _musicPlaying = true; });
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر تشغيل Music: $error')));
    }
  }

  Future<void> _loadPersonalMusicPlaylist() async {
    if (_personalMusicLoaded) return;
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return;
    try {
      final storage = Supabase.instance.client.storage.from('room-music');
      final files = await storage.list(path: userId);
      final loaded = <Map<String, String>>[];
      for (final file in files) {
        if (file.name.startsWith('.')) continue;
        final storedName = file.name;
        final separator = storedName.indexOf('_');
        final displayName = separator >= 0 && separator + 1 < storedName.length
          ? storedName.substring(separator + 1) : storedName;
        final url = storage.getPublicUrl('$userId/$storedName');
        loaded.add({'title': displayName, 'url': url});
      }
      loaded.sort((a, b) => a['title']!.compareTo(b['title']!));
      if (mounted) setState(() {
        _musicPlaylist
          ..clear()
          ..addAll(loaded);
        _personalMusicLoaded = true;
      });
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر تحميل Playlist المحفوظة: $error')));
    }
  }

  Future<void> _setRoomMusicVolume(double value) async {
    final volume = value.clamp(0.0, 1.0).toDouble();
    _musicVolume = volume;
    await _musicPlayer?.setVolume(volume);
    try { await _broadcastMusicControl('volume', volume: volume); } catch (_) {}
    if (mounted) setState(() {});
  }

  Future<void> _seekRoomMusic(double seconds) async {
    final player = _musicPlayer;
    if (player == null) return;
    final duration = player.duration;
    final target = Duration(milliseconds: (seconds * 1000).round());
    await player.seek(duration == null || target <= duration ? target : duration);
    try { await _broadcastMusicControl('seek', seconds: target.inMilliseconds / 1000); } catch (_) {}
  }

  Future<void> _pickMusicFromDevice() async {
    if (!_canManageRoom) return;
    try {
      final result = await FilePicker.platform.pickFiles(type: FileType.audio, allowMultiple: false, withData: true);
      if (result == null || result.files.isEmpty) return;
      final file = result.files.single;
      final bytes = file.bytes;
      if (bytes == null || bytes.isEmpty) throw Exception('تعذر قراءة ملف الأغنية من الموبايل.');
      if (bytes.length > 30 * 1024 * 1024) throw Exception('حجم الأغنية أكبر من 30 ميجابايت.');
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId == null) throw Exception('سجل دخولك الأول.');
      final ext = (file.extension ?? 'mp3').toLowerCase();
      final mime = switch (ext) {
        'm4a' => 'audio/mp4', 'aac' => 'audio/aac', 'wav' => 'audio/wav',
        'ogg' => 'audio/ogg', 'flac' => 'audio/flac', _ => 'audio/mpeg',
      };
      final safeName = file.name.replaceAll(RegExp(r'[^a-zA-Z0-9._ -]'), '_').replaceAll('/', '_');
      final path = '$userId/${DateTime.now().millisecondsSinceEpoch}_$safeName';
      final storage = Supabase.instance.client.storage.from('room-music');
      await storage.uploadBinary(path, bytes, fileOptions: FileOptions(contentType: mime, upsert: false));
      final url = storage.getPublicUrl(path);
      final existing = _musicPlaylist.indexWhere((item) => item['url'] == url);
      if (existing < 0) _musicPlaylist.add({'title': file.name, 'url': url});
      _personalMusicLoaded = true;
      await _playMusicItem(existing < 0 ? _musicPlaylist.length - 1 : existing);
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر إضافة الأغنية: $error')));
    }
  }

  Future<void> _toggleRoomMusic() async {
    if (!_canManageRoom) return;
    final player = _musicPlayer;
    if (player == null || _currentMusicIndex < 0) return;
    try {
      if (player.playing) {
        await player.pause(); await _broadcastMusicControl('pause');
        if (mounted) setState(() => _musicPlaying = false);
      } else {
        await player.play(); await _broadcastMusicControl('resume');
        if (mounted) setState(() => _musicPlaying = true);
      }
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر التحكم في Music: $error')));
    }
  }

  Future<void> _stopRoomMusic() async {
    if (!_canManageRoom) return;
    try {
      await _musicPlayer?.stop(); await _broadcastMusicControl('stop');
      if (mounted) setState(() => _musicPlaying = false);
    } catch (_) {}
  }

  // Stop playback on this device only when its user leaves the mic seat.
  Future<void> _stopLocalRoomMusicForMicExit() async {
    final player = _musicPlayer;
    if (player == null) return;
    try { await player.stop(); } catch (_) {}
    if (mounted) setState(() => _musicPlaying = false);
  }

  Future<void> _showMusicPanel() async {
    if (!_canManageRoom) return;
    await _setupRoomMusic();
    await _loadPersonalMusicPlaylist();
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context, backgroundColor: _panel, isScrollControlled: true, useSafeArea: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => SizedBox(height: MediaQuery.of(ctx).size.height * .62,
        child: Padding(padding: const EdgeInsets.all(16), child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Text('Music — موسيقى الغرفة', textAlign: TextAlign.center,
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            FilledButton.icon(onPressed: _pickMusicFromDevice,
              icon: const Icon(Icons.library_music_rounded), label: const Text('إضافة أغنية من الموبايل')),
            const SizedBox(height: 8),
            Text(_musicTitle ?? 'لا توجد أغنية تعمل حاليًا',
              textAlign: TextAlign.center, style: const TextStyle(color: _muted, fontSize: 12)),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              IconButton(tooltip: 'تقديم 10 ثواني', onPressed: _musicPlayer == null ? null : () => _seekRoomMusic((_musicPlayer!.position.inSeconds + 10).toDouble()),
                icon: const Icon(Icons.forward_10_rounded)),
              IconButton(onPressed: _currentMusicIndex > 0 ? () => _playMusicItem(_currentMusicIndex - 1) : null,
                icon: const Icon(Icons.skip_previous_rounded)),
              IconButton(onPressed: _currentMusicIndex >= 0 ? _toggleRoomMusic : null,
                icon: Icon(_musicPlaying ? Icons.pause_circle_filled_rounded : Icons.play_circle_fill_rounded, size: 38, color: _purple)),
              IconButton(onPressed: _stopRoomMusic, icon: const Icon(Icons.stop_circle_outlined)),
              IconButton(onPressed: _currentMusicIndex + 1 < _musicPlaylist.length
                ? () => _playMusicItem(_currentMusicIndex + 1) : null, icon: const Icon(Icons.skip_next_rounded)),
              IconButton(tooltip: 'ترجيع 10 ثواني', onPressed: _musicPlayer == null ? null : () => _seekRoomMusic((_musicPlayer!.position.inSeconds - 10).clamp(0, 86400).toDouble()),
                icon: const Icon(Icons.replay_10_rounded)),
            ]),
            Row(children: [
              const Icon(Icons.volume_down_rounded, size: 18, color: _muted),
              Expanded(child: Slider(value: _musicVolume, min: 0, max: 1, onChanged: _setRoomMusicVolume)),
              const Icon(Icons.volume_up_rounded, size: 18, color: _muted),
            ]),
            StreamBuilder<Duration?>(
              stream: _musicPlayer?.positionStream,
              initialData: _musicPlayer?.position ?? Duration.zero,
              builder: (context, snapshot) {
                final position = snapshot.data ?? Duration.zero;
                final duration = _musicPlayer?.duration ?? Duration.zero;
                final max = duration.inMilliseconds > 0 ? duration.inMilliseconds.toDouble() : 1.0;
                return Column(children: [
                  Slider(value: position.inMilliseconds.clamp(0, max.toInt()).toDouble(), min: 0, max: max,
                    onChanged: duration == Duration.zero ? null : (value) => _seekRoomMusic(value / 1000)),
                  Text('${position.inMinutes}:${(position.inSeconds % 60).toString().padLeft(2, '0')} / ${duration.inMinutes}:${(duration.inSeconds % 60).toString().padLeft(2, '0')}',
                    style: const TextStyle(fontSize: 10, color: _muted)),
                ]);
              },
            ),
            const Divider(color: Colors.white24),
            const Text('قائمة التشغيل المشتركة', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            const SizedBox(height: 5),
            Expanded(child: _musicPlaylist.isEmpty
              ? const Center(child: Text('أضف أول أغنية من هاتفك', style: TextStyle(color: _muted)))
              : ListView.builder(itemCount: _musicPlaylist.length, itemBuilder: (context, index) {
                  final item = _musicPlaylist[index];
                  return ListTile(dense: true,
                    leading: Icon(index == _currentMusicIndex ? Icons.equalizer_rounded : Icons.music_note_rounded,
                      color: index == _currentMusicIndex ? _purple : _muted),
                    title: Text(item['title'] ?? 'Music', maxLines: 1, overflow: TextOverflow.ellipsis),
                    onTap: () => _playMusicItem(index));
                })),
          ],
        )),
      ),
    );
  }

  String? _giftVideoFor(String name) {
    const files = {
      'SEMO': 'semo.mp4', 'GIRL': 'girl.mp4', 'girl2': 'girl2.mp4',
      'Galaxy': 'Galaxy.mp4', 'Tiger': 'Tiger.mp4',
    };
    final file = files[name];
    if (file == null) return null;
    return Supabase.instance.client.storage.from('room-effects').getPublicUrl(file);
  }

  Future<void> _shareRoom() async {
    await Share.share('تعال انضم لغرفة $title على SeMo Chat\nرمز الغرفة: $_roomId');
  }

  Future<int?> _loadWalletBalance() async {
    try {
      final response = await Supabase.instance.client.functions.invoke('room-wallet', body: {'action': 'balance', 'roomName': _roomId});
      final data = response.data;
      if (data is Map && data['balance'] is num) {
        final value = (data['balance'] as num).toInt();
        if (mounted) setState(() => _walletBalance = value);
        return value;
      }
    } catch (_) {}
    return _walletBalance;
  }

  int _giftPriceFromBroadcast(Map data, String giftName) {
    final raw = data['giftPrice'] ?? data['gift_price'] ?? data['price'] ?? data['cost'];
    if (raw is num) return raw.toInt();
    const knownPrices = <String, int>{'SEMO': 50000, 'GIRL': 30000, 'girl2': 30000, 'Galaxy': 30000, 'Tiger': 30000, 'ماسة': 500000};
    return knownPrices[giftName] ?? 0;
  }

  Future<void> _openGiftTickerRoom() async {
    final targetRoomId = _giftTickerRoomId?.trim() ?? '';
    if (targetRoomId.isEmpty || targetRoomId == _roomId || !mounted) return;
    await Navigator.of(context).pushReplacement(PageRouteBuilder<void>(opaque: false,
      pageBuilder: (_, __, ___) => RoomScreen(roomId: targetRoomId)));
  }

  Future<void> _showGiftPicker() async {
    var walletBalance = await _loadWalletBalance();
    final online = seatParticipants.where((p) => p != null).toList();
    final gifts = <Map<String, Object>>[
      {'name': 'وردة', 'price': 10, 'icon': Icons.local_florist_rounded, 'category': 'Fire'},
      {'name': 'قلب', 'price': 20, 'icon': Icons.favorite_rounded, 'category': 'Fire'},
      {'name': 'تاج', 'price': 50, 'icon': Icons.workspace_premium_rounded, 'category': 'Fire'},
      {'name': 'نجمة', 'price': 100, 'icon': Icons.star_rounded, 'category': 'Lucky'},
      {'name': 'ماسة', 'price': 500000, 'icon': Icons.diamond_rounded, 'category': 'World'},
      {'name': 'SEMO', 'price': 50000, 'icon': Icons.local_fire_department_rounded, 'category': 'Fire'},
      {'name': 'GIRL', 'price': 30000, 'icon': Icons.auto_awesome_rounded, 'category': 'Fire'},
      {'name': 'girl2', 'price': 30000, 'icon': Icons.favorite_border_rounded, 'category': 'Fire'},
      {'name': 'Galaxy', 'price': 30000, 'icon': Icons.public_rounded, 'category': 'Fire'},
      {'name': 'Tiger', 'price': 30000, 'icon': Icons.pets_rounded, 'category': 'Fire'},
    ];
    var selectedCategory = 'Fire';
    var quantity = 1;
    final selectedRecipients = <String>{};
    final chosen = await showModalBottomSheet<Map<String, Object>>(
      context: context, backgroundColor: _panel, isScrollControlled: true, useSafeArea: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setGiftState) => SizedBox(
        height: MediaQuery.of(ctx).size.height * .84,
        child: SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Text('إرسال هدية', textAlign: TextAlign.center, style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 7),
            Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(color: const Color(0xFF332247), borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFFD36A).withOpacity(.55))),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Icon(Icons.monetization_on_rounded, color: Color(0xFFFFD36A), size: 18),
                const SizedBox(width: 7),
                Text(walletBalance == null ? 'رصيدك: غير متاح' : 'رصيدك: ${_formatRoomCoins(walletBalance)} Xcoins',
                  style: const TextStyle(color: Color(0xFFFFE4A0), fontSize: 13, fontWeight: FontWeight.w800)),
                IconButton(visualDensity: VisualDensity.compact, padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                  onPressed: () async { final fresh = await _loadWalletBalance(); setGiftState(() => walletBalance = fresh); },
                  icon: const Icon(Icons.refresh_rounded, color: Colors.white70, size: 16)),
              ])),
            const SizedBox(height: 8),
            const Text('حدد الأعضاء اللي هترميلهم', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            SizedBox(height: 76, child: online.isEmpty
              ? const Center(child: Text('مفيش أعضاء على المايك حاليًا.', style: TextStyle(color: _muted, fontSize: 11)))
              : SingleChildScrollView(child: Wrap(spacing: 6, runSpacing: 2, children: online.map<Widget>((p) {
                  final id = p.identity.toString();
                  final rawName = p.name?.toString().trim() ?? '';
                  final name = rawName.isNotEmpty && rawName != 'عضو' ? rawName : (_displayNameByIdentity[id] ?? 'عضو');
                  final selected = selectedRecipients.contains(id);
                  return FilterChip(selected: selected, label: Text(name, style: const TextStyle(fontSize: 10)),
                    onSelected: (value) => setGiftState(() {
                      if (value) { selectedRecipients.add(id); } else { selectedRecipients.remove(id); }
                    }),
                    selectedColor: _purple.withOpacity(.45), checkmarkColor: Colors.white,
                    backgroundColor: const Color(0xFF302344),
                    side: BorderSide(color: selected ? _purple : Colors.white12), visualDensity: VisualDensity.compact);
                }).toList()))),
            Row(children: [
              const Expanded(child: Text('عدد الهدايا الإجمالي', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold))),
              Text('المحدد: ${selectedRecipients.length}', style: const TextStyle(fontSize: 10, color: _muted)),
            ]),
            const SizedBox(height: 5),
            Wrap(spacing: 7, children: [1, 10, 33, 77, 177].map((amount) => ChoiceChip(
              label: Text('$amount', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
              selected: quantity == amount, onSelected: (_) => setGiftState(() => quantity = amount),
              selectedColor: _purple.withOpacity(.5), backgroundColor: const Color(0xFF302344),
              side: BorderSide(color: quantity == amount ? _purple : Colors.white12), visualDensity: VisualDensity.compact,
            )).toList()),
            const SizedBox(height: 10),
            Row(children: ['Fire', 'Lucky', 'Country', 'VIP', 'Customized'].map((category) => Expanded(
              child: Padding(padding: const EdgeInsets.symmetric(horizontal: 2), child: InkWell(
                borderRadius: BorderRadius.circular(10), onTap: () => setGiftState(() => selectedCategory = category),
                child: Container(padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 2),
                  decoration: BoxDecoration(color: selectedCategory == category ? _purple.withOpacity(.35) : const Color(0xFF302344),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: selectedCategory == category ? _purple : Colors.white12)),
                  alignment: Alignment.center,
                  child: Text(category, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: selectedCategory == category ? Colors.white : _muted))),
              )),
            )).toList()),
            const SizedBox(height: 6),
            Expanded(child: gifts.where((gift) => gift['category'] == selectedCategory).isEmpty
              ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(selectedCategory == 'Customized' ? Icons.auto_awesome_rounded : Icons.card_giftcard_rounded, color: _purple, size: 38),
                  const SizedBox(height: 10),
                  Text(selectedCategory == 'Customized' ? 'قسم الهدايا المخصصة جاهز — هتظهر هداياك المخصصة هنا.' : 'القسم ده مفيهوش هدايا مضافة حاليًا.',
                    textAlign: TextAlign.center, style: const TextStyle(color: _muted, fontSize: 12)),
                ]))
              : GridView.count(padding: const EdgeInsets.only(top: 4), crossAxisCount: 3, childAspectRatio: .82,
                  children: gifts.where((gift) => gift['category'] == selectedCategory).map((gift) => GiftPanelItem(
                    name: gift['name'] as String,
                    imageUrl: '',
                    fallbackIcon: gift['icon'] as IconData,
                    price: (gift['price'] as num).toInt(),
                    onTap: () {
                      if (selectedRecipients.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('حدد عضوًا واحدًا على الأقل الأول.')));
                        return;
                      }
                      Navigator.pop(ctx, gift);
                    },
                  )).toList())),
            const SizedBox(height: 4),
            Text('سيتم توزيع $quantity هدية بالتساوي على الأعضاء المحددين.',
              textAlign: TextAlign.center, style: const TextStyle(fontSize: 10, color: _muted)),
          ]),
        )),
      )),
    );
    if (chosen == null || !mounted || selectedRecipients.isEmpty) return;
    try {
      final recipientIds = selectedRecipients.toList();
      final items = List.generate(quantity, (index) => {'recipientIdentity': recipientIds[index % recipientIds.length]});
      final response = await Supabase.instance.client.functions.invoke('room-wallet', body: {
        'action': 'gift_batch', 'roomName': _roomId, 'giftName': chosen['name'], 'items': items,
      });
      final data = response.data;
      if (data is! Map || data['error'] != null || data['ok'] == false) {
        throw Exception(data is Map ? (data['error'] ?? 'تعذر إرسال الهدية') : 'استجابة غير صالحة');
      }
      final newBalance = data['balance'];
      if (newBalance is num && mounted) setState(() => _walletBalance = newBalance.toInt());
      // The database trigger broadcasts the committed gift batch to everyone
      // in this room, including the sender, with the actual recipient names/count.
      await _refreshReceivedGiftCoins();
        final local = room?.localParticipant;
        final userId = Supabase.instance.client.auth.currentUser?.id;
        final participantSid = local?.sid.toString().trim() ?? '';
        if (userId != null && participantSid.isNotEmpty && participantSid != 'null') {
          try {
            final chatResponse = await Supabase.instance.client.functions.invoke('room-wallet', body: {
              'action': 'room_chat_log', 'roomName': _roomId,
              'eventType': 'message', 'actorId': userId,
              'actorName': local?.name ?? '', 'participantSid': participantSid,
              'eventKey': 'gift-batch-${DateTime.now().microsecondsSinceEpoch}',
              'message': 'أرسل ${chosen['name']} ×$quantity',
            });
            final chatData = chatResponse.data;
            if (chatData is! Map || chatData['ok'] != true) throw Exception('تعذر تسجيل رسالة الهدية');
            await _loadRoomChat();
          } catch (_) {
            if (mounted) setState(() => _roomMessages.add({
              'event_type': 'message', 'actor_name': local?.name ?? 'أنت',
              'message': 'أرسل ${chosen['name']} ×$quantity',
            }));
          }
        }
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم إرسال $quantity هدية بنجاح.')));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('فشل إرسال الهدية: $error')));
    }
  }

  Future<void> showAdminRoomSettings() async {
    if (!_canManageRoom) return;
    if (!_isRoomOwner) {
      await showModalBottomSheet<void>(context: context, backgroundColor: _panel,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
        builder: (ctx) => SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('إعدادات الأدمن', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            _roomSettingRow('Clear Text', 'مسح رسائل شات الغرفة للجميع', Icons.cleaning_services_rounded, () {
              Navigator.pop(ctx); _clearRoomText();
            }),
            _roomSettingRow('Visual Effect ✨', 'إخفاء الدخوليات والهدايا عندك', Icons.visibility_off_rounded, () {
              Navigator.pop(ctx); _showVisualEffectOptions();
            }),
            _roomSettingRow('Sound Effect', 'إعداد مؤثرات الصوت', Icons.graphic_eq_rounded, () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('إعداد مؤثرات الصوت غير متاح حاليًا.')));
            }),
          ]))),
      );
      return;
    }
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
          _roomSettingRow('تغيير خلفية الغرفة', 'اختيار صورة من جهازك', Icons.wallpaper_outlined, () {
            Navigator.pop(ctx);
            showRoomBackgroundPicker();
          }),
          const Divider(color: Color(0x554F3470)),
          _roomSettingRow('Clear Text', 'مسح رسائل شات الغرفة للجميع', Icons.cleaning_services_rounded, () {
            Navigator.pop(ctx); _clearRoomText();
          }),
          _roomSettingRow('Game Center', 'فتح مركز الألعاب', Icons.sports_esports_rounded, () {
            Navigator.pop(ctx); _openGameCenter();
          }),
          _roomSettingRow('Voice Effect', 'أصوات الغرفة — إضافة الأصوات لاحقاً', Icons.graphic_eq_rounded, () {
            Navigator.pop(ctx);
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('قسم Voice Effect جاهز لإضافة الأصوات التي ستحددها.')));
          }),
          _roomSettingRow('Visual Effect ✨', 'إخفاء الدخوليات والهدايا عندك', Icons.visibility_off_rounded, () {
            Navigator.pop(ctx); _showVisualEffectOptions();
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

  Future<void> showRoomBackgroundPicker() async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return;
    try {
      final file = await ImagePicker().pickImage(source: ImageSource.gallery,
        imageQuality: 88, maxWidth: 2200, maxHeight: 2200);
      if (file == null || !mounted) return;
      final extension = file.name.toLowerCase().split('.').last;
      const mimeTypes = {'jpg': 'image/jpeg', 'jpeg': 'image/jpeg', 'png': 'image/png', 'webp': 'image/webp'};
      final mimeType = mimeTypes[extension];
      if (mimeType == null) throw Exception('اختار صورة JPG أو PNG أو WEBP.');
      final bytes = await file.readAsBytes();
      if (bytes.length > 8 * 1024 * 1024) throw Exception('حجم الصورة أكبر من 8 ميجابايت.');
      final client = Supabase.instance.client;
      final old = await client.from('room_backgrounds').select('storage_path,full_storage_path')
        .eq('room_id', _roomId).maybeSingle();
      final path = '$_roomId/$userId/${DateTime.now().millisecondsSinceEpoch}.$extension';
      await client.storage.from('room-backgrounds').uploadBinary(path, bytes,
        fileOptions: FileOptions(contentType: mimeType, upsert: false));
      final publicUrl = client.storage.from('room-backgrounds').getPublicUrl(path);
      await client.from('room_backgrounds').upsert({
        'room_id': _roomId, 'image_url': publicUrl, 'storage_path': path,
        'full_image_url': publicUrl, 'full_storage_path': path,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
      if (mounted) setState(() => _roomBackgroundUrl = publicUrl);
      final oldPaths = <String>{
        if (old?['storage_path'] is String) old!['storage_path'] as String,
        if (old?['full_storage_path'] is String) old!['full_storage_path'] as String,
      }..remove(path);
      if (oldPaths.isNotEmpty) {
        try { await client.storage.from('room-backgrounds').remove(oldPaths.toList()); } catch (_) {}
      }
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم تحديث خلفية الغرفة بنجاح.')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر رفع خلفية الغرفة: $e')));
    }
  }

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
          padding: EdgeInsets.fromLTRB(16, 8, 16, 18 + MediaQuery.of(ctx).viewInsets.bottom),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(children: [Expanded(child: Text(title,
              style: const TextStyle(color: _pink, fontWeight: FontWeight.w600))),
              IconButton(onPressed: saving ? null : () => Navigator.pop(ctx),
                icon: const Icon(Icons.close))]),
            Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(8)),
              child: const Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.lock, size: 15), SizedBox(width: 6), Text('غرفة خاصة', style: TextStyle(fontSize: 12))])),
            const SizedBox(height: 14),
            const Align(alignment: AlignmentDirectional.centerStart,
              child: Text('كلمة مرور الغرفة', style: TextStyle(fontSize: 13))),
            const SizedBox(height: 8),
            TextField(controller: controller, autofocus: true, keyboardType: TextInputType.number,
              maxLength: 6, obscureText: true, textAlign: TextAlign.start,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(hintText: 'أدخل كلمة مرور من 1 إلى 6 أرقام',
                filled: true, fillColor: const Color(0xFF302344),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none))),
            const SizedBox(height: 10),
            SizedBox(width: double.infinity, child: FilledButton(
              onPressed: saving ? null : () async {
                final pass = controller.text.trim();
                if (!RegExp(r'^\d{1,6}$').hasMatch(pass)) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('أدخل كلمة مرور رقمية من 1 إلى 6 أرقام.')));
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
                    const SnackBar(content: Text('تم إرسال كلمة المرور للخادم.')));
                } catch (e) {
                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(                    SnackBar(content: Text('تعذر تغيير كلمة المرور: $e')));
                } finally {
                  if (ctx.mounted) refresh(() => saving = false);
                }
              },
              child: saving ? const SizedBox(width: 18, height: 18,
                child: CircularProgressIndicator(strokeWidth: 2)) : const Text('تأكيد'),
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
      builder: (sheetContext) => SafeArea(child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [const Spacer(), const Text('وضع المقاعد',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const Spacer(), IconButton(onPressed: () => Navigator.pop(sheetContext),
              icon: const Icon(Icons.close))]),
          ...[8, 12, 16].map((count) => ListTile(
            title: Text('$count مقعد'),
            trailing: seatCount == count ? const Icon(Icons.check_circle, color: _pink) : const Icon(Icons.chevron_right),
            onTap: () async {
              try {
                final result = await Supabase.instance.client.from('rooms')
                  .update({'mic_seat_count': count}).eq('room_id', _roomId)
                  .select('room_id').maybeSingle();
                if (result == null) throw Exception('لا توجد صلاحية لتعديل إعدادات الغرفة.');
                if (mounted) setState(() => seatCount = count);
                if (sheetContext.mounted) Navigator.pop(sheetContext);
              } catch (e) {
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('تعذر حفظ وضع المقاعد: $e')));
              }
            })),
        ]),
      )),
    );
  }

  Future<void> toggleMic() async {
    final liveRoom = room;
    final local = liveRoom?.localParticipant;
    final identity = local?.identity;
    if (liveRoom == null || local == null || !connected || micBusy ||
        identity == null || !_seatByIdentity.containsKey(identity)) return;
    final next = !micOn;
    // Muting must remain available even if LiveKit refreshes publish permission.
    if (next && !micAllowed && !local.permissions.canPublish) return;
    setState(() => micBusy = true);
    try {
      await local.setMicrophoneEnabled(next);
      if (next) {
        // Start the Android foreground service while the app is visible so
        // Android can keep the LiveKit microphone session alive in background.
        try {
          await const MethodChannel('semo/room_audio').invokeMethod<bool>('start');
        } catch (_) {
          // The in-room microphone remains usable even if the notification service
          // cannot start on a device with restricted background permissions.
        }
      }
      if (mounted) setState(() => micOn = next);
    } catch (e) { if (mounted) setState(() => error = 'تعذر تغيير حالة المايك: $e'); }
    finally { if (mounted) setState(() => micBusy = false); }
  }

  Future<void> _takeMicAtSeat(int seatNumber) async {
    if (!connected || micBusy || _takeInProgress || room?.localParticipant == null) return;
    _takeInProgress = true;
    final local = room!.localParticipant!;
    final myIdentity = local.identity;
    final hasSavedMicApproval = _seatStatusByIdentity[myIdentity] == 'approved';
    final previousSeat = _seatByIdentity[myIdentity];
    final previousStatus = _seatStatusByIdentity[myIdentity];
    try {
      final isRoomOwner = myIdentity == _roomOwnerId;
      if (micAllowed || isManager || micOpenForAll || hasSavedMicApproval || isRoomOwner) {
        // Optimistically render the selected seat immediately. The server save
        // and LiveKit audio permission are confirmed independently in background.
        if (mounted) {
          setState(() {
            _seatByIdentity[myIdentity] = seatNumber;
            _seatStatusByIdentity[myIdentity] = 'approved';
            micAllowed = true;
          });
        }
        final move = await _callMicControl({
          'action': 'move_seat',
          'seatNumber': seatNumber,
          'targetIdentity': myIdentity,
          'displayName': local.name,
        });
        if (move['seatNumber'] != seatNumber) {
          throw Exception('السيرفر لم يؤكد رقم المايك المطلوب.');
        }
        // Refresh without blocking the visible seat update.
        unawaited(_loadSeatLayout());

        // Audio permission can arrive after the seat is already visible.
        var attempts = 0;
        while (mounted && !local.permissions.canPublish && attempts < 20) {
          await Future<void>.delayed(const Duration(milliseconds: 150));
          attempts++;
        }
        if (local.permissions.canPublish && !micOn) {
          try { await toggleMic(); } catch (_) {}
        }
        if (mounted) setState(() {});
      } else {
        await _callMicControl({'action': 'request', 'seatNumber': seatNumber,
          'displayName': local.name});
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم إرسال طلب الصعود للمايك إلى إدارة الغرفة.')));
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          if (previousSeat == null) {
            _seatByIdentity.remove(myIdentity);
          } else {
            _seatByIdentity[myIdentity] = previousSeat;
          }
          if (previousStatus == null) {
            _seatStatusByIdentity.remove(myIdentity);
          } else {
            _seatStatusByIdentity[myIdentity] = previousStatus;
          }
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر تنفيذ Take: $e')));
      }
    } finally {
      _takeInProgress = false;
    }
  }

  Future<void> _leaveMicSeat() async {
    final local = room?.localParticipant;
    final identity = local?.identity;
    if (!connected || local == null || identity == null) return;
    final previousSeatNumber = _seatByIdentity[identity];

    // Remove the local seat immediately so the user is visibly returned to
    // viewers, and prevent the room mic button from re-enabling publication.
    if (mounted) {
      setState(() {
        _seatByIdentity.remove(identity);
        _seatStatusByIdentity.remove(identity);
        micAllowed = false;
        micOn = false;
      });
    }
    try { await local.setMicrophoneEnabled(false); } catch (_) {}
    await _stopLocalRoomMusicForMicExit();

    try {
      await _callMicControl({
        'action': 'leave_mic',
        'targetIdentity': identity,
        if (previousSeatNumber != null) 'seatNumber': previousSeatNumber,
      });
    } catch (_) {
      // Compatibility fallback for servers that expose the join-cleanup action.
      try { await _callMicControl({'action': 'clear_seat_on_join'}); } catch (_) {}
    }

    // Clear local state again after the server response; refresh the other seats.
    if (mounted) {
      setState(() {
        _seatByIdentity.remove(identity);
        _seatStatusByIdentity.remove(identity);
        micAllowed = false;
        micOn = false;
      });
    }
    unawaited(_loadSeatLayout());
  }

  Future<Map<String, dynamic>> _callMicControl(Map<String, dynamic> payload) async {
    final response = await Supabase.instance.client.functions.invoke(
      'mic-control',
      body: {'roomName': _roomId, ...payload},
    );
    final data = response.data;
    if (data is! Map || data['ok'] != true) {
      throw Exception(data is Map
          ? (data['error'] ?? 'لم يتم تنفيذ أمر المايك.')
          : 'استجابة غير صالحة من الخادم.');
    }
    return Map<String, dynamic>.from(data);
  }

  Future<void> _manageSeatAction({
    required String action,
    required dynamic target,
    required int seatNumber,
  }) async {
    if (target == null || target.identity == room?.localParticipant?.identity) return;
    if (!isManager) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الأمر ده متاح للمالك أو الأدمن فقط.')),
      );
      return;
    }
    try {
      final result = await _callMicControl({
        'action': action,
        'targetIdentity': target.identity.toString(),
        if (action == 'set_seat_mute' || action == 'approve') 'seatNumber': seatNumber,
        if (action == 'set_seat_mute') 'muted': true,
      });
      if (!mounted) return;
      final message = action == 'approve'
          ? 'تم إرسال دعوة المايك للعضو.'
          : action == 'revoke'
              ? 'تم تنزيل العضو من صلاحية المايك.'
              : 'تم كتم المايك.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      if (result['online'] == false && action == 'approve') {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('العضو غير متصل حاليًا؛ لم تصل الدعوة الآن.')),
        );
      }
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر تنفيذ الأمر: $e')),
      );
    }
  }
  Widget setting(String label, String value) => Padding(padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(children: [Expanded(child: Text(value, textAlign: TextAlign.left)), const SizedBox(width: 10), Text(label, style: const TextStyle(color: _muted))]));
  Future<void> _clearRoomText() async {
    try {
      final result = await Supabase.instance.client.functions.invoke('room-wallet',
        body: {'action': 'room_chat_clear', 'roomName': _roomId});
      final data = result.data;
      if (data is! Map || data['ok'] != true) throw Exception(data is Map ? data['error'] ?? 'فشل المسح' : 'استجابة غير صالحة');
      await _loadRoomChat();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم مسح شات الغرفة للجميع.')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر مسح الشات: $e')));
    }
  }

  void _openGameCenter() {
    RoomScreen.roomMinimized = true;
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => const HomeWebViewScreen(openGameCenter: true)));
  }

  Future<void> _showVisualEffectOptions() async {
    await showModalBottomSheet<void>(context: context, backgroundColor: _panel,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(builder: (ctx, setSheetState) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Padding(padding: EdgeInsets.all(16), child: Text('Visual Effect ✨', style: TextStyle(fontWeight: FontWeight.bold))),
        SwitchListTile(title: const Text('إخفاء الدخوليات عندي'), value: _hideEntranceEffects,
          onChanged: (v) { setSheetState(() => _hideEntranceEffects = v); if (mounted) setState(() => _hideEntranceEffects = v); }),
        SwitchListTile(title: const Text('إخفاء الهدايا المرمية عندي'), value: _hideGiftEffects,
          onChanged: (v) { setSheetState(() => _hideGiftEffects = v); if (mounted) setState(() => _hideGiftEffects = v); }),
        const Padding(padding: EdgeInsets.all(12), child: Text('الإخفاء محلي على جهازك فقط.', style: TextStyle(color: _muted, fontSize: 11))),
      ]))),
    );
  }

  void showSettings() => showDialog<void>(context: context, builder: (ctx) => AlertDialog(
    backgroundColor: _panel, title: const Text('إعدادات الغرفة'),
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
  Future<void> _showRoomExitOptions() async {
    final choice = await showModalBottomSheet<String>(context: context, backgroundColor: _panel,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Padding(padding: EdgeInsets.all(16), child: Text('إغلاق الغرفة', style: TextStyle(fontWeight: FontWeight.bold))),
        ListTile(leading: const Icon(Icons.picture_in_picture_alt_rounded, color: _purple),
          title: const Text('تصغير الغرفة'), subtitle: const Text('ستظهر فقاعة الغرفة فوق التطبيقات الأخرى مع استمرار الصوت'),
          onTap: () => Navigator.pop(ctx, 'minimize')),
        ListTile(leading: const Icon(Icons.logout_rounded, color: Colors.redAccent),
          title: const Text('خروج من الغرفة'), onTap: () => Navigator.pop(ctx, 'leave')),
        const SizedBox(height: 8),
      ])));
    if (choice == 'leave') await leave();
    if (choice == 'minimize' && mounted) {
      await _minimizeRoomToHome();
    }
  }

  Future<void> _minimizeRoomToHome() async {
    if (!mounted || !connected || RoomScreen.roomMinimized) return;
    if (micOn) {
      try { await const MethodChannel('semo/room_audio').invokeMethod<bool>('start'); }
      catch (error) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر استمرار صوت الغرفة بالخلفية: $error')));
        return;
      }
    }
    RoomScreen.minimizedRoomTitle = title;
    RoomScreen.minimizedRoomImageUrl = _roomBackgroundUrl ?? _roomOwnerAvatarUrl;
    // Keep the room route mounted for LiveKit, without an overlay covering home controls.
    if (mounted) {
      setState(() => RoomScreen.roomMinimized = true);
      widget.onMinimized?.call();
      // Push a fresh interactive home page above the still-mounted room.
      // The old approach left a transparent room route on top of the WebView,
      // which could block touches and caused duplicate room joins.
      await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => const HomeWebViewScreen(),
      ));
    }
  }

  Future<void> leave() async {
    RoomScreen.roomMinimized = false;
    try { await const MethodChannel('semo/room_bubble').invokeMethod<void>('hide'); } catch (_) {}
    try {
      await const MethodChannel('semo/room_audio').invokeMethod<bool>('stop');
    } catch (_) {}
    try { await room?.disconnect(); } catch (_) {}
    if (mounted) Navigator.of(context).pop();
  }
  Widget seat(int i) {
    final list = seatParticipants, p = i < list.length ? list[i] : null;
    final mine = p != null && room?.localParticipant?.identity == p.identity;
    final occupied = p != null;
    final canSpeak = p != null && p.permissions.canPublish;
    final speaking = canSpeak && p.isSpeaking == true;
    final participantIdentity = occupied ? p.identity.toString() : '';
    final participantName = occupied ? p.name?.toString().trim() : null;
    final resolvedName = (participantName != null && participantName.isNotEmpty && participantName != 'عضو')
      ? participantName : _displayNameByIdentity[participantIdentity];
    final displayName = !occupied ? '' : (resolvedName?.isNotEmpty == true ? resolvedName! : '');
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      // Open the action sheet for empty and occupied seats alike. Taking a
      // seat must always be an explicit user action, never an automatic tap side effect.
      onTap: () => showSeatActions(i),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(height: 66.5, child: Center(child: Stack(alignment: Alignment.center, children: [
        Container(
          width: 53.0, height: 53.0,
          decoration: BoxDecoration(shape: BoxShape.circle,
            border: Border.all(color: speaking ? const Color(0xFF55E6A5) : _purple, width: 1.5))),
        Container(width: 47.9, height: 47.9,
          decoration: BoxDecoration(shape: BoxShape.circle,
            gradient: !occupied ? null : const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [Color(0xFF9C5CEB), Color(0xFF4B2C79)]),
            color: !occupied ? const Color(0xFF2A2039) : null,
            border: Border.all(color: mine ? const Color(0xFFFFD36A) : const Color(0xFFB98AFF), width: 1.5)),
          child: !occupied ? const Icon(Icons.mic_none_rounded, color: _muted, size: 24)
            : GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => showMemberMiniProfile(p),
                child: ClipOval(child: _avatarByIdentity[p.identity] != null
                  ? Image.network(_avatarByIdentity[p.identity]!, fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(Icons.person_rounded, color: Colors.white, size: 27))
                  : const Icon(Icons.person_rounded, color: Colors.white, size: 27)))),
        if (occupied && (!canSpeak || (mine && !micOn)))
          Positioned(right: 1, bottom: 1, child: Container(width: 21, height: 21,
            decoration: BoxDecoration(color: const Color(0xFF28152F), shape: BoxShape.circle,
              border: Border.all(color: _pink, width: 1.2)),
            child: const Icon(Icons.mic_off_rounded, size: 12, color: Colors.white))),
        if (canSpeak && mine && micOn)
          const Positioned(right: 1, bottom: 1, child: CircleAvatar(radius: 10,
            backgroundColor: Color(0xFF321C4C), child: Icon(Icons.mic_rounded, size: 12, color: Colors.white))),
      ]))),
      const SizedBox(height: 2),
      if (occupied) Column(mainAxisSize: MainAxisSize.min, children: [
        Container(constraints: const BoxConstraints(maxWidth: 76),
          child: Text(displayName, maxLines: 1, overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 10, fontWeight: mine ? FontWeight.bold : FontWeight.w500, color: Colors.white))),
        if (mine) Text('🎁 ${_formatCompactCoins(_receivedGiftCoins)}',
          style: const TextStyle(fontSize: 9, color: Color(0xFFFFD36A), fontWeight: FontWeight.bold)),
      ]),
    ]),
    );
  }

  Future<void> _showTextInvitePicker(int seatNumber) async {
    if (!isManager) return;
    final seatedIds = seatParticipants.whereType<dynamic>()
      .map((p) => p.identity.toString()).toSet();
    final viewers = participants.where((p) =>
      p.identity != room?.localParticipant?.identity &&
      !seatedIds.contains(p.identity.toString())).toList();
    if (viewers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('مفيش أعضاء في قائمة المشاهدين لدعوتهم للمايك.')),
      );
      return;
    }
    await showModalBottomSheet<void>(
      context: context, backgroundColor: _panel, isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(child: SizedBox(
        height: 320,
        child: Column(children: [
          const Padding(padding: EdgeInsets.all(14),
            child: Text('اختار العضو اللي هتدعوه للمايك',
              style: TextStyle(fontWeight: FontWeight.bold))),
          Expanded(child: ListView.builder(
            itemCount: viewers.length,
            itemBuilder: (_, i) {
              final member = viewers[i];
              final name = member.name?.toString().trim().isNotEmpty == true
                ? member.name.toString() : 'عضو';
              return ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFF493263),
                  child: Icon(Icons.person, color: Colors.white)),
                title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: const Icon(Icons.mic_rounded, color: _purple),
                onTap: () {
                  Navigator.pop(ctx);
                  _manageSeatAction(action: 'approve', target: member, seatNumber: seatNumber);
                },
              );
            },
          )),
        ]),
      )),
    );
  }

  Future<void> showOwnerMiniProfile() async {
    final name = (_roomOwnerName?.trim().isNotEmpty == true)
        ? _roomOwnerName!.trim() : 'صاحب الغرفة';
    final avatar = (_roomOwnerAvatarUrl?.trim().isNotEmpty == true)
        ? NetworkImage(_roomOwnerAvatarUrl!) as ImageProvider : null;
    await showModalBottomSheet<void>(
      context: context, isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => FractionallySizedBox(
        heightFactor: .72,
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
          child: ProfileMiniCard(
            name: name,
            uid: _roomOwnerPublicId == null ? 'ID: —' : 'ID: $_roomOwnerPublicId',
            avatar: avatar,
            roleLabel: 'صاحب الغرفة',
            backgroundColor: _panel,
            bottomActions: MemberUserActionRow(
              visible: true,
              onChat: () => Navigator.pop(sheetContext),
              onFollow: () => Navigator.pop(sheetContext),
              onRemind: () => Navigator.pop(sheetContext),
              onGift: () { Navigator.pop(sheetContext); _showGiftPicker(); },
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _kickMember(dynamic member) async {
    if (!_canManageRoom) return;
    final targetIdentity = member.identity?.toString() ?? '';
    if (targetIdentity.isEmpty || targetIdentity == _roomOwnerId || _roomAdminIds.contains(targetIdentity)) return;
    final name = member.name?.toString().trim().isNotEmpty == true ? member.name.toString().trim() : 'العضو';
    final duration = await showModalBottomSheet<int>(
      context: context, backgroundColor: _panel,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Padding(padding: EdgeInsets.all(16), child: Text('مدة الطرد من الغرفة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
        ListTile(leading: const Icon(Icons.hourglass_bottom_rounded), title: const Text('ساعة واحدة'), onTap: () => Navigator.pop(ctx, 60)),
        ListTile(leading: const Icon(Icons.schedule_rounded), title: const Text('3 ساعات'), onTap: () => Navigator.pop(ctx, 180)),
        ListTile(leading: const Icon(Icons.event_rounded), title: const Text('24 ساعة'), onTap: () => Navigator.pop(ctx, 1440)),
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
      ])),
    );
    if (duration == null || !mounted) return;
    try {
      await _callMicControl({'action': 'kick_member', 'targetIdentity': targetIdentity, 'durationMinutes': duration});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم طرد $name من الغرفة لمدة ${duration == 60 ? 'ساعة' : duration == 180 ? '3 ساعات' : '24 ساعة'}.')));
      }
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر طرد العضو: $error')));
    }
  }

  Future<void> _chatWithMember(dynamic member) async {
    final targetId = member.identity.toString();
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null || targetId == userId) return;
    final controller = TextEditingController();
    final message = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
      backgroundColor: _panel, title: Text('مراسلة ${member.name ?? 'عضو'}'),
      content: TextField(controller: controller, autofocus: true, maxLines: 3, minLines: 1,
        decoration: const InputDecoration(hintText: 'اكتب رسالتك')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()), child: const Text('إرسال')),
      ],
    ));
    controller.dispose();
    if (message == null || message.isEmpty) return;
    try {
      await Supabase.instance.client.from('direct_messages').insert({'sender_id': userId, 'receiver_id': targetId, 'body': message});
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم إرسال الرسالة الخاصة.')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر الإرسال. قد يلزم قبول الصداقة أولاً: $e')));
    }
  }

  Future<void> _followMember(dynamic member) async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    final targetId = member.identity.toString();
    if (userId == null || targetId == userId) return;
    try {
      await Supabase.instance.client.from('user_follows').upsert({'follower_id': userId, 'followed_id': targetId},
        onConflict: 'follower_id,followed_id', ignoreDuplicates: true);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('بدأت متابعة ${member.name ?? 'العضو'}')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذرت المتابعة: $e')));
    }
  }

  Future<void> _remindMember(dynamic member) async {
    final name = member.name?.toString().trim().isNotEmpty == true ? member.name.toString().trim() : 'عضو';
    _commentController.text = '@$name ';
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم وضع المنشن في مربع الشات. اضغط إرسال لنشره للجميع.')));
  }

  Future<void> _showRoomMembers() async {
    final current = participants.where((member) => member != null).toList();
    await showModalBottomSheet<void>(
      context: context, isScrollControlled: true, backgroundColor: _panel,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => SafeArea(child: SizedBox(
        height: MediaQuery.of(ctx).size.height * .62,
        child: Column(children: [
          Padding(padding: const EdgeInsets.all(16),
            child: Text('الأشخاص الموجودون في الغرفة (${current.length})',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
          Expanded(child: current.isEmpty
            ? const Center(child: Text('لا يوجد أعضاء في الغرفة حاليًا.'))
            : ListView.builder(itemCount: current.length, itemBuilder: (_, index) {
                final member = current[index];
                final identity = member.identity?.toString() ?? '';
                final name = member.name?.toString().trim();
                final avatar = _avatarByIdentity[identity];
                return ListTile(
                  leading: CircleAvatar(backgroundImage: avatar != null && avatar.isNotEmpty ? NetworkImage(avatar) : null,
                    child: avatar == null || avatar.isEmpty ? const Icon(Icons.person_rounded) : null),
                  title: Text(name == null || name.isEmpty ? 'عضو' : name),
                  subtitle: Text(identity == room?.localParticipant?.identity ? 'أنت' : (_seatByIdentity.containsKey(identity) ? 'على المايك' : 'مشاهد')),
                  onTap: () { Navigator.pop(ctx); showMemberMiniProfile(member); },
                );
              })),
        ]),
      )),
    );
  }

  Future<void> _showRoomContributors() async {
    try {
      // wallet_ledger intentionally denies direct client reads. Use the
      // SECURITY DEFINER RPC, which returns only the room leaderboard and
      // applies the app's anonymous-ranking rules.
      final response = await Supabase.instance.client.rpc(
        'get_room_gift_leaderboard',
        params: {'p_room_id': _roomId},
      );
      final rows = (response as List).cast<Map<String, dynamic>>();
      if (!mounted) return;
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: _panel,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
        builder: (ctx) => SafeArea(
          child: SizedBox(
            height: 560,
            child: Column(children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text('🏆 أكثر الأعضاء استقبالاً للهدايا',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
              const Text('هدايا الغرفة',
                style: TextStyle(color: _muted, fontSize: 11)),
              Expanded(
                child: rows.isEmpty
                  ? const Center(child: Text('لا توجد هدايا مسجلة في الغرفة حالياً.'))
                  : ListView.builder(
                      itemCount: rows.length,
                      itemBuilder: (_, i) {
                        final row = rows[i];
                        final name = row['display_name']?.toString() ?? 'عضو';
                        final avatar = row['avatar_url']?.toString();
                        final total = (row['total_received'] as num?)?.toInt() ?? 0;
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundImage: avatar != null && avatar.isNotEmpty
                              ? NetworkImage(avatar) : null,
                            child: avatar == null || avatar.isEmpty
                              ? const Icon(Icons.person) : null,
                          ),
                          title: Text(name),
                          subtitle: Text('#${i + 1} • ${_formatRoomCoins(total)} Xcoins'),
                          trailing: const Icon(Icons.emoji_events_rounded,
                            color: Color(0xFFFFD36A)),
                        );
                      },
                    ),
              ),
            ]),
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر تحميل سجل الهدايا: $e')),
        );
      }
    }
  }

  String _formatRoomCoins(int value) {
    if (value >= 1000000) return '${(value / 1000000).toStringAsFixed(value % 1000000 == 0 ? 0 : 1)}M';
    if (value >= 1000) return '${(value / 1000).toStringAsFixed(value % 1000 == 0 ? 0 : 1)}K';
    return value.toString();
  }

  String _roomElapsedLabel() {
    final elapsed = DateTime.now().difference(_roomEnteredAt);
    final hours = elapsed.inHours.toString().padLeft(2, '0');
    final minutes = (elapsed.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (elapsed.inSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }


  Future<void> _showFullMemberProfile(
    dynamic member, {
    required String name,
    String? avatarUrl,
    String? publicId,
  }) async {
    final identity = member.identity.toString();
    final client = Supabase.instance.client;
    Map<String, dynamic> profile = {};
    final relationships = <ProfileRelationshipItem>[];
    final gifts = <ProfileGiftItem>[];

    try {
      final row = await client.from('semsema_public_profiles')
        .select('public_id,special_id,has_special_id,display_name,avatar_url,cover_url,bio,gender,level,charm_level,noble_level')
        .eq('id', identity).maybeSingle();
      if (row != null) profile = Map<String, dynamic>.from(row);
    } catch (_) {}
    if ((profile['public_id'] == null || profile['public_id'].toString().isEmpty) &&
        publicId != null && publicId.isNotEmpty) {
      profile['public_id'] = publicId;
    }
    final resolvedName = (profile['display_name']?.toString().trim().isNotEmpty == true)
        ? profile['display_name'].toString() : name;
    final resolvedAvatar = profile['avatar_url']?.toString().trim().isNotEmpty == true
        ? profile['avatar_url'].toString() : (avatarUrl ?? '');
    final level = (profile['level'] as num?)?.toInt() ?? 1;
    final charmLevel = (profile['charm_level'] as num?)?.toInt() ?? 1;
    final nobleLevel = (profile['noble_level'] as num?)?.toInt() ?? 0;
    final memberPhotos = <String>[];
    final badgeCards = <MemberProfileBadge>[];
    final showcaseBadges = <MemberShowcaseBadge>[];
    final sectionBadges = <ProfileBadgeItem>[];
    final achievements = <ProfileAchievementItem>[];

    try {
      final rows = await client.from('profile_moments')
        .select('image_path,media_type')
        .eq('user_id', identity)
        .order('created_at', ascending: false)
        .limit(18);
      for (final raw in (rows as List)) {
        if (raw is! Map) continue;
        if (raw['media_type']?.toString() == 'video') continue;
        final imagePath = raw['image_path']?.toString().trim() ?? '';
        if (imagePath.isNotEmpty) {
          memberPhotos.add(client.storage.from('profile-moments').getPublicUrl(imagePath));
        }
      }
    } catch (_) {}

    try {
      final rows = await client.from('user_badges')
        .select('badge_id,badge_definitions(name,description,icon)')
        .eq('user_id', identity);
      for (final raw in (rows as List)) {
        if (raw is! Map) continue;
        final definition = raw['badge_definitions'];
        if (definition is! Map) continue;
        final badgeName = definition['name']?.toString().trim() ?? '';
        if (badgeName.isEmpty) continue;
        final description = definition['description']?.toString();

        badgeCards.add(MemberProfileBadge(name: badgeName, description: description));
        showcaseBadges.add(MemberShowcaseBadge(name: badgeName, imageUrl: '', description: description));
        sectionBadges.add(ProfileBadgeItem(name: badgeName, description: description));
        achievements.add(ProfileAchievementItem(title: badgeName));
      }
    } catch (_) {}

    try {
      final rows = await client.from('semsema_relationships')
        .select('user_one,user_two,relationship_type')
        .or('user_one.eq.' + identity + ',user_two.eq.' + identity)
        .order('created_at', ascending: false).limit(1);
      if (rows.isNotEmpty) {
        final relation = rows.first;
        final partnerId = relation['user_one']?.toString() == identity
            ? relation['user_two']?.toString() : relation['user_one']?.toString();
        if (partnerId != null && partnerId.isNotEmpty) {
          final partner = await client.from('semsema_public_profiles')
            .select('display_name,avatar_url').eq('id', partnerId).maybeSingle();
          if (partner != null) {
            const labels = {
              'cp': 'CP ❤️',
              'best_friend': 'Best Friend 👏',
              'bro_sis': 'Bro / Sis 💞',
              'game_friend': 'Game Friend 🎮',
              'good_friend': 'Good Friend 💙',
            };
            relationships.add(ProfileRelationshipItem(
              name: partner['display_name']?.toString() ?? 'عضو',
              label: labels[relation['relationship_type']] ?? 'Relationship',
              photoUrl: partner['avatar_url']?.toString(),
            ));
          }
        }
      }
    } catch (_) {}

    try {
      final rows = await client.rpc('get_profile_gift_wall', params: {
        'target_user_id': identity,
      });
      if (rows is List) {
        for (final raw in rows) {
          if (raw is Map) {
            final giftName = raw['gift_name']?.toString().trim() ?? '';
            if (giftName.isNotEmpty) gifts.add(ProfileGiftItem(name: giftName));
          }
        }
      }
    } catch (_) {}

    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => FractionallySizedBox(
        heightFactor: .92,
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
          child: Container(
            color: const Color(0xFF0D0527),
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(top: 8, bottom: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MemberProfileCard(
                    displayName: resolvedName,
                    avatarUrl: resolvedAvatar,
                    isOnline: participants.any((p) => p.identity.toString() == identity),
                    nobleLabel: nobleLevel > 0 ? 'NOBLE N' + nobleLevel.toString() : null,
                    level: level,
                    charmingLevel: charmLevel,
                    badges: badgeCards,
                    signature: profile['bio']?.toString(),
                    onAvatarTap: () {
                      Navigator.of(sheetContext).push(MaterialPageRoute<void>(
                        builder: (_) => MemberShowcaseScreen(
                          displayName: resolvedName,
                          avatarUrl: resolvedAvatar,
                          memberImages: memberPhotos,
                          badges: showcaseBadges,
                          level: level,
                          vipLevel: '',
                          nobleLevel: nobleLevel > 0 ? 'NOBLE N' + nobleLevel.toString() : '',
                          charmingLevel: charmLevel,
                        ),
                      ));
                    },
                  ),
                  ProfileDetailsSections(
                    achievements: achievements,
                    badges: sectionBadges,
                    relationships: relationships,
                    giftWall: gifts,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> showMemberMiniProfile(dynamic member) async {
    final identity = member.identity.toString();
    final memberName = member.name?.toString().trim();
    final name = (memberName != null && memberName.isNotEmpty && memberName != 'عضو')
        ? memberName : (_displayNameByIdentity[identity] ?? 'عضو');
    final avatarUrl = _avatarByIdentity[identity];
    final isSelf = identity == room?.localParticipant?.identity;
    String? publicId;
    Map<String, dynamic> miniProfile = {};
    final miniBadges = <String>[];
    String? vipLabel;
    try {
      if (isSelf) {
        publicId = _myPublicId;
      } else {
        final row = await Supabase.instance.client.from('profiles')
          .select('public_id').eq('id', identity).maybeSingle();
        publicId = row?['public_id']?.toString();
      }
    } catch (_) {}
    try {
      final row = await Supabase.instance.client.from('semsema_public_profiles')
        .select('display_name,gender,level,charm_level,noble_level,cover_url,special_id')
        .eq('id', identity).maybeSingle();
      if (row != null) miniProfile = Map<String, dynamic>.from(row);
    } catch (_) {}
    try {
      final rows = await Supabase.instance.client.from('user_badges')
        .select('badge_definitions(name)').eq('user_id', identity);
      for (final raw in (rows as List)) {
        if (raw is Map && raw['badge_definitions'] is Map) {
          final badgeName = (raw['badge_definitions'] as Map)['name']?.toString().trim() ?? '';
          if (badgeName.isNotEmpty) miniBadges.add(badgeName);
        }
      }
    } catch (_) {}
    try {
      final vip = await Supabase.instance.client.from('semsema_vip_accounts')
        .select('vip_level,expires_at').eq('user_id', identity).maybeSingle();
      final vipLevel = (vip?['vip_level'] as num?)?.toInt() ?? 0;
      final expiry = DateTime.tryParse(vip?['expires_at']?.toString() ?? '');
      if (vipLevel > 0 && (expiry == null || expiry.isAfter(DateTime.now()))) vipLabel = 'VIP $vipLevel';
    } catch (_) {}
    if (vipLabel == null) {
      for (final badge in miniBadges) {
        if (badge.toUpperCase().contains('VIP')) { vipLabel = badge; break; }
      }
    }
    if (_canManageRoom) await _loadRoomAdminIds();
    if (!mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => FractionallySizedBox(
        heightFactor: .88,
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
          child: Container(
            color: _panel,
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(top: 8, bottom: 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  MiniMemberProfileCard(
                    name: (miniProfile['display_name']?.toString().trim().isNotEmpty == true)
                        ? miniProfile['display_name'].toString() : name,
                    memberId: publicId,
                    specialId: miniProfile['special_id']?.toString(),
                    gender: miniProfile['gender'] == 'male' ? 'ذكر' : (miniProfile['gender'] == 'female' ? 'أنثى' : null),
                    avatarUrl: avatarUrl,
                    coverUrl: miniProfile['cover_url']?.toString(),
                    levelLabel: 'Level ${(miniProfile['level'] as num?)?.toInt() ?? 1}',
                    vipLabel: vipLabel,
                    nobleLabel: ((miniProfile['noble_level'] as num?)?.toInt() ?? 0) > 0
                        ? 'NOBLE ${(miniProfile['noble_level'] as num).toInt()}' : null,
                    badges: miniBadges,
                    primaryActionLabel: isSelf ? 'My Profile' : 'Follow',
                    onMessage: isSelf ? null : () {
                      Navigator.pop(sheetContext);
                      _chatWithMember(member);
                    },
                    onPrimaryAction: isSelf ? null : () {
                      Navigator.pop(sheetContext);
                      _followMember(member);
                    },
                    onMore: () {
                      Navigator.pop(sheetContext);
                      _showFullMemberProfile(
                        member,
                        name: name,
                        avatarUrl: avatarUrl,
                        publicId: publicId,
                      );
                    },
                  ),
                  if (!isSelf)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                Navigator.pop(sheetContext);
                                _remindMember(member);
                              },
                              icon: const Icon(Icons.alternate_email_rounded, size: 17),
                              label: const Text('منشن'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: () {
                                Navigator.pop(sheetContext);
                                _showGiftPicker();
                              },
                              icon: const Icon(Icons.card_giftcard_rounded, size: 17),
                              label: const Text('إرسال هدية'),
                              style: FilledButton.styleFrom(backgroundColor: _purple),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (_canManageRoom && !isSelf &&
                      identity != _roomOwnerId && !_roomAdminIds.contains(identity))
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.pop(sheetContext);
                            _kickMember(member);
                          },
                          icon: const Icon(Icons.person_remove_alt_1_rounded, color: Colors.redAccent),
                          label: const Text('طرد من الغرفة', style: TextStyle(color: Colors.redAccent)),
                        ),
                      ),
                    ),
                  if (isSelf) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () async {
                            Navigator.pop(sheetContext);
                            await _minimizeRoomToHome();
                            await RoomScreen.openOwnProfile?.call();
                          },
                          icon: const Icon(Icons.person_rounded),
                          label: const Text('الملف الشخصي الكامل'),
                          style: FilledButton.styleFrom(backgroundColor: _purple),
                        ),
                      ),
                    ),
                    if (_seatByIdentity.containsKey(identity))
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                        child: SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Navigator.pop(sheetContext);
                              _leaveMicSeat();
                            },
                            icon: const Icon(Icons.person_remove_alt_1_rounded),
                            label: const Text('النزول من المايك'),
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> showSeatActions(int index) async {
    final current = seatParticipants;
    final target = index < current.length ? current[index] : null;
    final myIdentity = room?.localParticipant?.identity;
    final isMine = target != null && target.identity == myIdentity;
    final hasMicPermission = target != null && target.permissions.canPublish;
    final isEmpty = target == null;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(.25),
      isScrollControlled: false,
      builder: (sheetContext) => SafeArea(
        child: Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 13),
          decoration: BoxDecoration(
            color: const Color(0xE82A1B3D),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0x668F63C8)),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(.25), blurRadius: 18)],
          ),
          child: Row(
            children: [
              _seatActionButton(
                icon: Icons.mic_rounded,
                label: 'Take',
                enabled: (isEmpty || (isMine && !micOn)) && connected && !micBusy,
                onTap: () async {
                  Navigator.pop(sheetContext);
                  if (isMine) {
                    if (!micOn) await toggleMic();
                  } else {
                    await _takeMicAtSeat(index + 1);
                  }
                },
              ),
              _seatActionButton(
                icon: Icons.mic_off_rounded,
                label: 'Mute',
                enabled: target != null && (isMine ? connected && !micBusy && micOn : isManager),
                onTap: () async {
                  Navigator.pop(sheetContext);
                  if (isMine) {
                    if (micOn) await toggleMic();
                    return;
                  }
                  await _manageSeatAction(
                    action: 'set_seat_mute', target: target, seatNumber: index + 1);
                },
              ),
              _seatActionButton(
                icon: Icons.mail_outline_rounded,
                label: 'Invite',
                enabled: isManager && (isEmpty || (target != null && !isMine && !hasMicPermission)),
                onTap: () {
                  Navigator.pop(sheetContext);
                  if (isEmpty) {
                    _showTextInvitePicker(index + 1);
                  } else {
                    _manageSeatAction(action: 'approve', target: target, seatNumber: index + 1);
                  }
                },
              ),
              _seatActionButton(
                icon: Icons.person_remove_alt_1_rounded,
                label: 'Down',
                enabled: target != null && (isMine
                  ? (micAllowed || micOn || _seatByIdentity.containsKey(myIdentity ?? ''))
                  : hasMicPermission && isManager),
                onTap: () {
                  Navigator.pop(sheetContext);
                  if (isMine) { _leaveMicSeat(); }
                  else { _manageSeatAction(action: 'revoke', target: target, seatNumber: index + 1); }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _seatActionButton({
    required IconData icon,
    required String label,
    required bool enabled,
    required VoidCallback onTap,
  }) => Expanded(
    child: Opacity(
      opacity: enabled ? 1 : .38,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 20, color: Colors.white),
            const SizedBox(height: 5),
            Text(label, style: const TextStyle(
              fontSize: 11, color: Colors.white, fontWeight: FontWeight.w600)),
          ]),
        ),
      ),
    ),
  );

  @override
  void dispose() {
    RoomScreen.restoreMinimizedRoom = null;
    RoomScreen.openOwnProfile = null;
    _chatRefreshTimer?.cancel();
    _roomClockTimer?.cancel();
    _giftNoticeTimer?.cancel();
    _roomEventTimer?.cancel();
    _receivedGiftTimer?.cancel();
    _musicStateSubscription?.cancel();
    _musicPlayer?.dispose();
    if (_musicChannel != null) Supabase.instance.client.removeChannel(_musicChannel!);
    final giftChannel = _giftChannel;
    if (giftChannel != null) Supabase.instance.client.removeChannel(giftChannel);
    _commentController.dispose();
    events?.call();
    room?.disconnect();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    if (RoomScreen.roomMinimized) return const SizedBox.shrink();
    final count = participants.length;
    return PopScope<void>(canPop: false,
      onPopInvokedWithResult: (didPop, result) { if (!didPop && !RoomScreen.roomMinimized) _minimizeRoomToHome(); },
      child: Scaffold(
      backgroundColor: _bg,
      resizeToAvoidBottomInset: false,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
              colors: [Color(0xFF24123B), Color(0xFF100B20), Color(0xFF090711)]))),
          if (_roomBackgroundUrl != null) Positioned.fill(child: Image.network(
            _roomBackgroundUrl!, fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const SizedBox.shrink())),
          if (_roomBackgroundUrl != null) const Positioned.fill(
            child: ColoredBox(color: Color(0x99090014))),
          Positioned(top: -90, right: -70, child: Container(width: 240, height: 240,
            decoration: BoxDecoration(shape: BoxShape.circle, color: _purple.withOpacity(.14)))),
          if (_giftVideoUrl != null && !_hideGiftEffects) Positioned.fill(
            child: GiftVideoOverlay(url: _giftVideoUrl!, count: _giftVideoCount, onFinished: () {
              if (mounted) setState(() => _giftVideoUrl = null);
            })),

          SafeArea(child: Column(children: [
            Padding(padding: const EdgeInsets.fromLTRB(10, 7, 10, 4),
              child: Row(children: [
                GestureDetector(
                  onTap: showOwnerMiniProfile,
                  child: Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(.10), borderRadius: BorderRadius.circular(24)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    CircleAvatar(radius: 15, backgroundColor: const Color(0xFF493263),
                      backgroundImage: _roomOwnerAvatarUrl?.isNotEmpty == true
                          ? NetworkImage(_roomOwnerAvatarUrl!) : null,
                      child: _roomOwnerAvatarUrl?.isNotEmpty == true
                          ? null : const Icon(Icons.person, size: 17, color: Colors.white)),
                    const SizedBox(width: 7),
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(_roomOwnerName?.trim().isNotEmpty == true
                          ? _roomOwnerName! : 'صاحب الغرفة',
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                      Text('ID: ${_roomOwnerPublicId ?? '...'}',
                        style: const TextStyle(fontSize: 8, color: _muted)),
                    ]),
                  ])),
                ),
                const SizedBox(width: 7),
                Expanded(child: SizedBox(height: 42, child: participants.isEmpty
                  ? const Align(alignment: Alignment.centerLeft, child: Text('لا يوجد مشاهدون بعد',
                      style: TextStyle(fontSize: 10, color: _muted)))
                  : ListView.separated(scrollDirection: Axis.horizontal,
                      itemCount: participants.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 6),
                      itemBuilder: (_, i) => CircleAvatar(radius: 16,
                        backgroundColor: const Color(0xFF493263),
                        child: participants[i].identity != null && _avatarByIdentity[participants[i].identity.toString()] != null
                          ? ClipOval(child: Image.network(_avatarByIdentity[participants[i].identity.toString()]!, width: 32, height: 32, fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Icon(Icons.person_rounded, size: 17, color: Colors.white)))
                          : const Icon(Icons.person_rounded, size: 17, color: Colors.white))))),
                IconButton(visualDensity: VisualDensity.compact, onPressed: _showRoomMembers,
                  tooltip: 'الأشخاص الموجودون في الغرفة',
                  icon: const Icon(Icons.groups_2_rounded, size: 21, color: Colors.white)),
                IconButton(visualDensity: VisualDensity.compact, onPressed: _showRoomContributors,
                  tooltip: 'متصدروا إرسال العملات',
                  icon: const Icon(Icons.emoji_events_rounded, size: 20, color: Color(0xFFFFD36A))),
                Column(mainAxisSize: MainAxisSize.min, children: [
                  if (_isRoomOwner) IconButton(visualDensity: VisualDensity.compact, onPressed: showSettings,
                    icon: const Icon(Icons.settings_outlined, size: 21)),
                  Text(_roomElapsedLabel(), style: const TextStyle(fontSize: 8, color: _muted)),
                ]),
                IconButton(visualDensity: VisualDensity.compact, onPressed: _shareRoom,
                  icon: const Icon(Icons.share_outlined, size: 20)),
                IconButton(visualDensity: VisualDensity.compact, onPressed: _showRoomExitOptions,
                  icon: const Icon(Icons.close_rounded, size: 22)),
              ])),
            Padding(padding: const EdgeInsets.fromLTRB(12, 2, 12, 5),
              child: Row(children: [
                Expanded(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700))),
                Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(.10), borderRadius: BorderRadius.circular(14)),
                  child: Row(children: [
                    const Icon(Icons.leaderboard_rounded, size: 14, color: Color(0xFFFFD36A)),
                    const SizedBox(width: 4), Text('$count/$seatCount',
                      style: const TextStyle(fontSize: 10, color: Colors.white)),
                  ])),
                const SizedBox(width: 7),
                Icon(locked ? Icons.lock_outline : Icons.lock_open_rounded, size: 15, color: _muted),
              ])),
            if (_showRoomEventBanner && _roomEventTitle != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                child: RoomEventBanner(
                  title: _roomEventTitle!,
                  subtitle: _roomEventSubtitle ?? '',
                  isRaining: true,
                  onClose: () {
                    _roomEventTimer?.cancel();
                    setState(() => _showRoomEventBanner = false);
                  },
                ),
              ),
            if (error != null) Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
              child: Text(error!, maxLines: 2, textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.redAccent, fontSize: 11))),
            const SizedBox(height: 8),
            Expanded(child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(7, 10, 7, 8),
              itemCount: seatCount,
              physics: const NeverScrollableScrollPhysics(),
              primary: false,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4, mainAxisSpacing: 7, crossAxisSpacing: 4, childAspectRatio: .88),
              itemBuilder: (ctx, i) => Center(child: seat(i)),
            )),
            SizedBox(height: 90, child: ListView.builder(
              reverse: true, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              itemCount: _roomMessages.length,
              itemBuilder: (ctx, index) {
                final item = _roomMessages[_roomMessages.length - 1 - index];
                return Padding(padding: const EdgeInsets.only(bottom: 4), child: Text(
                  '${item['actor_name'] ?? 'عضو'}: ${item['message'] ?? ''}',
                  maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, color: Colors.white)));
              })),

            AnimatedPadding(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
              child: Container(padding: const EdgeInsets.fromLTRB(8, 7, 8, 9),
              decoration: const BoxDecoration(color: Color(0xEE211638),
                border: Border(top: BorderSide(color: Color(0xFF493263)))),
              child: Row(children: [
                Expanded(child: Container(height: 42,
                  decoration: BoxDecoration(color: Colors.black.withOpacity(.22),
                    borderRadius: BorderRadius.circular(24)),
                  child: Row(children: [
                    const Padding(padding: EdgeInsets.symmetric(horizontal: 10),
                      child: Icon(Icons.chat_bubble_outline, size: 17, color: _muted)),
                    Expanded(child: TextField(controller: _commentController,
                      minLines: 1, maxLines: 1, textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendRoomComment(),
                      style: const TextStyle(fontSize: 12, color: Colors.white),
                      decoration: const InputDecoration(border: InputBorder.none,
                        hintText: 'اكتب تعليقًا...', hintStyle: TextStyle(fontSize: 11, color: _muted),
                        contentPadding: EdgeInsets.symmetric(vertical: 12)))),
                    IconButton(onPressed: _sendingComment ? null : _sendRoomComment,
                      icon: Icon(Icons.send_rounded, size: 18,
                        color: _sendingComment ? _muted : _purple)),
                  ]))),
                const SizedBox(width: 5),
                if (_isRoomOwner || isManager) IconButton(tooltip: 'Music', onPressed: _showMusicPanel,
                  icon: const Icon(Icons.music_note_rounded, color: Color(0xFFFFD36A), size: 24)),
                IconButton(
                  tooltip: 'صندوق الهدايا',
                  onPressed: () async {
                    FocusManager.instance.primaryFocus?.unfocus();
                    try {
                      await _showGiftPicker();
                    } catch (e) {
                      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('تعذر فتح صندوق الهدايا: $e')));
                    }
                  },
                  icon: const Icon(Icons.card_giftcard_rounded, color: _pink, size: 25),
                ),
                if (_isRoomOwner || isManager) IconButton(onPressed: showAdminRoomSettings,
                  icon: const Icon(Icons.grid_view_rounded, color: Colors.white)),
                const SizedBox(width: 3),
                SizedBox(width: 40, height: 40, child: FilledButton(
                  onPressed: connected && !micBusy &&
                      _seatByIdentity.containsKey(room?.localParticipant?.identity ?? '')
                    ? toggleMic : null,
                  style: FilledButton.styleFrom(
                    padding: EdgeInsets.zero,
                    backgroundColor: micOn ? Colors.redAccent : _purple,
                    shape: const CircleBorder()),
                  child: Icon(micOn ? Icons.mic_off_rounded : Icons.mic_rounded, size: 18))),
              ]))),
          ])),
          // Keep the announcement above the room UI and gift-video overlay.
          if (_giftNotice != null) Positioned(
            top: 56, left: 0, right: 0,
            child: RoomGiftTickerCard(
              displayName: _giftTickerName ?? 'عضو',
              message: _giftTickerMessage ?? _giftNotice!,
              rewardText: _giftRewardNotice,
              onTap: _openGiftTickerRoom,
            ),
          ),
        ],
      ),
    ));
  }
}