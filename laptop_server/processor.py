from ultralytics import YOLO
import easyocr
import cv2
import numpy as np

# Load powerful models once
print("Loading verification models... (This may take a moment)")
# using 'yolov8m.pt' (Medium) or 'yolov8l.pt' (Large) for better accuracy than mobile
model = YOLO("yolov8n.pt") 
reader = easyocr.Reader(['en'])

def verify_violation(image_path):
    """
    1. Reads image
    2. Runs YOLOv8 to confirm objects
    3. Runs OCR to find text (License Plate)
    """
    img = cv2.imread(image_path)
    
    # 1. Verification (Detection)
    results = model(img)
    
    detected_objects = []
    violation_confirmed = False
    
    # Simple logic: If we see a Person and Motorbike, we confirm it
    # Real logic would check for specific "no-helmet" class
    for r in results:
        for box in r.boxes:
            cls_id = int(box.cls[0])
            label = model.names[cls_id]
            conf = float(box.conf[0])
            detected_objects.append({"label": label, "confidence": conf})
            
            if label in ['person', 'motorcycle']:
                violation_confirmed = True

    # 2. OCR (License Plate)
    # Read text from the image
    ocr_results = reader.readtext(img)
    license_plate = "UNKNOWN"
    
    for (bbox, text, prob) in ocr_results:
        # Simple filter: License plates usually have numbers and uppercase letters
        if len(text) > 4 and any(c.isdigit() for c in text):
            license_plate = text.upper()
            break
            
    return {
        "confirmed": violation_confirmed,
        "objects": detected_objects,
        "license_plate": license_plate
    }
