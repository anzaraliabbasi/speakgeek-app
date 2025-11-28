import os
import whisper
import json
import time

# Paths
FLAC_FOLDER = "audio_files/american_flac"
WAV_FOLDER = "audio_files/american_wav"
OUTPUT_FOLDER = "transcriptions"

# Create output folder if it doesn't exist
os.makedirs(OUTPUT_FOLDER, exist_ok=True)

# Load whisper model
print("🔄 Loading Whisper model...")
model = whisper.load_model("base")  # You can try "small", "medium", "large"

def transcribe_file(file_path):
    try:
        result = model.transcribe(file_path)
        return result["text"]
    except Exception as e:
        print(f"❌ Failed to transcribe {file_path}: {e}")
        return None

def transcribe_folder(folder_path):
    for filename in os.listdir(folder_path):
        if filename.lower().endswith((".flac", ".wav")):
            file_path = os.path.join(folder_path, filename)
            print(f"🎤 Transcribing: {filename}")
            start = time.time()
            text = transcribe_file(file_path)

            if text:
                output_filename = os.path.splitext(filename)[0] + ".json"
                output_path = os.path.join(OUTPUT_FOLDER, output_filename)
                with open(output_path, "w") as f:
                    json.dump({
                        "filename": filename,
                        "transcription": text
                    }, f, indent=2)
                print(f"✅ Saved to: {output_path} (⏱ {round(time.time() - start, 2)}s)")
            else:
                print(f"⚠️ Skipped: {filename}")

# Process both folders
transcribe_folder(FLAC_FOLDER)
transcribe_folder(WAV_FOLDER)
