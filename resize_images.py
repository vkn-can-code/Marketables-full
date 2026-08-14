import os
from PIL import Image

images = [
    r"C:\Users\vivek\.gemini\antigravity-ide\brain\1ff41462-87e0-4349-acd8-cc23ee3fc3fc\chromebook_dashboard_1786463113332.png",
    r"C:\Users\vivek\.gemini\antigravity-ide\brain\1ff41462-87e0-4349-acd8-cc23ee3fc3fc\chromebook_course_view_1786463186159.png",
    r"C:\Users\vivek\.gemini\antigravity-ide\brain\1ff41462-87e0-4349-acd8-cc23ee3fc3fc\chromebook_market_data_1786463350554.png",
    r"C:\Users\vivek\.gemini\antigravity-ide\brain\1ff41462-87e0-4349-acd8-cc23ee3fc3fc\chromebook_subscription_1786463371641.png"
]

target_width = 1920
target_height = 1080

for img_path in images:
    if os.path.exists(img_path):
        img = Image.open(img_path)
        # It's 1024x1024. We want 16:9 ratio.
        # Crop center to 1024 x (1024 * 9/16) -> 1024 x 576
        w, h = img.size
        new_h = int(w * 9 / 16)
        
        top = (h - new_h) / 2
        bottom = (h + new_h) / 2
        
        cropped_img = img.crop((0, top, w, bottom))
        
        # Resize to 1920x1080
        final_img = cropped_img.resize((target_width, target_height), Image.Resampling.LANCZOS)
        
        out_path = img_path.replace(".png", "_16x9.png")
        final_img.save(out_path)
        print(f"Saved: {out_path}")
    else:
        print(f"Not found: {img_path}")
