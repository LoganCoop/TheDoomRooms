import base64
import os

# Image data (base64 encoded PNG files from attachments)
images = {
    "pistol_idle.png": "",  # Will be populated with the actual base64 data
    "pistol_fire1.png": "",
    "pistol_fire2.png": "",
    "pistol_fire3.png": ""
}

# The script will save the images when the base64 data is provided
print("Ready to save gun sprite frames")