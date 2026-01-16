import 'package:camera/camera.dart';
import 'package:flutter_tflite/flutter_tflite.dart';

class AIService {
  static bool isModelLoaded = false;

  static Future<void> loadModel() async {
    try {
      String? res = await Tflite.loadModel(
        model: "assets/models/mobilenet.tflite",
        labels: "assets/models/labels_mobilenet.txt",
        numThreads: 4, // 4 Threads is safe for CPU and faster than 1
        isAsset: true,
        useGpuDelegate: false, // Keep False to prevent crash
      );




      print("Model Loaded: $res");
      isModelLoaded = true;
    } catch (e) {
      print("Failed to load model: $e");
    }
  }

  static Future<List<dynamic>?> runDetection(CameraImage img) async {
    if (!isModelLoaded) return null;

    // Run inference on the camera frame
    // Note: YOLO models usually input 640x640. 
    // Tflite.detectObjectOnFrame handles some resizing, but performance depends on the model.
    var recognitions = await Tflite.detectObjectOnFrame(
      bytesList: img.planes.map((plane) {
        return plane.bytes;
      }).toList(),
      model: "SSDMobileNet", 
      imageHeight: img.height,
      imageWidth: img.width,
      imageMean: 127.5, 
      imageStd: 127.5, 
      numResultsPerClass: 5, // Reduced from 10 to avoid box clutter
      threshold: 0.45, // Higher confidence to filter weak/false detections
    );






    return recognitions;
  }
}
