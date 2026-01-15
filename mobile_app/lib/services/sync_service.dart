import 'dart:io';
import 'package:http/http.dart' as http;

import 'package:traffic_violation_system/database/violation_db.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class SyncService {
  
  static String get SERVER_URL {
      // Default to localhost if .env fails, but it should load
      String ip = dotenv.env['SERVER_IP'] ?? '192.168.1.100';
      String port = dotenv.env['SERVER_PORT'] ?? '8000';
      return "http://$ip:$port/upload-violation";
  }
  
  static Future<bool> checkConnection() async {
    try {
      // Just check the root / endpoint or the docs endpoint to see if server is alive
      String rootUrl = SERVER_URL.replaceAll("/upload-violation", "/");
      final response = await http.get(Uri.parse(rootUrl)).timeout(const Duration(seconds: 2));
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }


  static Future<int> syncData() async {
    String url = SERVER_URL;
    print("------------------------------------------------");
    print("SYNC STARTED");
    print("Target Server: $url");
    print("------------------------------------------------");

    final unsynced = await ViolationDatabase.getUnsyncedViolations();
    if (unsynced.isEmpty) {
        print("No unsynced violations found.");
        return 0;
    }

    int successCount = 0;
    
    for (var v in unsynced) {
      if (File(v.imagePath).existsSync()) {
        try {
           var request = http.MultipartRequest('POST', Uri.parse(SERVER_URL));
           
           // Add Metadata
           request.fields['type'] = v.type;
           request.fields['lat'] = v.latitude.toString();
           request.fields['lng'] = v.longitude.toString();
           request.fields['timestamp'] = v.timestamp.toIso8601String();

           // Add Image
           request.files.add(await http.MultipartFile.fromPath('file', v.imagePath));
           
           print("Uploading ${v.id} to $SERVER_URL...");
           var response = await request.send();

           if (response.statusCode == 200) {
              print("Uploaded Success!");
              
              // Read response (Challan)
              final respStr = await response.stream.bytesToString();
              print("Server Response: $respStr");

              v.isSynced = true;
              v.syncedTime = DateTime.now(); // Mark time for 24h deletion
              await ViolationDatabase.addViolation(v);
              successCount++;

           } else {
             print("Upload Failed: ${response.statusCode}");
           }
        } catch (e) {
          print("Connection Error: $e");
          // Rethrow so UI knows connection failed
          throw Exception("Connection Failed: $e"); 
        }
      }
    }
    
    // Clean up old synced files
    await ViolationDatabase.cleanupOldViolations();
    
    return successCount;

  }

}

