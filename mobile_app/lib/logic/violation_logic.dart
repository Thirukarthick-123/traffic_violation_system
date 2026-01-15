import 'dart:math';

class ViolationLogic {
  /// Checks for violations in a list of recognitions.
  /// Returns a ViolationType string if found, else null.
  static String? checkViolation(List<dynamic> recognitions) {
    bool hasMotorbike = false;
    bool hasNoHelmet = false;
    
    // Simple logic: if 'motorbike' and 'no-helmet' are in the frame
    // In a real scenario, we'd check IoU (Intersection over Union)
    
    for (var res in recognitions) {
      String label = res["detectedClass"];
      double score = res["confidenceInClass"];
      
      if (score < 0.5) continue;

      // DEMO MODE: 
      // Trigger if we see Person + (Motorbike OR Bicycle OR Car)
      if (label == 'motorcycle' || label == 'motorbike' || label == 'bicycle' || label == 'car') {
        hasMotorbike = true;
      }

      if (label == 'person') {
        hasNoHelmet = true; 
      }
    }

    if (hasMotorbike && hasNoHelmet) {
      return 'NO_HELMET_DETECTED'; 
    }



    // TODO: Implement Triple Riding logic (count persons on bike)
    
    return null;
  }
}
