import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

/// Loads the Food & Grocery courier navigator marker icon.
Future<BitmapDescriptor> loadFoodGroceryNavigatorIcon() async {
  try {
    return await BitmapDescriptor.asset(
      const ImageConfiguration(size: Size(48, 48)),
      'assets/navigators/food_grocery_navigator.png',
      width: 48,
    );
  } catch (_) {
    try {
      return await BitmapDescriptor.asset(
        const ImageConfiguration(size: Size(44, 44)),
        'assets/images/map_navigator_icon.png',
        width: 44,
      );
    } catch (_) {
      return BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure);
    }
  }
}

/// Draws a circular restaurant or grocery store pin icon matching the User App.
Future<BitmapDescriptor> loadSupplierPinIcon({required bool isStore}) async {
  try {
    const double size = 88.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    canvas.drawCircle(
      const Offset(size / 2, size / 2 + 2),
      34,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.25)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );

    canvas.drawCircle(
      const Offset(size / 2, size / 2),
      34,
      Paint()..color = Colors.white,
    );

    canvas.drawCircle(
      const Offset(size / 2, size / 2),
      32,
      Paint()
        ..color = const Color(0xFFFFB300)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );

    final iconData = isStore ? Icons.storefront_rounded : Icons.restaurant_rounded;
    final textPainter = TextPainter(textDirection: TextDirection.ltr);
    textPainter.text = TextSpan(
      text: String.fromCharCode(iconData.codePoint),
      style: TextStyle(
        fontSize: 38,
        fontFamily: iconData.fontFamily,
        package: iconData.fontPackage,
        color: const Color(0xFF1A1A1A),
      ),
    );
    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(
        (size - textPainter.width) / 2,
        (size - textPainter.height) / 2,
      ),
    );

    final picture = recorder.endRecording();
    final image = await picture.toImage(size.toInt(), size.toInt());
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    if (byteData != null) {
      return BitmapDescriptor.bytes(
        byteData.buffer.asUint8List(),
        width: 42,
        height: 42,
      );
    }
  } catch (_) {}
  return BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueYellow);
}
