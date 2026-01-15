# How to Train YOLOv8 for Traffic Violations

## 1. Data Collection & Labeling
1.  **Collect Images:** Capture video of traffic or download datasets.
2.  **Upload to Roboflow:**
    -   Create a new project "Traffic Violation".
    -   Upload images.
3.  **Annotate:**
    -   Draw boxes around `motorbike`.
    -   Draw boxes around `person` (rider).
    -   Draw boxes around `helmet`.
    -   Draw boxes around `no-helmet` (visible head).
4.  **Export:**
    -   Format: **YOLOv8**
    -   Select "Download Zip" or get the API Key snippet.

## 2. Train on Google Colab
Open a new Colab Notebook and run:

```python
# Install YOLO
!pip install ultralytics

from ultralytics import YOLO

# Load model
model = YOLO('yolov8n.pt')  # Nano model

# Train
# Upload your data.yaml from Roboflow
model.train(data='path/to/data.yaml', epochs=50, imgsz=640)
```

## 3. Export to TFLite
After training, export the model for mobile use:

```python
model.export(format='tflite')
```

## 4. Deploy
1.  Download `best_float32.tflite` (or similar name).
2.  Rename to `yolov8n.tflite`.
3.  Place in `mobile_app/assets/models/`.
4.  Update `mobile_app/assets/models/labels.txt` with your class names.
