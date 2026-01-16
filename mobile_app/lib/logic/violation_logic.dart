import 'dart:math';

class ViolationLogic {
  /// Checks for violations in a list of recognitions.
  /// Returns a List of ViolationType strings.
  static List<String> checkViolation(List<dynamic> recognitions) {
    bool hasMotorbike = false;
    bool hasMobile = false;
    int personCount = 0;
    
    for (var res in recognitions) {
      // Handle both 'detectedClass' (SSD) and 'label' (YOLO/Classifier) keys
      String rawLabel = res["detectedClass"] ?? res["label"] ?? "unknown";
      String label = rawLabel.toString().toLowerCase().trim();
      double score = res["confidenceInClass"] ?? res["confidence"] ?? 0.0;
      
      // Filter out low confidence at the logic level too
      if (score < 0.45) continue;

      if (label == 'motorcycle' || label == 'motorbike' || label == 'scooter' || label == 'bicycle') {
        hasMotorbike = true;
      }
      if (label == 'person') {
        personCount++;
      }
      if (label == 'cell phone' || label == 'mobile phone' || label == 'phone') {
        hasMobile = true;
      }
    }

    List<String> violations = [];

    // 1. Triple Riding (More than 2 people and a bike present)
    if (hasMotorbike && personCount > 2) {
       violations.add('TRIPLE_RIDING_DETECTED');
    }

    // 2. Using Mobile
    if (personCount > 0 && hasMobile) {
       violations.add('DRIVER_USING_MOBILE');
    }
    
    // 3. No Helmet (Simplified: Person + Bike)
    // In a real app we would check for 'helmet' object on the person.
    // For this demo, if we see a Bike + Person, we flag it.
    // To reduce false positives, maybe only if we DON'T see a helmet object? 
    // But currently we don't reliably detect helmets.
    if (hasMotorbike && personCount > 0) {
       violations.add('NO_HELMET_DETECTED'); 
    }
    
    return violations;
  }
}
