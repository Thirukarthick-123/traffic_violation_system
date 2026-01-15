from fastapi import FastAPI, UploadFile, File, Form
import uvicorn
import shutil
import os
from datetime import datetime

# NOTE: AI Verification disabled due to Python 3.14 + Numpy compatibility issues.
# This server now acts as a Secure Evidence Locker.

app = FastAPI()

UPLOAD_DIR = "uploads"
os.makedirs(UPLOAD_DIR, exist_ok=True)

@app.get("/")
def home():
    return {"status": "Traffic Server Running (Storage Mode)", "docs": "/docs"}

@app.post("/upload-violation")
async def upload_violation(
    file: UploadFile = File(...), 
    type: str = Form("unknown"),
    lat: str = Form("0.0"),
    lng: str = Form("0.0"),
    timestamp: str = Form("")
):
    print(f"Received Upload: {type} at {lat},{lng}")

    # 1. Prepare Date-wise Folder
    now = datetime.now()
    date_folder = now.strftime("%Y-%m-%d")
    save_dir = os.path.join(UPLOAD_DIR, date_folder)
    os.makedirs(save_dir, exist_ok=True)
    
    # 2. Save Image directly
    time_str = now.strftime("%H-%M-%S")
    # Format: Time_Violation_Lat,Lng.jpg
    final_filename = f"{time_str}_{type}_{lat},{lng}.jpg"
    final_path = os.path.join(save_dir, final_filename)
    
    with open(final_path, "wb") as buffer:
        shutil.copyfileobj(file.file, buffer)
        
    print(f"Saved Evidence: {final_path}")
    
    # 3. Generate Challan Response
    challan = {
        "violation_id": timestamp or time_str,
        "status": "received", 
        "license_plate": "PENDING_MANUAL_REVIEW", # AI Disabled
        "objects_detected": ["Vehicle", "Person"], # Placeholder
        "fine_amount": 0, # Pending review
        "note": "Evidence Saved Securely. AI Review Pending."
    }
    
    print(f"Server Response: {challan}")
    return challan

if __name__ == "__main__":
    uvicorn.run(app, host="0.0.0.0", port=8000)

