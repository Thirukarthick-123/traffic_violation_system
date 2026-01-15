import os
from ultralytics import YOLO

# Define paths
current_dir = os.path.dirname(os.path.abspath(__file__))
assets_dir = os.path.join(current_dir, '..', 'mobile_app', 'assets', 'models')
model_path = os.path.join(assets_dir, 'yolov8n.tflite')

# Ensure assets directory exists
os.makedirs(assets_dir, exist_ok=True)

print("Downloading and exporting YOLOv8 Nano (Pretrained COCO)...")

# Load a model
model = YOLO('yolov8n.pt')  # load an official model

# Export the model
# format='tflite' creates 'yolov8n_float32.tflite' or 'yolov8n_saved_model' folder depending on version
# We will use int8 or float32. Mobile apps often prefer float32 or int8.
model.export(format='tflite') 

# Move the exported file to the assets folder
# Note: Ultralytics saves the export in the current directory usually
exported_file = 'yolov8n_float32.tflite' # Default name often
if not os.path.exists(exported_file):
    exported_file = 'yolov8n.tflite' # sometimes it's just this
    
if os.path.exists(exported_file):
    os.rename(exported_file, model_path)
    print(f"Success! Model saved to: {model_path}")
else:
    print(f"Export finished but could not auto-move. Please find the .tflite file and move it to {assets_dir}")
