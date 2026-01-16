import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'dart:io';
import 'package:geolocator/geolocator.dart';
import 'package:traffic_violation_system/services/ai_service.dart';
import 'package:traffic_violation_system/ui/detector_widget.dart';
import 'package:traffic_violation_system/logic/violation_logic.dart';
import 'package:traffic_violation_system/database/violation_db.dart';
import 'package:traffic_violation_system/services/sync_service.dart';

class CameraView extends StatefulWidget {
  const CameraView({super.key});

  @override
  State<CameraView> createState() => _CameraViewState();
}

class _CameraViewState extends State<CameraView> {

  CameraController? _controller;
  bool _isInit = false;

  bool _isDetecting = false;
  List<dynamic>? _recognitions;
  double? _imageWidth;
  double? _imageHeight;
  
  DateTime _lastViolationTime = DateTime.fromMillisecondsSinceEpoch(0);
  int _violationFrameCount = 0; // To track stability of detection

  @override

  void initState() {
    super.initState();
    _initCamera();
    AIService.loadModel();
  }

  Future<void> _initCamera() async {
    final cameras = await availableCameras();
    if (cameras.isEmpty) return;

    final firstCamera = cameras.firstWhere(
      (cam) => cam.lensDirection == CameraLensDirection.back,
      orElse: () => cameras.first,
    );

    _controller = CameraController(
      firstCamera,
      ResolutionPreset.medium, // Balanced for FPS & ML Performance (480p/720p)
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.yuv420,
    );

    await _controller!.initialize();
    if (!mounted) return;

    setState(() {
      _isInit = true;
    });

    // Start the stream
    _startStream();
  }

  void _startStream() {
      int frameCounter = 0;
      _controller?.startImageStream((CameraImage img) {
         frameCounter++;
         if (frameCounter % 3 != 0) return; // Throttling: Process every 3rd frame

        if (!_isDetecting) {
            _isDetecting = true;
            _imageWidth = img.width.toDouble();
            _imageHeight = img.height.toDouble();
            
            AIService.runDetection(img).then((recognitions) {
               if(mounted) {
                   // 1. STRICT TRAFFIC FILTER
                   final validLabels = {
                      'person', 'bicycle', 'car', 'motorcycle', 'motorbike', 'scooter',
                      'bus', 'truck', 'van', 'suv',
                      'traffic light', 'stop sign', 
                      'cell phone', 'mobile phone', 'phone',
                      'backpack', 'helmet', 'hat'
                   };
                   
                   List<dynamic> filteredRecognitions = [];
                   if (recognitions != null) {
                      filteredRecognitions = recognitions.where((r) {
                          var rawLabel = r['detectedClass'] ?? r['label'];
                          String label = rawLabel.toString().trim().toLowerCase();
                          return validLabels.contains(label); 
                      }).toList();
                   }

                   // 2. Update UI
                   setState(() {
                       _recognitions = filteredRecognitions;
                   });
                   
                   // 3. ROBUST VIOLATION CHECK
                   if (filteredRecognitions.isNotEmpty) {
                     // Returns a list of violations now
                     List<String> violations = ViolationLogic.checkViolation(filteredRecognitions);
                     
                     if (violations.isNotEmpty) {
                        _violationFrameCount++;
                        
                        // REQUIRE 5 CONSECUTIVE FRAMES (~1.0s depending on FPS) to confirm
                        if (_violationFrameCount >= 5) {
                             // Combine violations, e.g. "TRIPLE_RIDING_DETECTED + NO_HELMET_DETECTED"
                             String combinedViolation = violations.join(" + ");
                             
                             if (DateTime.now().difference(_lastViolationTime).inSeconds > 5) {
                                _lastViolationTime = DateTime.now();
                                _violationFrameCount = 0;
                                _captureEvidence(combinedViolation);
                             }
                        }
                     } else {
                        // Reset if no violation found in this frame
                        _violationFrameCount = 0;
                     }
                   }
               }
               _isDetecting = false;
            });
        }
    });
  }

  Future<void> _captureEvidence(String type) async {
    print("VIOLATION: $type");
    try {
      // pause stream to take picture (not always needed but safer)
      await _controller?.stopImageStream();
      
      final XFile image = await _controller!.takePicture();
      
      // Get GPS
      Position? position;
      try {
        position = await _getCurrentLocation();
      } catch (e) {
        print("GPS Error: $e");
      }

      // Save to DB
      final violation = Violation()
        ..type = type
        ..timestamp = DateTime.now()
        ..imagePath = image.path
        ..latitude = position?.latitude ?? 0.0
        ..longitude = position?.longitude ?? 0.0;
        
      await ViolationDatabase.addViolation(violation);
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Violation Recorded: $type')),
      );

      // resume stream
      await Future.delayed(const Duration(milliseconds: 500));
      _startStream(); 
      
    } catch (e) {
      print("Error capturing: $e");
      // Try to restart stream if it crashed
      _startStream();
    }
  }

  Future<Position> _getCurrentLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return Future.error('Location services are disabled.');
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return Future.error('Location permissions are denied');
      }
    }
    
    return await Geolocator.getCurrentPosition();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isInit || _controller == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    
    // Get screen size
    Size screen = MediaQuery.of(context).size;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Traffic Violation AI'),
        actions: [
          IconButton(
            icon: const Icon(Icons.cloud_upload),
            onPressed: () async {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Syncing data to cloud...')),
              );
              await SyncService.syncData();
            },
          )
        ],
      ),
      body: Center(
        child: AspectRatio(
          aspectRatio: _controller!.value.aspectRatio,
          child: LayoutBuilder(
            builder: (context, constraints) {
              return Stack(
                children: [
                  CameraPreview(_controller!),
                  DetectorWidget(
                      results: _recognitions,
                      previewH: _imageHeight?.toInt() ?? 0,
                      previewW: _imageWidth?.toInt() ?? 0,
                      screenH: constraints.maxHeight,
                      screenW: constraints.maxWidth,
                  ),
                ],
              );
            }
          ),
        ),
      ),
    );
  }
}
