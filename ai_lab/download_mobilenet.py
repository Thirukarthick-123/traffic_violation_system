import urllib.request
import zipfile
import os
import shutil

# URL for Standard SSD MobileNet V1 (COCO)
MODEL_URL = "https://storage.googleapis.com/download.tensorflow.org/models/tflite/coco_ssd_mobilenet_v1_1.0_quant_2018_06_29.zip"
ZIP_NAME = "mobilenet.zip"
EXTRACT_DIR = "mobilenet_temp"
DEST_DIR = "mobile_app/assets/models/"


def run():
    print("Downloading SSD MobileNet (Standard Compatibility)...")
    urllib.request.urlretrieve(MODEL_URL, ZIP_NAME)
    
    print("Extracting...")
    with zipfile.ZipFile(ZIP_NAME, 'r') as zip_ref:
        zip_ref.extractall(EXTRACT_DIR)
        
    # Move files
    if not os.path.exists(DEST_DIR):
        os.makedirs(DEST_DIR)

    # Rename and move for clarity
    shutil.move(f"{EXTRACT_DIR}/detect.tflite", f"{DEST_DIR}/mobilenet.tflite")
    shutil.move(f"{EXTRACT_DIR}/labelmap.txt", f"{DEST_DIR}/labels_mobilenet.txt")
    
    # Cleanup
    os.remove(ZIP_NAME)
    shutil.rmtree(EXTRACT_DIR)
    
    print("✅ Model installed to assets/models/mobilenet.tflite")

if __name__ == "__main__":
    run()
