import 'package:flutter/material.dart';

class DetectorWidget extends StatelessWidget {
  final List<dynamic>? results;
  final int previewH;
  final int previewW;
  final double screenH;
  final double screenW;

  const DetectorWidget({
    super.key,
    required this.results,
    required this.previewH,
    required this.previewW,
    required this.screenH,
    required this.screenW,
  });

  @override
  Widget build(BuildContext context) {
    if (results == null) return Container();

    return Stack(
      children: results!.map((res) {
        // TFLite results: {detectedClass: "person", confidenceInClass: 0.8, rect: {x: 0.1, y: 0.2, w: 0.3, h: 0.4}}
        var x = res["rect"]["x"];
        var w = res["rect"]["w"];
        var y = res["rect"]["y"];
        var h = res["rect"]["h"];
        String label = res["detectedClass"] ?? res["label"] ?? "Unknown";
        double score = res["confidenceInClass"] ?? res["confidence"] ?? 0.0;

        // Adjust coordinates to screen size
        // Assuming CameraPreview covers the screen (BoxFit.cover) or similar
        // This is a simplification; handling aspect ratio correctly requires more math.
        var _x = x * screenW;
        var _w = w * screenW;
        var _y = y * screenH;
        var _h = h * screenH;

        return Positioned(
          left: _x,
          top: _y,
          width: _w,
          height: _h,
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(color: Colors.red, width: 3),
            ),
            child: Text(
              "$label ${(score * 100).toStringAsFixed(0)}%",
              style: TextStyle(
                color: Colors.white,
                background: Paint()..color = Colors.red,
                fontSize: 14,
              ),
            ),

          ),
        );
      }).toList(),
    );
  }
}
