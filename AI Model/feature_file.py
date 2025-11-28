import os
import json
import librosa
import numpy as np
import parselmouth
import soundfile as sf
import time

# --------- Folder Paths ---------
FLAC_FOLDER = "audio_files/american_flac"
WAV_FOLDER = "audio_files/american_wav"
OUTPUT_FOLDER = "feature_outputs"

os.makedirs(OUTPUT_FOLDER, exist_ok=True)

def extract_features(file_path):
    # Load only first 10 seconds
    y, sr = librosa.load(file_path, sr=16000, duration=10.0)

    # ---- MFCCs ----
    mfccs = librosa.feature.mfcc(y=y, sr=sr, n_mfcc=13)

    # ---- Pitch and Formants using Parselmouth ----
    try:
        snd = parselmouth.Sound(file_path)

        # -- Pitch (mean of voiced frequency array) --
        pitch = snd.to_pitch()
        freqs = pitch.selected_array['frequency']
        voiced_freqs = freqs[freqs > 0]  # remove unvoiced parts
        mean_pitch_value = float(np.mean(voiced_freqs)) if len(voiced_freqs) > 0 else None

        # -- Formants at midpoint --
        formant = snd.to_formant_burg()
        mid_time = snd.get_total_duration() / 2
        f1 = formant.get_value_at_time(1, mid_time)
        f2 = formant.get_value_at_time(2, mid_time)

    except Exception as e:
        print(f"Pitch/Formant extraction failed for {file_path}: {e}")
        mean_pitch_value = None
        f1 = None
        f2 = None

    features = {
        "accent": "american",
        "mfccs": mfccs.T.tolist(),
        "pitch": round(mean_pitch_value, 2) if mean_pitch_value else None,
        "formants": {
            "F1": round(f1, 2) if f1 else None,
            "F2": round(f2, 2) if f2 else None
        }
    }

    return features

def process_audio_folder(folder_path):
    for filename in os.listdir(folder_path):
        if filename.endswith(".flac") or filename.endswith(".wav"):
            file_path = os.path.join(folder_path, filename)

            # Skip long files (>15 sec)
            try:
                duration = librosa.get_duration(path=file_path)  # ✅ Fixed
                if duration > 15.0:
                    print(f"⏭️ Skipping (too long): {filename}")
                    continue
            except Exception as e:
                print(f"⚠️ Could not determine duration of {filename}: {e}")
                continue

            print(f"🎧 Processing: {filename}")
            start_time = time.time()

            try:
                features = extract_features(file_path)
                output_filename = os.path.splitext(filename)[0] + ".json"
                output_path = os.path.join(OUTPUT_FOLDER, output_filename)

                with open(output_path, "w") as f:
                    json.dump(features, f, indent=2)

                elapsed = time.time() - start_time
                print(f"✅ Saved to: {output_path} (⏱ {elapsed:.2f}s)\n")

            except Exception as e:
                print(f"❌ Error with {filename}: {e}")

# --------- Run both folders ---------
process_audio_folder(FLAC_FOLDER)
process_audio_folder(WAV_FOLDER)
