import os
import json
import torch
import torch.nn as nn
from torch.utils.data import Dataset, DataLoader, random_split
from tqdm import tqdm
from jiwer import wer, cer

# Constants
FEATURE_DIR = "/home/anzar/New_project/feature_outputs"
ACCENT_CLASSES = {"american": 0, "british": 1}
FIXED_LENGTH = 2048  # Standard length for feature vectors

# Dataset class
class AccentFeatureDataset(Dataset):
    def __init__(self, feature_dir):
        self.samples = []
        for file in os.listdir(feature_dir):
            if file.endswith(".json"):
                try:
                    with open(os.path.join(feature_dir, file), 'r') as f:
                        data = json.load(f)

                    # Check required fields
                    if not all(k in data for k in ["accent", "mfccs", "pitch", "formants"]):
                        raise ValueError("Missing one or more feature fields")

                    mfccs = data["mfccs"]
                    if not isinstance(mfccs, list) or not all(isinstance(m, list) for m in mfccs):
                        raise ValueError("MFCCs must be a list of lists")

                    pitch = data["pitch"]
                    if not isinstance(pitch, (float, int)):
                        raise ValueError("Pitch must be a float or int")

                    formants = data["formants"]
                    if not all(k in formants for k in ("F1", "F2")):
                        raise ValueError("Missing formant values")

                    flat_mfcc = [x for frame in mfccs for x in frame]
                    features = flat_mfcc + [pitch, formants["F1"], formants["F2"]]

                    if len(features) < FIXED_LENGTH:
                        features += [0.0] * (FIXED_LENGTH - len(features))
                    elif len(features) > FIXED_LENGTH:
                        features = features[:FIXED_LENGTH]

                    x_tensor = torch.tensor(features, dtype=torch.float32)
                    accent = data["accent"].lower()
                    if accent not in ACCENT_CLASSES:
                        raise ValueError(f"Unknown accent label: {accent}")

                    y_tensor = ACCENT_CLASSES[accent]
                    self.samples.append((x_tensor, y_tensor))

                except Exception as e:
                    print(f"⛔ Failed to load {file}: {e}")

        if not self.samples:
            raise ValueError("❌ No valid samples found in dataset!")
        else:
            print(f"✅ Loaded {len(self.samples)} valid samples.")

    def __len__(self):
        return len(self.samples)

    def __getitem__(self, idx):
        return self.samples[idx]

# Simple classifier
class AccentClassifier(nn.Module):
    def __init__(self, input_dim):
        super().__init__()
        self.model = nn.Sequential(
            nn.Linear(input_dim, 256),
            nn.ReLU(),
            nn.Linear(256, 64),
            nn.ReLU(),
            nn.Linear(64, 2)
        )

    def forward(self, x):
        return self.model(x)

# Simulate real vs predicted transcripts for WER/CER feedback
def evaluate_pronunciation():
    # Placeholder: Replace with actual transcript comparison
    ref = "the quick brown fox jumps over the lazy dog"
    hyp = "the kwik brown focks jump over the lazi dog"

    wer_score = wer(ref, hyp)
    cer_score = cer(ref, hyp)

    print(f"🗣️ Pronunciation Feedback:")
    print(f"   🔹 Word Error Rate (WER): {wer_score:.2%}")
    print(f"   🔹 Character Error Rate (CER): {cer_score:.2%}")

# Training function
def train_model():
    dataset = AccentFeatureDataset(FEATURE_DIR)
    input_dim = len(dataset[0][0])

    train_size = int(0.8 * len(dataset))
    val_size = len(dataset) - train_size
    train_data, val_data = random_split(dataset, [train_size, val_size])

    train_loader = DataLoader(train_data, batch_size=32, shuffle=True)
    val_loader = DataLoader(val_data, batch_size=32)

    model = AccentClassifier(input_dim)
    criterion = nn.CrossEntropyLoss()
    optimizer = torch.optim.Adam(model.parameters(), lr=0.001)

    for epoch in range(10):
        model.train()
        total_loss = 0
        for x_batch, y_batch in tqdm(train_loader, desc=f"Epoch {epoch+1}/10"):
            optimizer.zero_grad()
            outputs = model(x_batch)
            loss = criterion(outputs, y_batch)
            loss.backward()
            optimizer.step()
            total_loss += loss.item()

        print(f"Epoch {epoch+1} Loss: {total_loss/len(train_loader):.4f}")

        # Validation
        model.eval()
        correct, total = 0, 0
        with torch.no_grad():
            for x_batch, y_batch in val_loader:
                outputs = model(x_batch)
                _, preds = torch.max(outputs, 1)
                correct += (preds == y_batch).sum().item()
                total += y_batch.size(0)

        accuracy = correct / total
        print(f"✅ Validation Accuracy: {accuracy:.2%}")

    torch.save(model.state_dict(), "accent_classifier.pth")
    print("✅ Model training complete and saved to 'accent_classifier.pth'")

    # TorchScript export
    scripted_model = torch.jit.script(model)
    scripted_model.save("accent_model_scripted.pt")
    print("✅ TorchScript model saved as 'accent_model_scripted.pt'")

    # Pronunciation feedback
    evaluate_pronunciation()

if __name__ == "__main__":
    train_model()
