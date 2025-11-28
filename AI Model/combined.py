import os
import json

FEATURE_FOLDER = "feature_outputs"
TRANSCRIPT_FOLDER = "transcriptions"
COMBINED_OUTPUT_FOLDER = "combined_data"

os.makedirs(COMBINED_OUTPUT_FOLDER, exist_ok=True)

for filename in os.listdir(FEATURE_FOLDER):
    if filename.endswith(".json"):
        feature_path = os.path.join(FEATURE_FOLDER, filename)
        transcript_path = os.path.join(TRANSCRIPT_FOLDER, filename)

        if not os.path.exists(transcript_path):
            print(f"⚠️ No transcription found for: {filename}")
            continue

        with open(feature_path, "r") as f:
            features = json.load(f)

        with open(transcript_path, "r") as t:
            transcript_data = json.load(t)

        combined = {
            "filename": transcript_data["filename"],
            "transcription": transcript_data["transcription"],
            "features": features
        }

        output_path = os.path.join(COMBINED_OUTPUT_FOLDER, filename)
        with open(output_path, "w") as out:
            json.dump(combined, out, indent=2)
        print(f"✅ Combined and saved: {output_path}")
