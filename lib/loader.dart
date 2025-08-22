// lib/main.dart
// Full working Flutter app that shows a black-screen loader where the text
// "Spirit CShome" writhes like a ghost in white–violet hues using a runtime fragment shader.
// Requires Flutter 3.22+ (Impeller) for FragmentProgram.fromAsset.
//
// Setup steps:
// 1) flutter create spirit_cshome_loader
// 2) Replace lib/main.dart with this file.
// 3) Create shaders/ghost_wave.glsl and paste the shader code from below.
// 4) Edit pubspec.yaml to include the shader asset (see snippet below).
// 5) flutter run

import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

void main() => runApp(const GhostApp());

class GhostApp extends StatelessWidget {
  const GhostApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Spirit CShome Loader',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: Colors.black,
        fontFamily: 'SF Pro Display',
      ),
      home: const Scaffold(
        body: SafeArea(
          top: false, bottom: false, left: false, right: false,
          child: GhostLoader(),
        ),
      ),
    );
  }
}

class GhostLoader extends StatefulWidget {
  const GhostLoader({super.key});
  @override
  State<GhostLoader> createState() => _GhostLoaderState();
}

class _GhostLoaderState extends State<GhostLoader> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  double _time = 0.0;

  ui.FragmentProgram? _program;
  ui.Image? _textImage;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      setState(() => _time = elapsed.inMilliseconds / 1000.0);
    })..start();
    _init();
  }

  Future<void> _init() async {
    // Load shader
    final program = await ui.FragmentProgram.fromAsset('assets/ghost_wave.glsl');
    // Rasterize text to an image, used by shader as sampler
    final textImg = await _rasterizeText('Spirit CShome');

    setState(() {
      _program = program;
      _textImage = textImg;
    });
  }

  Future<ui.Image> _rasterizeText(String text) async {
    // Render high-res text for better sampling
    const fontSize = 96.0;
    final style = const TextStyle(
      fontSize: fontSize,
      fontWeight: FontWeight.w800,
      letterSpacing: 1.0,
      color: Colors.white,
    );
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout();

    final padding = 64.0;
    final width = (tp.width + padding * 2).ceil();
    final height = (tp.height + padding * 2).ceil();

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()));
    // Transparent background (shader blends on black anyway)
    final bgPaint = Paint()..color = Colors.transparent;
    canvas.drawRect(Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()), bgPaint);

    tp.paint(canvas, Offset(padding, padding));
    final picture = recorder.endRecording();
    return picture.toImage(width, height);
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final size = Size(c.maxWidth, c.maxHeight);
      return CustomPaint(
        size: size,
        painter: _GhostPainter(
          time: _time,
          program: _program,
          textImage: _textImage,
        ),
      );
    });
  }
}

class _GhostPainter extends CustomPainter {
  _GhostPainter({
    required this.time,
    required this.program,
    required this.textImage,
  });

  final double time;
  final ui.FragmentProgram? program;
  final ui.Image? textImage;

  @override
  void paint(Canvas canvas, Size size) {
    // Black background
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.black);

    if (program == null || textImage == null) {
      // Fallback simple blinking text while loading resources
      final tp = TextPainter(
        text: TextSpan(
          text: 'Spirit CShome',
          style: TextStyle(
            color: Colors.white.withOpacity(0.7 + 0.3 * (0.5 + 0.5 * (time % 1))),
            fontWeight: FontWeight.bold,
            fontSize: 28,
          ),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: size.width);
      final off = Offset((size.width - tp.width) / 2, (size.height - tp.height) / 2);
      tp.paint(canvas, off);
      return;
    }

    final shader = program!.fragmentShader();

    // Build transformation matrix for ImageShader (identity)
    final Float64List mat = Float64List.fromList(Matrix4.identity().storage);

    // Channel 0 sampler
    final imgShader = ImageShader(textImage!, TileMode.clamp, TileMode.clamp, mat);

    // Uniforms order must match ghost_wave.glsl
    int i = 0;
    shader.setFloat(i++, size.width);           // u_resolution.x
    shader.setFloat(i++, size.height);          // u_resolution.y
    shader.setFloat(i++, time);                 // u_time
    shader.setFloat(i++, size.width / size.height); // u_aspect

    // Primary (white) and Secondary (violet) colors in 0..1
    final pr = 1.0, pg = 1.0, pb = 1.0;
    final sr = 168.0 / 255.0, sg = 144.0 / 255.0, sb = 254.0 / 255.0;

    shader.setFloat(i++, pr);
    shader.setFloat(i++, pg);
    shader.setFloat(i++, pb);
    shader.setFloat(i++, sr);
    shader.setFloat(i++, sg);
    shader.setFloat(i++, sb);

    shader.setFloat(i++, 1.25);                 // u_glow
    shader.setImageSampler(0, imgShader as ui.Image);       // u_text (binding 0)

    final paint = Paint()..shader = shader;
    canvas.drawRect(Offset.zero & size, paint);
  }

  @override
  bool shouldRepaint(covariant _GhostPainter oldDelegate) {
    return oldDelegate.time != time ||
        oldDelegate.program != program ||
        oldDelegate.textImage != textImage;
  }
}