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
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.yuv420,
    );

    await _controller!.initialize();
    if (!mounted) return;

    setState(() {
      _isInit = true;
    });

    _controller?.startImageStream((CameraImage img) {
        if (!_isDetecting) {
            _isDetecting = true;
            _imageWidth = img.width.toDouble();
            _imageHeight = img.height.toDouble();
            
            AIService.runDetection(img).then((recognitions) async {
               if(mounted) {
                   // DEBUG: Print everything BEFORE filter
                   if (recognitions != null && recognitions.isNotEmpty) {
                      print("RAW RECOGNITIONS: $recognitions");
                   }

                   // 1. FILTER: (DISABLED AGAIN TO RESTORE FUNCTIONALITY)
                   // We will show EVERYTHING the AI sees to prove it works.
                   
                   List<dynamic> filteredRecognitions = [];
                   if (recognitions != null) {
                      filteredRecognitions = recognitions; // PASS EVERYTHING
                   }





                   setState(() {
                       _recognitions = filteredRecognitions;
                   });
                   
                   // DEBUG PRINT
                   if (filteredRecognitions.isNotEmpty) {
                      print("TRAFFIC OBJECTS: $filteredRecognitions");
                   }

                   // 2. CHECK VIOLATION on filtered list
                   if (filteredRecognitions.isNotEmpty) {
                     String? violationType = ViolationLogic.checkViolation(filteredRecognitions);
                     if (violationType != null) {
                        final now = DateTime.now();
                        // Throttle: Only capture once every 5 seconds
                        if (now.difference(_lastViolationTime).inSeconds > 5) {
                          _lastViolationTime = now;
                          // Run capture on separate thread/async to not block UI
                          _captureEvidence(violationType);
                        }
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

  
  void _startStream() {
      _controller?.startImageStream((CameraImage img) {
        if (!_isDetecting) {
            _isDetecting = true;
            _imageWidth = img.width.toDouble();
            _imageHeight = img.height.toDouble();
            AIService.runDetection(img).then((recognitions) {
               if(mounted) {
                   setState(() {
                       _recognitions = recognitions;
                   });
                   if (recognitions != null) {
                     String? v = ViolationLogic.checkViolation(recognitions);
                     if (v != null && DateTime.now().difference(_lastViolationTime).inSeconds > 5) {
                        _lastViolationTime = DateTime.now();
                        _captureEvidence(v);
                     }
                   }
               }
               _isDetecting = false;
            });
        }
    });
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
      body: Stack(
        children: [
          CameraPreview(_controller!),
          DetectorWidget(
              results: _recognitions,
              previewH: _imageHeight?.toInt() ?? 0,
              previewW: _imageWidth?.toInt() ?? 0,
              screenH: screen.height,
              screenW: screen.width,
          ),
        ],
      ),
    );
  }

}

