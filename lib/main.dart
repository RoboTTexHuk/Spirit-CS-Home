import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'dart:convert';
import 'dart:async';
// УДАЛЕНО: import ATT
import 'package:appsflyer_sdk/appsflyer_sdk.dart' as zax_fly;
import 'package:device_info_plus/device_info_plus.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/services.dart' show MethodChannel, SystemChrome, SystemUiOverlayStyle;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;

import 'package:package_info_plus/package_info_plus.dart';
import 'package:spiritcshome/pafhomeSPIRIT.dart' show RandomWidget;
import 'package:timezone/data/latest.dart' as zax_time;
import 'package:timezone/timezone.dart' as zax_tz;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:logger/logger.dart';
import 'package:provider/provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' hide ChangeNotifierProvider;
import 'package:provider/provider.dart' as p;
import 'package:flutter_riverpod/flutter_riverpod.dart' as r;
import 'package:url_launcher/url_launcher.dart';

import 'loader.dart' show GhostLoader;
import 'main.dart';

// ---------------------- Анимация-заглушка ----------------------


class _ZxGlimFishPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.yellow.shade700
      ..style = PaintingStyle.fill;

    final bodyRect = Rect.fromLTWH(
      size.width * 0.12,
      size.height * 0.3,
      size.width * 0.55,
      size.height * 0.4,
    );
    canvas.drawOval(bodyRect, p);

    final tailPath = Path()
      ..moveTo(size.width * 0.67, size.height * 0.5)
      ..lineTo(size.width * 0.95, size.height * 0.3)
      ..lineTo(size.width * 0.95, size.height * 0.7)
      ..close();
    canvas.drawPath(tailPath, p);

    final eyePaint = Paint()..color = Colors.black87;
    canvas.drawCircle(Offset(size.width * 0.22, size.height * 0.5), 3, eyePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ---------------------- DI ----------------------

final zxI = GetIt.instance;
void zxInit() {
  if (!zxI.isRegistered<FlutterSecureStorage>()) {
    zxI.registerSingleton<FlutterSecureStorage>(const FlutterSecureStorage());
  }
  if (!zxI.isRegistered<Logger>()) {
    zxI.registerSingleton<Logger>(Logger());
  }
  if (!zxI.isRegistered<Connectivity>()) {
    zxI.registerSingleton<Connectivity>(Connectivity());
  }
}

// ---------------------- Заглушечный BLoC (без ATT) ----------------------

enum AxEvt { foo }
enum AxSt { bar, baz, qux, quux }

class AxBloc extends Bloc<AxEvt, AxSt> {
  AxBloc() : super(AxSt.bar) {
    on<AxEvt>((e, emit) async {
      // Больше не запрашиваем ATT — сразу “успех”
      emit(AxSt.baz);
    });
  }
}

// ---------------------- Сеть ----------------------

class ZxNet {
  Future<bool> zzPing() async {
    var n = await zxI<Connectivity>().checkConnectivity();
    return n != ConnectivityResult.none;
  }

  Future<void> zzPost(String u, Map<String, dynamic> d) async {
    try {
      await http.post(Uri.parse(u), body: jsonEncode(d));
    } catch (e) {
      zxI<Logger>().e("Net error: $e");
    }
  }
}

// ---------------------- Providers ----------------------

final zxDeviceProv = r.FutureProvider<ZxDevInfo>((ref) async {
  final d = ZxDevInfo();
  await d.zzInit();
  return d;
});

class ZxFly with ChangeNotifier {
  zax_fly.AppsflyerSdk? _core;
  String zxId = "";
  String zxData = "";

  void zzStart(VoidCallback cb) {
    final cfg = zax_fly.AppsFlyerOptions(
      afDevKey: "qsBLmy7dAXDQhowM8V3ca4",
      appId: "6751402817",
      showDebug: true,
      timeToWaitForATTUserAuthorization: 0,
    );
    _core = zax_fly.AppsflyerSdk(cfg);
    _core?.initSdk(
      registerConversionDataCallback: true,
      registerOnAppOpenAttributionCallback: true,
      registerOnDeepLinkingCallback: true,
    );
    _core?.startSDK(
      onSuccess: () => zxI<Logger>().i("Tracking initialized"),
      onError: (int c, String m) => zxI<Logger>().e("Tracking error $c: $m"),
    );
    _core?.onInstallConversionData((res) {
      zxData = res.toString();
      cb();
    });
    _core?.getAppsFlyerUID().then((v) {
      zxId = v.toString();
      cb();
    });
  }
}

class ZxDevInfo {
  String? a;
  String? b = "unique-session-mark";
  String? c;
  String? d;
  String? e;
  String? f;
  String? g;
  bool h = true;

  Future<void> zzInit() async {
    final di = DeviceInfoPlugin();
    if (Platform.isAndroid) {
      final x = await di.androidInfo;
      a = x.id;
      c = "android";
      d = x.version.release;
    } else if (Platform.isIOS) {
      final x = await di.iosInfo;
      a = x.identifierForVendor;
      c = "ios";
      d = x.systemVersion;
    }
    final appInfo = await PackageInfo.fromPlatform();
    e = appInfo.version;
    f = Platform.localeName.split('_')[0];
    g = zax_tz.local.name;
    b = "session-${DateTime.now().millisecondsSinceEpoch}";
  }

  Map<String, dynamic> zzMap({String? token}) => {
    "fcm_token": token ?? 'missing_token',
    "device_id": a ?? 'missing_id',
    "app_name": "spiritcshome",
    "instance_id": b ?? 'missing_session',
    "platform": c ?? 'missing_system',
    "os_version": d ?? 'missing_build',
    "app_version": e ?? 'missing_app',
    "language": f ?? 'en',
    "timezone": g ?? 'UTC',
    "push_enabled": h,
  };
}

final zxFlyProv = ChangeNotifierProvider(create: (_) => ZxFly());

// ---------------------- main ----------------------

void main() async {
  WidgetsFlutterBinding.ensureInitialized();


  zxInit();
  await Firebase.initializeApp();
  FirebaseMessaging.onBackgroundMessage(_zxBgFcm);
  if (Platform.isAndroid) {
    await InAppWebViewController.setWebContentsDebuggingEnabled(true);
  }
  zax_time.initializeTimeZones();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ZxFly()),
      ],
      child: ProviderScope(
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          // Без экрана согласия — стартуем сразу с онбординга
          home: BlocProvider(
            create: (_) => AxBloc(),
            child: const ZxOnboard(),
          ),
        ),
      ),
    ),
  );
}

// ---------------------- Экран инициализации уведомлений ----------------------

class ZxOnboard extends StatefulWidget {
  const ZxOnboard({Key? key}) : super(key: key);
  @override
  State<ZxOnboard> createState() => _ZxOnboardState();
}

class _ZxOnboardState extends State<ZxOnboard> {
  final _zxCh = ZxFcmBridge();
  bool _once = false;
  Timer? _tm;
  bool _show = true;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.black,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
    ));
    _zxCh.zzListen((sig) {
      _go(sig);
    });
    _tm = Timer(const Duration(seconds: 8), () {
      _go('');
    });

    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _show = false);
    });
  }

  void _go(String sig) {
    if (_once) return;
    _once = true;
    _tm?.cancel();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => ZxHubView(signal: sig),
      ),
    );
  }

  @override
  void dispose() {
    _tm?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          if (_show)
            const GhostLoader(),
          if (!_show)
            const Center(child:GhostLoader()),
        ],
      ),
    );
  }
}

// ---------------------- FCM канал ----------------------

class ZxFcmBridge extends ChangeNotifier {
  String? _pulse;
  void zzListen(Function(String signal) cb) {
    const MethodChannel('com.example.fcm/token').setMethodCallHandler((call) async {
      if (call.method == 'setToken') {
        final String s = call.arguments as String;
        cb(s);
      }
    });
  }
}

// ---------------------- Главный WebView экран ----------------------

class ZxHubView extends StatefulWidget {
  final String? signal;
  const ZxHubView({super.key, required this.signal});
  @override
  State<ZxHubView> createState() => _ZxHubViewState();
}

class _ZxHubViewState extends State<ZxHubView> with WidgetsBindingObserver {
  late InAppWebViewController _wv;
  bool _busy = false;
  final String _root = "https://home.ghostandspirit.click/";
  final ZxDevInfo _dev = ZxDevInfo();
  final ZxFly _fly = ZxFly();
  int _keyBump = 0;
  DateTime? _pausedAt;
  bool _gate = false;
  double _prog = 0.0;
  late Timer _progT;
  final int _wait = 6;
  bool _boot = true;

  // Платформенные схемы
  final Set<String> _platSchemes = {
    'tg', 'telegram',
    'whatsapp',
    'viber',
    'skype',
    'fb-messenger',
    'sgnl',
    'tel',
    'mailto',
    'bnl',
  };

  // Платформенные хосты
  final Set<String> _platHosts = {
    't.me', 'telegram.me', 'telegram.dog',
    'wa.me', 'api.whatsapp.com', 'chat.whatsapp.com',
    'm.me',
    'signal.me',
    'bnl.com', 'www.bnl.com',
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _boot = false);
    });
    Future.delayed(const Duration(seconds: 9), () {
      setState(() {
        _gate = true;
      });
    });
    _zzInitAll();
  }

  void _zzInitAll() {
    _zzProg();
    _zzFcmListeners();
    // УДАЛЕНО: _zzAtt();
    _fly.zzStart(() => setState(() {}));
    _zzNotifBridge();
    _zzDevInit();
    // УДАЛЕНО: повторный вызов _zzAtt
    Future.delayed(const Duration(seconds: 6), () {
      _zzPushDev();
      _zzPushFly();
    });
  }

  void _zzFcmListeners() {
    FirebaseMessaging.onMessage.listen((msg) {
      final link = msg.data['uri'];
      if (link != null) {
        _zzJump(link.toString());
      } else {
        _zzReload();
      }
    });
    FirebaseMessaging.onMessageOpenedApp.listen((msg) {
      final link = msg.data['uri'];
      if (link != null) {
        _zzJump(link.toString());
      } else {
        _zzReload();
      }
    });
  }

  void _zzNotifBridge() {
    MethodChannel('com.example.fcm/notification').setMethodCallHandler((call) async {
      if (call.method == "onNotificationTap") {
        final Map<String, dynamic> payload = Map<String, dynamic>.from(call.arguments);
        final targetUrl = payload["uri"];
        if (payload["uri"] != null && !payload["uri"].contains("Нет URI")) {
          if (!mounted) return;
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => RandomWidget(targetUrl)),
                (route) => false,
          );
        }
      }
    });
  }

  Future<void> _zzDevInit() async {
    try {
      await _dev.zzInit();
      await _zzReqPush();
      if (_wv != null) {
        _zzPushDev();
      }
    } catch (e) {
      zxI<Logger>().e("Gadget initialization failed: $e");
    }
  }

  Future<void> _zzReqPush() async {
    FirebaseMessaging messaging = FirebaseMessaging.instance;
    await messaging.requestPermission(alert: true, badge: true, sound: true);
  }

  // УДАЛЕНО: метод _zzAtt() и любые обращения к ATT SDK

  void _zzJump(String link) async {
    if (_wv != null) {
      await _wv.loadUrl(urlRequest: URLRequest(url: WebUri(link)));
    }
  }

  void _zzReload() async {
    Future.delayed(const Duration(seconds: 3), () {
      if (_wv != null) {
        _wv.loadUrl(urlRequest: URLRequest(url: WebUri(_root)));
      }
    });
  }

  Future<void> _zzPushDev() async {
    zxI<Logger>().i("load TOKEN ${widget.signal}");
    setState(() => _busy = true);
    try {
      final data = _dev.zzMap(token: widget.signal);
      await _wv.evaluateJavascript(source: '''
        localStorage.setItem('app_data', JSON.stringify(${jsonEncode(data)}));
      ''');
    } finally {
      setState(() => _busy = false);
    }
  }

  Future<void> _zzPushFly() async {
    final data = {
      "content": {
        "af_data": _fly.zxData,
        "af_id": _fly.zxId,
        "fb_app_name": "spiritcshome",
        "app_name": "spiritcshome",
        "deep": null,
        "bundle_identifier": "com.spiritcshome.kokofds.spiritcshome",
        "app_version": "1.0.0",
        "apple_id": "6751402817",
        "fcm_token": widget.signal ?? "no_token",
        "device_id": _dev.a ?? "no_device",
        "instance_id": _dev.b ?? "no_instance",
        "platform": _dev.c ?? "no_type",
        "os_version": _dev.d ?? "no_os",
        "app_version": _dev.e ?? "no_app",
        "language": _dev.f ?? "en",
        "timezone": _dev.g ?? "UTC",
        "push_enabled": _dev.h,
        "useruid": _fly.zxId,
      },
    };
    final jsonString = jsonEncode(data);
    zxI<Logger>().i("SendRawData: $jsonString");
    await _wv.evaluateJavascript(
      source: "sendRawData(${jsonEncode(jsonString)});",
    );
  }

  void _zzProg() {
    int n = 0;
    _prog = 0.0;
    _progT = Timer.periodic(const Duration(milliseconds: 100), (t) {
      setState(() {
        n++;
        _prog = n / (_wait * 10);
        if (_prog >= 1.0) {
          _prog = 1.0;
          _progT.cancel();
        }
      });
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.paused) {
      _pausedAt = DateTime.now();
    }
    if (s == AppLifecycleState.resumed) {
      if (Platform.isIOS && _pausedAt != null) {
        final now = DateTime.now();
        final dur = now.difference(_pausedAt!);
        if (dur > const Duration(minutes: 25)) {
          _zzRebuild();
        }
      }
      _pausedAt = null;
    }
  }

  void _zzRebuild() {
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => ZxHubView(signal: widget.signal),
        ),
            (route) => false,
      );
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _progT.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _zzNotifBridge();
    final isDark = MediaQuery.of(context).platformBrightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(

      value: isDark?SystemUiOverlayStyle.dark:SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            if (_boot)
              const GhostLoader(),
            if (!_boot)
              Container(
                color: Colors.black,
                child: Stack(
                  children: [
                    InAppWebView(
                      key: ValueKey(_keyBump),
                      initialSettings: InAppWebViewSettings(
                        javaScriptEnabled: true,
                        disableDefaultErrorPage: true,
                        mediaPlaybackRequiresUserGesture: false,
                        allowsInlineMediaPlayback: true,
                        allowsPictureInPictureMediaPlayback: true,
                        useOnDownloadStart: true,
                        javaScriptCanOpenWindowsAutomatically: true,
                        useShouldOverrideUrlLoading: true,
                        supportMultipleWindows: true,
                      ),
                      initialUrlRequest: URLRequest(url: WebUri(_root)),
                      onWebViewCreated: (c) {
                        _wv = c;
                        _wv.addJavaScriptHandler(
                          handlerName: 'onServerResponse',
                          callback: (args) {
                            print("JS args: $args");
                            print("From the JavaScript side:");
                            print("ResRes${args[0]['savedata']}");
                            if (args[0]['savedata'].toString() == "false") {
                              Navigator.pushAndRemoveUntil(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const HelpScreen(),
                                ),
                                    (route) => false,
                              );
                            }
                            return args.reduce((curr, next) => curr + next);
                          },
                        );
                      },

                      onLoadStart: (c, u) async {
                        setState(() => _busy = true);
                        final v = u;
                        if (v != null) {
                          if (_zzBareMail(v)) {
                            try { await c.stopLoading(); } catch (_) {}
                            final mailto = _zzBareToMailto(v);
                            await _zzOpenMail(mailto);
                            return;
                          }
                          final sch = v.scheme.toLowerCase();
                          if (sch != 'http' && sch != 'https') {
                            try { await c.stopLoading(); } catch (_) {}
                          }
                        }
                      },

                      onLoadStop: (c, u) async {
                        await c.evaluateJavascript(source: "console.log('Portal loaded!');");
                        print("Load my data $u");
                        await _zzPushDev();
                        _zzPushFly();
                      },

                      shouldOverrideUrlLoading: (c, action) async {
                        final uri = action.request.url;
                        if (uri == null) return NavigationActionPolicy.ALLOW;

                        if (_zzBareMail(uri)) {
                          final mailto = _zzBareToMailto(uri);
                          await _zzOpenMail(mailto);
                          return NavigationActionPolicy.CANCEL;
                        }

                        final sch = uri.scheme.toLowerCase();

                        if (sch == 'mailto') {
                          await _zzOpenMail(uri);
                          return NavigationActionPolicy.CANCEL;
                        }

                        if (sch == 'tel') {
                          await launchUrl(uri, mode: LaunchMode.externalApplication);
                          return NavigationActionPolicy.CANCEL;
                        }

                        if (_zzIsPlat(uri)) {
                          final web = _zzWebify(uri);
                          if (web.scheme == 'http' || web.scheme == 'https') {
                            await _zzOpenWeb(web);
                          } else {
                            try {
                              if (await canLaunchUrl(uri)) {
                                await launchUrl(uri, mode: LaunchMode.externalApplication);
                              } else if (web != uri &&
                                  (web.scheme == 'http' || web.scheme == 'https')) {
                                await _zzOpenWeb(web);
                              }
                            } catch (_) {}
                          }
                          return NavigationActionPolicy.CANCEL;
                        }

                        if (sch != 'http' && sch != 'https') {
                          return NavigationActionPolicy.CANCEL;
                        }

                        return NavigationActionPolicy.ALLOW;
                      },

                      onCreateWindow: (c, req) async {
                        final uri = req.request.url;
                        if (uri == null) return false;

                        if (_zzBareMail(uri)) {
                          final mailto = _zzBareToMailto(uri);
                          await _zzOpenMail(mailto);
                          return false;
                        }

                        final sch = uri.scheme.toLowerCase();

                        if (sch == 'mailto') {
                          await _zzOpenMail(uri);
                          return false;
                        }

                        if (sch == 'tel') {
                          await launchUrl(uri, mode: LaunchMode.externalApplication);
                          return false;
                        }

                        if (_zzIsPlat(uri)) {
                          final web = _zzWebify(uri);
                          if (web.scheme == 'http' || web.scheme == 'https') {
                            await _zzOpenWeb(web);
                          } else {
                            try {
                              if (await canLaunchUrl(uri)) {
                                await launchUrl(uri, mode: LaunchMode.externalApplication);
                              } else if (web != uri &&
                                  (web.scheme == 'http' || web.scheme == 'https')) {
                                await _zzOpenWeb(web);
                              }
                            } catch (_) {}
                          }
                          return false;
                        }

                        if (sch == 'http' || sch == 'https') {
                          c.loadUrl(urlRequest: URLRequest(url: uri));
                        }
                        return false;
                      },

                      onDownloadStartRequest: (c, req) async {
                        await _zzOpenWeb(req.url);
                      },
                    ),
                    Visibility(
                      visible: !_gate,
                      child: GhostLoader(),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ---- "Голый" email -> mailto ----
  bool _zzBareMail(Uri u) {
    final s = u.scheme;
    if (s.isNotEmpty) return false;
    final raw = u.toString();
    return raw.contains('@') && !raw.contains(' ');
  }

  Uri _zzBareToMailto(Uri u) {
    final full = u.toString();
    final parts = full.split('?');
    final email = parts.first;
    final qp = parts.length > 1 ? Uri.splitQueryString(parts[1]) : <String, String>{};
    return Uri(
      scheme: 'mailto',
      path: email,
      queryParameters: qp.isEmpty ? null : qp,
    );
  }

  // ---- Платформенные ссылки ----
  bool _zzIsPlat(Uri u) {
    final s = u.scheme.toLowerCase();
    if (_platSchemes.contains(s)) return true;

    if (s == 'http' || s == 'https') {
      final h = u.host.toLowerCase();
      if (_platHosts.contains(h)) return true;
      if (h.endsWith('t.me')) return true;
      if (h.endsWith('wa.me')) return true;
      if (h.endsWith('m.me')) return true;
      if (h.endsWith('signal.me')) return true;
    }
    return false;
  }

  Uri _zzWebify(Uri u) {
    final s = u.scheme.toLowerCase();

    if (s == 'tg' || s == 'telegram') {
      final qp = u.queryParameters;
      final domain = qp['domain'];
      if (domain != null && domain.isNotEmpty) {
        return Uri.https('t.me', '/$domain', {
          if (qp['start'] != null) 'start': qp['start']!,
        });
      }
      final path = u.path.isNotEmpty ? u.path : '';
      return Uri.https('t.me', '/$path', u.queryParameters.isEmpty ? null : u.queryParameters);
    }

    if ((s == 'http' || s == 'https') && u.host.toLowerCase().endsWith('t.me')) {
      return u;
    }

    if (s == 'viber') {
      return u;
    }

    if (s == 'whatsapp') {
      final qp = u.queryParameters;
      final phone = qp['phone'];
      final text = qp['text'];
      if (phone != null && phone.isNotEmpty) {
        return Uri.https('wa.me', '/${_zzDigits(phone)}', {
          if (text != null && text.isNotEmpty) 'text': text,
        });
      }
      return Uri.https('wa.me', '/', {if (text != null && text.isNotEmpty) 'text': text});
    }

    if ((s == 'http' || s == 'https') &&
        (u.host.toLowerCase().endsWith('wa.me') || u.host.toLowerCase().endsWith('whatsapp.com'))) {
      return u;
    }

    if (s == 'skype') {
      return u;
    }

    if (s == 'fb-messenger') {
      final path = u.pathSegments.isNotEmpty ? u.pathSegments.join('/') : '';
      final qp = u.queryParameters;
      final id = qp['id'] ?? qp['user'] ?? path;
      if (id.isNotEmpty) {
        return Uri.https('m.me', '/$id', u.queryParameters.isEmpty ? null : u.queryParameters);
      }
      return Uri.https('m.me', '/', u.queryParameters.isEmpty ? null : u.queryParameters);
    }

    if (s == 'sgnl') {
      final qp = u.queryParameters;
      final ph = qp['phone'];
      final un = qp['username'];
      if (ph != null && ph.isNotEmpty) {
        return Uri.https('signal.me', '/#p/${_zzDigits(ph)}');
      }
      if (un != null && un.isNotEmpty) {
        return Uri.https('signal.me', '/#u/$un');
      }
      final path = u.pathSegments.join('/');
      if (path.isNotEmpty) {
        return Uri.https('signal.me', '/$path', u.queryParameters.isEmpty ? null : u.queryParameters);
      }
      return u;
    }

    if (s == 'tel') {
      return Uri.parse('tel:${_zzDigits(u.path)}');
    }

    if (s == 'mailto') {
      return u;
    }

    if (s == 'bnl') {
      final newPath = u.path.isNotEmpty ? u.path : '';
      return Uri.https('bnl.com', '/$newPath', u.queryParameters.isEmpty ? null : u.queryParameters);
    }

    return u;
  }

  // ---- Почта через Gmail Web ----
  Future<bool> _zzOpenMail(Uri mailto) async {
    final u = _zzGmailFromMailto(mailto);
    return await _zzOpenWeb(u);
  }

  Uri _zzGmailFromMailto(Uri m) {
    final qp = m.queryParameters;
    final params = <String, String>{
      'view': 'cm',
      'fs': '1',
      if (m.path.isNotEmpty) 'to': m.path,
      if ((qp['subject'] ?? '').isNotEmpty) 'su': qp['subject']!,
      if ((qp['body'] ?? '').isNotEmpty) 'body': qp['body']!,
      if ((qp['cc'] ?? '').isNotEmpty) 'cc': qp['cc']!,
      if ((qp['bcc'] ?? '').isNotEmpty) 'bcc': qp['bcc']!,
    };
    return Uri.https('mail.google.com', '/mail/', params);
  }

  // ---- Открытие http/https ----
  Future<bool> _zzOpenWeb(Uri u) async {
    try {
      if (await launchUrl(u, mode: LaunchMode.inAppBrowserView)) return true;
      return await launchUrl(u, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('openInAppBrowser error: $e; url=$u');
      try {
        return await launchUrl(u, mode: LaunchMode.externalApplication);
      } catch (_) {
        return false;
      }
    }
  }

  String _zzDigits(String s) => s.replaceAll(RegExp(r'[^0-9+]'), '');
}

// ---------------------- FCM background ----------------------

@pragma('vm:entry-point')
Future<void> _zxBgFcm(RemoteMessage m) async {
  zxI<Logger>().i("Background alert: ${m.messageId}");
  zxI<Logger>().i("Background payload: ${m.data}");
}

// ---------------------- HelpScreen ----------------------

class ZxHelp extends StatefulWidget {
  const ZxHelp({super.key});

  @override
  State<ZxHelp> createState() => _ZxHelpState();
}

class _ZxHelpState extends State<ZxHelp> with WidgetsBindingObserver  {
  InAppWebViewController? _wvc;
  bool _ld = true;

  @override
  void initState() {


    super.initState();
  }
  @override
  Widget build(BuildContext context) {

    return MaterialApp(
      home: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            InAppWebView(
              initialFile: 'assets/index.html',
              initialSettings:  InAppWebViewSettings(
                javaScriptEnabled: true,
                supportZoom: false,
                disableHorizontalScroll: false,
                disableVerticalScroll: false,
              ),
              onWebViewCreated: (c) => _wvc = c,
              onLoadStart: (c, u) => setState(() => _ld = true),
              onLoadStop: (c, u) async => setState(() => _ld = false),
              onLoadError: (c, u, code, msg) => setState(() => _ld = false),
            ),
            if (_ld) GhostLoader(),
          ],
        ),
      ),
    );
  }
}




// ---------------------- Дополнительный HelpScreen (без нового MaterialApp) ----------------------

class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key});

  @override
  State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> {
  InAppWebViewController? _webViewController;
  bool _loading = true;

  @override
  Widget build(BuildContext context) {
    // Важно: не оборачивать в новый MaterialApp
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            InAppWebView(
              initialFile: 'assets/index.html',
              initialSettings:  InAppWebViewSettings(
                javaScriptEnabled: true,
                supportZoom: false,
                disableHorizontalScroll: false,
                disableVerticalScroll: false,
                transparentBackground: true,
                mediaPlaybackRequiresUserGesture: false,
                disableDefaultErrorPage: true,
                allowsInlineMediaPlayback: true,
                allowsPictureInPictureMediaPlayback: true,
                useOnDownloadStart: true,
                javaScriptCanOpenWindowsAutomatically: true,
              ),
              onWebViewCreated: (controller) {
                _webViewController = controller;
              },
              onLoadStart: (controller, url) {
                setState(() {
                  _loading = true;
                });
              },
              onLoadStop: (controller, url) async {
                setState(() {
                  _loading = false;
                });
              },
              onLoadError: (controller, url, code, message) {
                setState(() {
                  _loading = false;
                });
              },
            ),
            if (_loading)
              const Positioned.fill(
                child: IgnorePointer(
                  ignoring: true,
                  child: GhostLoader(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}