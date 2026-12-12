import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

Future<Uint8List?> showSquareCropDialog(
    BuildContext context, Uint8List imageBytes) async {
  final GlobalKey boundaryKey = GlobalKey();

  return showDialog<Uint8List>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      title: const Text('Crop Profile Photo (1:1)'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Pinch to zoom or drag to adjust inside the circle',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: 260,
            height: 260,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  RepaintBoundary(
                    key: boundaryKey,
                    child: Container(
                      width: 260,
                      height: 260,
                      color: Colors.black,
                      child: InteractiveViewer(
                        minScale: 1.0,
                        maxScale: 4.0,
                        boundaryMargin: const EdgeInsets.all(80),
                        child: Image.memory(imageBytes, fit: BoxFit.contain),
                      ),
                    ),
                  ),
                  IgnorePointer(
                    child: Container(
                      width: 256,
                      height: 256,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, null),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () async {
            try {
              final boundary = boundaryKey.currentContext?.findRenderObject()
                  as RenderRepaintBoundary?;
              if (boundary != null) {
                final ui.Image image = await boundary.toImage(pixelRatio: 2.0);
                final byteData =
                    await image.toByteData(format: ui.ImageByteFormat.png);
                if (byteData != null && ctx.mounted) {
                  Navigator.pop(ctx, byteData.buffer.asUint8List());
                  return;
                }
              }
            } catch (_) {}
            if (ctx.mounted) Navigator.pop(ctx, imageBytes);
          },
          child: const Text('Crop & Save'),
        ),
      ],
    ),
  );
}
