// Generates the app icon and splash artwork as PNGs.
// Run with:  flutter test tool/gen_icons_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

const _green1 = Color(0xFF0FA855);
const _green2 = Color(0xFF006B32);

Future<void> _save(WidgetTester tester, GlobalKey key, String path) async {
  await tester.runAsync(() async {
    final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File(path)
      ..createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

/// Glyph: white "buildings" mark with a soft drop shadow.
Widget _glyph(double size) => Icon(
      PhosphorIconsFill.buildings,
      size: size,
      color: Colors.white,
      shadows: [Shadow(color: Colors.black.withValues(alpha: 0.18), blurRadius: size * 0.06, offset: Offset(0, size * 0.03))],
    );

Widget _tile({required double size, required bool rounded, required double glyph}) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: rounded ? BorderRadius.circular(size * 0.23) : null,
        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [_green1, _green2]),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Subtle top-left sheen for depth.
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: rounded ? BorderRadius.circular(size * 0.23) : null,
                gradient: RadialGradient(
                  center: const Alignment(-0.7, -0.8),
                  radius: 1.1,
                  colors: [Colors.white.withValues(alpha: 0.22), Colors.white.withValues(alpha: 0)],
                ),
              ),
            ),
          ),
          _glyph(glyph),
        ],
      ),
    );

void main() {
  testWidgets('generate branding pngs', (tester) async {
    await tester.runAsync(() async {
      final loader = FontLoader('packages/phosphor_flutter/PhosphorFill')
        ..addFont(rootBundle.load('packages/phosphor_flutter/lib/fonts/Phosphor-Fill.ttf'));
      await loader.load();
    });

    final jobs = <(String, Widget, double)>[
      // Legacy/iOS icon: full-bleed square (OS applies its own mask).
      ('assets/branding/icon.png', _tile(size: 1024, rounded: false, glyph: 540), 1024),
      // Android adaptive foreground: glyph inside the 66% safe zone, transparent bg.
      ('assets/branding/icon_foreground.png', SizedBox(width: 1024, height: 1024, child: Center(child: _glyph(400))), 1024),
      // Splash logo (Android 12 crops to a circle — keep glyph centred & small).
      ('assets/branding/splash_logo.png', _tile(size: 512, rounded: true, glyph: 270), 512),
    ];

    for (final (path, widget, size) in jobs) {
      final key = GlobalKey();
      await tester.binding.setSurfaceSize(Size(size, size));
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: Center(child: RepaintBoundary(key: key, child: widget)),
      ));
      await tester.pump();
      await _save(tester, key, path);
    }
  });
}
