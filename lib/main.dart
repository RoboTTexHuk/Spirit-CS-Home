import 'package:flutter/material.dart';

import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

import 'loader.dart';
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Help + Ghost Loader',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(scaffoldBackgroundColor: Colors.black),
      home: const HelpScreen(),
    );
  }
}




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
// Важно: не оборачивайте HelpScreen в новый MaterialApp, он уже в MyApp.
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            InAppWebView(
              initialFile: 'assets/index.html',
              initialSettings: InAppWebViewSettings(
                javaScriptEnabled: true,
                supportZoom: false,
                disableHorizontalScroll: false,
                disableVerticalScroll: false,
                transparentBackground: true,
                mediaPlaybackRequiresUserGesture: false,

                disableDefaultErrorPage: true,
                // contentBlockers: _lll,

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
                  ignoring: true, // блокируем тапы под лоадером
                  child: GhostLoader(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}


