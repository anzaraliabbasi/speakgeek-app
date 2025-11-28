from fastapi import FastAPI, HTTPException, Depends, UploadFile, File, Form, Query
from fastapi.responses import FileResponse
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials
from pydantic import BaseModel
from typing import List, Optional
import jwt
import datetime
import uuid
import json
import os
from pathlib import Path
import random
import librosa
import numpy as np
import onnxruntime as ort
from dotenv import load_dotenv

# Load environment variables
load_dotenv()
try:
    import whisper
except ImportError:
    try:
        import openai_whisper as whisper
    except ImportError:
        whisper = None
        print("⚠️ Warning: Whisper not available, speech transcription will be limited")
import re
from difflib import SequenceMatcher

app = FastAPI(title="SpeakGeek API", version="1.0.0")

# Environment configuration
ENVIRONMENT = os.getenv("ENVIRONMENT", "development")
ALLOWED_ORIGINS = os.getenv("ALLOWED_ORIGINS", "*").split(",") if os.getenv("ALLOWED_ORIGINS") != "*" else ["*"]

# CORS middleware
app.add_middleware(
    CORSMiddleware,
    allow_origins=ALLOWED_ORIGINS,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Mount static files for audio
app.mount("/audio", StaticFiles(directory="audio"), name="audio")

# Security
security = HTTPBearer()

# Mock database (in production, use a real database)
users_db = {}
tokens_db = {}

# Load mock database from file
def load_mock_db():
    try:
        with open('mock_db.json', 'r') as f:
            data = json.load(f)
            global users_db, tokens_db
            users_db = data.get('users', {})
            tokens_db = data.get('tokens', {})
            print(f"Loaded {len(users_db)} users from mock database")
    except FileNotFoundError:
        print("Mock database file not found, starting with empty database")
    except Exception as e:
        print(f"Error loading mock database: {e}")

# Save mock database to file
def save_mock_db():
    try:
        data = {
            'users': users_db,
            'tokens': tokens_db,
        }
        with open('mock_db.json', 'w') as f:
            json.dump(data, f, indent=2, default=str)
        print(f"Saved {len(users_db)} users to mock database")
    except Exception as e:
        print(f"Error saving mock database: {e}")

# Load database at startup
load_mock_db()

# JWT settings - use environment variable or fallback to default
SECRET_KEY = os.getenv("SECRET_KEY", "your-secret-key-here-change-in-production")
ALGORITHM = os.getenv("ALGORITHM", "HS256")

# Initialize ML models
whisper_model = None
accent_classifier = None

def initialize_models():
    global whisper_model, accent_classifier
    try:
        # Initialize Whisper model
        if whisper is not None:
            whisper_model = whisper.load_model("base")
            print("✅ Whisper model loaded successfully")
        else:
            print("⚠️ Whisper not available, using fallback")
        
        # Initialize ONNX accent classifier
        model_path = "../AI Model/accent_model.onnx"
        if os.path.exists(model_path):
            accent_classifier = ort.InferenceSession(model_path)
            print("✅ ONNX accent classifier loaded successfully")
        else:
            print("⚠️ ONNX model not found, using fallback")
    except Exception as e:
        print(f"❌ Error loading models: {e}")

# Initialize models at startup
initialize_models()

# Speech analysis functions
def calculate_wer_cer(reference, hypothesis):
    """Calculate Word Error Rate (WER) and Character Error Rate (CER)"""
    # Normalize inputs
    reference = reference.lower().strip() if reference else ""
    hypothesis = hypothesis.lower().strip() if hypothesis else ""
    
    reference_words = reference.split()
    hypothesis_words = hypothesis.split()
    
    # Levenshtein distance for sequences (works with any iterable)
    def levenshtein_distance_seq(seq1, seq2):
        """Calculate edit distance between two sequences"""
        if len(seq1) < len(seq2):
            return levenshtein_distance_seq(seq2, seq1)
        if len(seq2) == 0:
            return len(seq1)
        
        # Convert to lists for indexing
        s1 = list(seq1)
        s2 = list(seq2)
        
        previous_row = list(range(len(s2) + 1))
        for i, item1 in enumerate(s1):
            current_row = [i + 1]
            for j, item2 in enumerate(s2):
                insertions = previous_row[j + 1] + 1
                deletions = current_row[j] + 1
                substitutions = previous_row[j] + (0 if item1 == item2 else 1)
                current_row.append(min(insertions, deletions, substitutions))
            previous_row = current_row
        
        return previous_row[-1]
    
    # WER calculation (word-level edit distance)
    if len(reference_words) == 0:
        wer = 1.0 if len(hypothesis_words) > 0 else 0.0
    else:
        wer_errors = levenshtein_distance_seq(reference_words, hypothesis_words)
        wer = wer_errors / len(reference_words)
        # Cap WER at reasonable values (100% max as percentage, but can be higher as ratio)
        # For display purposes, we'll keep it as is since it represents actual errors
    
    # CER calculation (character-level edit distance, ignoring spaces)
    reference_chars = list(reference.replace(' ', ''))
    hypothesis_chars = list(hypothesis.replace(' ', ''))
    
    if len(reference_chars) == 0:
        cer = 1.0 if len(hypothesis_chars) > 0 else 0.0
    else:
        cer_errors = levenshtein_distance_seq(reference_chars, hypothesis_chars)
        cer = cer_errors / len(reference_chars)
    
    # Cap values at reasonable maximums (errors shouldn't exceed 200% for display)
    wer = min(wer, 2.0)  # Cap at 200%
    cer = min(cer, 2.0)  # Cap at 200%
    
    return wer, cer

def extract_audio_features(audio_path):
    """Extract audio features for accent classification"""
    try:
        # Load audio file
        y, sr = librosa.load(audio_path, sr=16000, duration=10.0)
        
        # Extract MFCCs
        mfccs = librosa.feature.mfcc(y=y, sr=sr, n_mfcc=13)
        
        # Extract pitch
        pitches, magnitudes = librosa.piptrack(y=y, sr=sr)
        pitch_values = []
        for t in range(pitches.shape[1]):
            index = magnitudes[:, t].argmax()
            pitch = pitches[index, t]
            if pitch > 0:
                pitch_values.append(pitch)
        
        mean_pitch = np.mean(pitch_values) if pitch_values else 0.0
        
        # Extract formants (simplified)
        # In a real implementation, you'd use more sophisticated formant extraction
        formant_f1 = np.mean(mfccs[1]) * 100  # Simplified F1
        formant_f2 = np.mean(mfccs[2]) * 200  # Simplified F2
        
        # Flatten MFCCs and combine with other features
        flat_mfccs = mfccs.flatten()
        
        # Pad or truncate to fixed length (2048)
        if len(flat_mfccs) < 2048:
            flat_mfccs = np.pad(flat_mfccs, (0, 2048 - len(flat_mfccs)))
        else:
            flat_mfccs = flat_mfccs[:2048]
        
        # Combine features
        features = np.concatenate([
            flat_mfccs,
            [mean_pitch, formant_f1, formant_f2]
        ])
        
        # Ensure exactly 2048 features
        if len(features) < 2048:
            features = np.pad(features, (0, 2048 - len(features)))
        else:
            features = features[:2048]
        
        return features.astype(np.float32)
    except Exception as e:
        print(f"Error extracting features: {e}")
        return np.zeros(2048, dtype=np.float32)

def classify_accent(audio_path):
    """Classify accent using ONNX model"""
    try:
        if accent_classifier is None:
            # Fallback to random classification
            return "american" if random.random() > 0.5 else "british", 0.5
        
        # Extract features
        features = extract_audio_features(audio_path)
        
        # Prepare input for ONNX model
        input_name = accent_classifier.get_inputs()[0].name
        output_name = accent_classifier.get_outputs()[0].name
        
        # Run inference
        results = accent_classifier.run([output_name], {input_name: features.reshape(1, -1)})
        scores = results[0][0]
        
        # Convert scores to probabilities
        probabilities = np.exp(scores) / np.sum(np.exp(scores))
        
        # Classify as American (0) or British (1)
        accent_class = "british" if probabilities[1] > probabilities[0] else "american"
        confidence = max(probabilities)
        
        return accent_class, confidence
    except Exception as e:
        print(f"Error in accent classification: {e}")
        return "american", 0.5

def transcribe_audio(audio_path):
    """Transcribe audio using Whisper"""
    try:
        if whisper_model is None:
            # Fallback transcription
            return "This is a sample transcription for testing purposes."
        
        result = whisper_model.transcribe(audio_path)
        return result["text"].strip()
    except Exception as e:
        print(f"Error in transcription: {e}")
        return "Transcription failed"

# Models
class UserCreate(BaseModel):
    name: str
    email: str
    password: str

class UserLogin(BaseModel):
    email: str
    password: str

class User(BaseModel):
    id: str
    name: str
    email: str
    selected_language: Optional[str] = None
    selected_accent: Optional[str] = None
    created_at: datetime.datetime
    updated_at: datetime.datetime

class UserUpdate(BaseModel):
    name: Optional[str] = None
    selected_language: Optional[str] = None
    selected_accent: Optional[str] = None

# Helper functions
def create_access_token(data: dict):
    to_encode = data.copy()
    expire = datetime.datetime.now(datetime.timezone.utc) + datetime.timedelta(days=7)
    to_encode.update({"exp": expire})
    encoded_jwt = jwt.encode(to_encode, SECRET_KEY, algorithm=ALGORITHM)
    return encoded_jwt

def verify_token(credentials: HTTPAuthorizationCredentials = Depends(security)):
    try:
        print(f"DEBUG: Verifying token: {credentials.credentials[:20]}...")
        payload = jwt.decode(credentials.credentials, SECRET_KEY, algorithms=[ALGORITHM])
        user_id = payload.get("sub")
        print(f"DEBUG: Token payload user_id: {user_id}")
        print(f"DEBUG: Users in database: {list(users_db.keys())}")
        if user_id is None or user_id not in users_db:
            print(f"DEBUG: Token verification failed - user_id: {user_id}, exists: {user_id in users_db if user_id else False}")
            raise HTTPException(status_code=401, detail="Invalid token")
        print(f"DEBUG: Token verification successful for user: {users_db[user_id].get('name')}")
        return user_id
    except jwt.ExpiredSignatureError:
        print("DEBUG: Token expired")
        raise HTTPException(status_code=401, detail="Token expired")
    except Exception as e:
        print(f"DEBUG: Token verification error: {e}")
        raise HTTPException(status_code=401, detail="Invalid token")

# Health check endpoint
@app.get("/health")
async def health_check():
    return {"status": "healthy", "message": "SpeakGeek API is running"}

# Test endpoint for debugging
@app.get("/test")
async def test_endpoint():
    return {"message": "Test endpoint working", "timestamp": datetime.datetime.utcnow().isoformat()}

# Auth endpoints
@app.post("/auth/register")
async def register(user_data: UserCreate):
    # Check if email already exists
    existing_emails = [user["email"] for user in users_db.values()]
    if user_data.email in existing_emails:
        raise HTTPException(status_code=400, detail=f"Email '{user_data.email}' is already registered. Please use a different email or try logging in.")
    
    # Validate input
    if not user_data.name or len(user_data.name.strip()) < 2:
        raise HTTPException(status_code=400, detail="Name must be at least 2 characters long")
    
    if not user_data.email or "@" not in user_data.email:
        raise HTTPException(status_code=400, detail="Please provide a valid email address")
    
    if not user_data.password or len(user_data.password) < 6:
        raise HTTPException(status_code=400, detail="Password must be at least 6 characters long")
    
    user_id = str(uuid.uuid4())
    now = datetime.datetime.now(datetime.timezone.utc)
    
    user = {
        "id": user_id,
        "name": user_data.name.strip(),
        "email": user_data.email.lower().strip(),
        "password": user_data.password,  # In production, hash the password
        "selected_language": None,
        "selected_accent": None,
        "created_at": now,
        "updated_at": now,
    }
    
    users_db[user_id] = user
    save_mock_db() # Save after creating a new user
    
    access_token = create_access_token(data={"sub": user_id})
    
    return {
        "access_token": access_token,
        "token_type": "bearer",
        "user": User(**{k: v for k, v in user.items() if k != "password"})
    }

@app.post("/auth/login")
async def login(user_data: UserLogin):
    print(f"DEBUG: Login attempt for email: {user_data.email}")
    print(f"DEBUG: Users in database: {list(users_db.keys())}")
    print(f"DEBUG: User emails: {[u.get('email') for u in users_db.values()]}")
    
    user = None
    for u in users_db.values():
        print(f"DEBUG: Checking user {u.get('email')} against {user_data.email}")
        if u["email"] == user_data.email and u["password"] == user_data.password:
            user = u
            print(f"DEBUG: Found matching user: {user.get('name')}")
            break
    
    if not user:
        print("DEBUG: No matching user found")
        raise HTTPException(status_code=401, detail="Invalid credentials")
    
    access_token = create_access_token(data={"sub": user["id"]})
    
    return {
        "access_token": access_token,
        "token_type": "bearer",
        "user": User(**{k: v for k, v in user.items() if k != "password"})
    }

@app.get("/auth/me")
async def get_current_user(user_id: str = Depends(verify_token)):
    user = users_db.get(user_id)
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    
    return User(**{k: v for k, v in user.items() if k != "password"})

@app.put("/auth/me")
async def update_user(user_update: UserUpdate, user_id: str = Depends(verify_token)):
    user = users_db.get(user_id)
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    
    update_data = user_update.model_dump(exclude_unset=True)
    update_data["updated_at"] = datetime.datetime.now(datetime.timezone.utc)
    
    user.update(update_data)
    users_db[user_id] = user
    save_mock_db()  # Save after updating user
    
    return User(**{k: v for k, v in user.items() if k != "password"})

# Speaking practice endpoints
@app.get("/speaking/topics")
async def get_topics():
    topics = [
        {"id": "1", "name": "Greetings", "description": "Basic greetings and introductions"},
        {"id": "2", "name": "Daily Life", "description": "Common daily activities"},
        {"id": "3", "name": "Travel", "description": "Travel-related conversations"},
        {"id": "4", "name": "Food & Dining", "description": "Restaurant and food vocabulary"},
        {"id": "5", "name": "Shopping", "description": "Shopping and commerce"},
        {"id": "6", "name": "Weather", "description": "Weather and climate"},
    ]
    return topics

@app.get("/speaking/sentences/{topic}")
async def get_sentences_by_topic(topic: str):
    sentences_by_topic = {
        "1": [
            "Hello, how are you today?",
            "Nice to meet you.",
            "What is your name?",
            "Where are you from?",
            "How old are you?",
        ],
        "2": [
            "I usually wake up at seven in the morning.",
            "I have breakfast before going to work.",
            "I work from nine to five.",
            "I like to exercise in the evening.",
            "I go to bed around eleven.",
        ],
        "3": [
            "I'm planning a trip to Europe.",
            "What's the best time to visit?",
            "How much does a ticket cost?",
            "Where should I stay?",
            "What are the must-see attractions?",
        ],
        "4": [
            "I would like to order the grilled salmon, please.",
            "What do you recommend?",
            "Is this dish spicy?",
            "Could I have the bill, please?",
            "The food was delicious!",
        ],
        "5": [
            "I'm looking for a gift for my friend.",
            "How much does this cost?",
            "Do you have this in a different size?",
            "Can I try this on?",
            "I'll take it.",
        ],
        "6": [
            "It looks like it might rain today.",
            "The weather is beautiful today.",
            "It's quite cold outside.",
            "The temperature is perfect.",
            "I hope it doesn't rain tomorrow.",
        ],
    }
    
    sentences = sentences_by_topic.get(topic, [])
    return sentences

@app.post("/speaking/analyze")
async def analyze_speech(
    audio: UploadFile = File(...),
    target_sentence: str = Form(...),
    user_id: str = Depends(verify_token)
):
    try:
        # Save the uploaded audio file
        audio_dir = Path("temp_audio")
        audio_dir.mkdir(exist_ok=True)
        
        audio_path = audio_dir / f"{uuid.uuid4()}.wav"
        with open(audio_path, "wb") as buffer:
            content = await audio.read()
            buffer.write(content)
        
        # Transcribe the audio
        transcribed_text = transcribe_audio(str(audio_path))
        
        # Calculate WER and CER
        wer_score, cer_score = calculate_wer_cer(target_sentence, transcribed_text)
        
        # Classify accent
        accent_class, accent_confidence = classify_accent(str(audio_path))
        
        # Calculate pronunciation score based on WER and CER
        pronunciation_score = max(0, 1 - (wer_score + cer_score) / 2)
        
        # Determine if pronunciation is completely incorrect
        is_completely_incorrect = wer_score > 0.8 or cer_score > 0.8
        
        # Generate tips based on analysis
        tips = []
        if wer_score > 0.3:
            tips.append("Try to speak more clearly and slowly")
        if cer_score > 0.2:
            tips.append("Focus on individual word pronunciation")
        if accent_confidence < 0.7:
            tips.append("Work on your accent consistency")
        if pronunciation_score < 0.7:
            tips.append("Practice difficult sounds more")
        if wer_score < 0.1 and cer_score < 0.1:
            tips.append("Excellent pronunciation! Keep it up!")
        
        # Clean up temporary file
        try:
            os.remove(audio_path)
        except:
            pass
        
        return {
            "transcribed_text": transcribed_text,
            "wer_score": round(wer_score, 3),
            "cer_score": round(cer_score, 3),
            "pronunciation_score": round(pronunciation_score, 3),
            "accent_classification": accent_class,
            "accent_confidence": round(accent_confidence, 3),
            "is_completely_incorrect": is_completely_incorrect,
            "tips": tips,
            "analysis_complete": True
        }
        
    except Exception as e:
        print(f"Error in speech analysis: {e}")
        # Return fallback analysis
        return {
            "transcribed_text": "Analysis failed - please try again",
            "wer_score": 0.5,
            "cer_score": 0.5,
            "pronunciation_score": 0.5,
            "accent_classification": "unknown",
            "accent_confidence": 0.5,
            "is_completely_incorrect": True,
            "tips": ["Please try recording again"],
            "analysis_complete": False
        }

# Listening practice endpoints
# @app.get("/listening/exercises")
# async def get_listening_exercises():
#     # Check if local audio files exist
#     audio_dir = Path("audio")
#     if audio_dir.exists():
#         exercises = []
#         flac_files = list(audio_dir.glob("*.flac"))
        
#         for i, flac_file in enumerate(flac_files):
#             json_file = flac_file.with_suffix('.json')
#             transcript = ""
            
#             if json_file.exists():
#                 try:
#                     with open(json_file, 'r') as f:
#                         data = json.load(f)
#                         transcript = data.get('transcript', '')
#                 except:
#                     pass
            
#             # Use filename for the audio URL
#             filename = flac_file.name
            
#             exercises.append({
#                 "id": str(i + 1),
#                 "title": f"Audio Exercise {i + 1}",
#                 "audio_url": f"/audio/{filename}",
#                 "transcript": transcript if transcript else f"Audio content {i + 1}",
#                 "difficulty": "Beginner" if i < 3 else "Intermediate" if i < 6 else "Advanced",
#             })
        
#         return exercises

@app.get("/listening/exercises")
async def get_listening_exercises():
    audio_dir = Path("audio")
    if audio_dir.exists():
        exercises = []
        flac_files = sorted(audio_dir.glob("*.flac"), key=lambda f: f.name)  # ✅ ensure order

        for i, flac_file in enumerate(flac_files):
            json_file = flac_file.with_suffix('.json')
            transcript = ""

            if json_file.exists():
                try:
                    with open(json_file, 'r') as f:
                        data = json.load(f)
                        transcript = data.get('transcript', '')
                except Exception as e:
                    print(f"Error reading {json_file}: {e}")

            filename = flac_file.name
            exercises.append({
                "id": str(i + 1),
                "title": f"Audio Exercise {i + 1}",
                "audio_url": f"/audio/{filename}",
                "transcript": transcript if transcript else f"Audio content {i + 1}",
                "difficulty": "Beginner" if i < 3 else "Intermediate" if i < 6 else "Advanced",
            })
        
        return exercises

    # Fallback to mock data
    exercises = [
        {
            "id": "1",
            "title": "Basic Greetings",
            "audio_url": "https://example.com/audio1.mp3",
            "transcript": "Hello, how are you today?",
            "difficulty": "Beginner",
        },
        {
            "id": "2",
            "title": "Daily Activities",
            "audio_url": "https://example.com/audio2.mp3",
            "transcript": "I usually wake up at seven in the morning.",
            "difficulty": "Beginner",
        },
        {
            "id": "3",
            "title": "Weather Conversation",
            "audio_url": "https://example.com/audio3.mp3",
            "transcript": "It looks like it might rain today.",
            "difficulty": "Intermediate",
        },
        {
            "id": "4",
            "title": "Restaurant Order",
            "audio_url": "https://example.com/audio4.mp3",
            "transcript": "I would like to order the grilled salmon, please.",
            "difficulty": "Intermediate",
        },
        {
            "id": "5",
            "title": "Travel Plans",
            "audio_url": "https://example.com/audio5.mp3",
            "transcript": "We are planning to visit Paris next summer.",
            "difficulty": "Advanced",
        },
    ]
    return exercises

@app.get("/audio/{filename}")
async def get_audio_file(filename: str):
    """Serve audio files from the audio directory"""
    audio_dir = Path("audio")
    file_path = audio_dir / filename
    
    if not file_path.exists() or not file_path.is_file():
        raise HTTPException(status_code=404, detail="Audio file not found")
    
    # Check if it's a valid audio file
    if not filename.lower().endswith(('.flac', '.mp3', '.wav', '.m4a')):
        raise HTTPException(status_code=400, detail="Invalid audio file type")
    
    return FileResponse(file_path, media_type="audio/flac")

# @app.post("/listening/check")
# async def check_listening_answer(
#     exercise_id: str,
#     user_answer: str,
#     user_id: str = Depends(verify_token)
# ):
#     # Mock exercise data
#     exercises = {
#         "1": "Hello, how are you today?",
#         "2": "I usually wake up at seven in the morning.",
#         "3": "It looks like it might rain today.",
#         "4": "I would like to order the grilled salmon, please.",
#         "5": "We are planning to visit Paris next summer.",
#     }
    
#     correct_answer = exercises.get(exercise_id, "")
    
#     # Simple similarity calculation
#     user_words = set(user_answer.lower().split())
#     correct_words = set(correct_answer.lower().split())
#     matches = len(user_words.intersection(correct_words))
#     similarity = matches / len(correct_words) if correct_words else 0
    
#     result = {
#         "score": similarity,
#         "correct_answer": correct_answer,
#         "user_answer": user_answer,
#         "is_correct": similarity >= 0.8,
#         "feedback": "Excellent! You got it right!" if similarity >= 0.8 else "Good try! Listen carefully to the pronunciation.",
#     }
    
#     return result
@app.post("/listening/check")
async def check_listening_answer(
    exercise_id: str = Query(..., description="Exercise ID"),
    user_answer: str = Query(..., description="User's answer")
):
    # This endpoint is public - no authentication required for practice
    audio_dir = Path("audio")

    # Sort files to keep consistent ordering
    flac_files = sorted(audio_dir.glob("*.flac"), key=lambda f: f.name)

    # Check if exercise_id is valid
    idx = int(exercise_id) - 1
    if idx < 0 or idx >= len(flac_files):
        raise HTTPException(status_code=404, detail="Exercise not found")

    # Get corresponding transcript
    flac_file = flac_files[idx]
    json_file = flac_file.with_suffix(".json")

    correct_answer = ""
    if json_file.exists():
        try:
            with open(json_file, "r") as f:
                content = f.read().strip()
                # Try parsing as JSON first
                try:
                    data = json.loads(content)
                    correct_answer = data.get("transcript", "")
                except json.JSONDecodeError:
                    # If not valid JSON, try to extract transcription from text format
                    if 'transcription:' in content.lower():
                        match = re.search(r'transcription\s*:\s*([^}]+)', content, re.IGNORECASE | re.DOTALL)
                        if match:
                            correct_answer = match.group(1).strip()
                            correct_answer = re.sub(r'[}\s]*$', '', correct_answer).strip()
                    else:
                        # If it's just plain text, use it as is
                        correct_answer = content
                
                # Handle case where transcript might be in JSON-like format with filename
                if isinstance(correct_answer, str):
                    # Extract transcription if it contains JSON-like format
                    if correct_answer.strip().startswith('{') and 'transcription:' in correct_answer.lower():
                        match = re.search(r'transcription\s*:\s*([^}]+)', correct_answer, re.IGNORECASE | re.DOTALL)
                        if match:
                            correct_answer = match.group(1).strip()
                            # Remove trailing brace and any JSON structure
                            correct_answer = re.sub(r'[}\s]*$', '', correct_answer).strip()
        except Exception as e:
            print(f"Error reading {json_file}: {e}")

    if not correct_answer:
        correct_answer = f"Audio content {exercise_id}"

    # Normalize correct_answer - remove any extra whitespace
    correct_answer = correct_answer.strip()
    
    # Normalize both inputs before comparison - strip whitespace
    user_answer_clean = user_answer.strip() if user_answer else ""
    correct_answer_clean = correct_answer.strip() if correct_answer else ""
    
    # Calculate similarity using the same method as in the frontend
    def calculate_similarity(str1, str2):
        # If strings are exactly the same, return 1.0
        if str1.strip().lower() == str2.strip().lower():
            return 1.0
        
        # Clean and normalize strings (remove punctuation)
        clean1 = re.sub(r'[^\w\s]', '', str1.lower().strip())
        clean2 = re.sub(r'[^\w\s]', '', str2.lower().strip())
        
        # If exact match after cleaning
        if clean1 == clean2:
            return 1.0
        
        # Empty check
        if not clean2:
            return 0.0
        if not clean1:
            return 0.0
        
        words1 = [word for word in clean1.split() if word]
        words2 = [word for word in clean2.split() if word]
        
        if not words2:
            return 0.0
        
        if not words1:
            return 0.0
        
        # Count exact word matches (position-independent)
        matches = 0
        used_indices = set()
        for word1 in words1:
            for i, word2 in enumerate(words2):
                if i not in used_indices and word1 == word2:
                    matches += 1
                    used_indices.add(i)
                    break
        
        # Similarity based on matched words (using the larger set as denominator)
        word_similarity = matches / max(len(words1), len(words2)) if max(len(words1), len(words2)) > 0 else 0.0
        
        # Also check character-level similarity
        len1 = len(clean1)
        len2 = len(clean2)
        if len2 == 0:
            return 0.0
        
        min_len = min(len1, len2)
        max_len = max(len1, len2)
        char_matches = sum(1 for i in range(min_len) if clean1[i] == clean2[i])
        char_similarity = char_matches / max_len if max_len > 0 else 0.0
        
        # Combined similarity (weighted: 70% words, 30% characters)
        similarity = word_similarity * 0.7 + char_similarity * 0.3
        
        return min(similarity, 1.0)  # Cap at 1.0
    
    # Debug logging
    print(f"DEBUG: Exercise ID: {exercise_id}")
    print(f"DEBUG: User answer: '{user_answer_clean}'")
    print(f"DEBUG: Correct answer: '{correct_answer_clean}'")
    
    similarity = calculate_similarity(user_answer_clean, correct_answer_clean)
    
    # Calculate WER and CER for more detailed feedback (use cleaned versions)
    wer, cer = calculate_wer_cer(correct_answer_clean, user_answer_clean)
    
    print(f"DEBUG: Similarity: {similarity}, WER: {wer}, CER: {cer}")
    
    # Generate detailed feedback
    feedback = []
    if similarity >= 0.9:
        feedback.append("Excellent! Perfect understanding!")
    elif similarity >= 0.8:
        feedback.append("Great job! Very close to the correct answer!")
    elif similarity >= 0.6:
        feedback.append("Good effort! You're getting there!")
    elif similarity >= 0.4:
        feedback.append("Not quite right. Listen more carefully to the pronunciation.")
    else:
        feedback.append("Try again. Focus on listening to each word carefully.")
    
    if wer > 0.3:
        feedback.append("Try to catch more words accurately.")
    if cer > 0.2:
        feedback.append("Pay attention to individual sounds and letters.")

    # Ensure correct_answer is clean (no metadata) for display
    # This should already be cleaned, but double-check
    display_correct_answer = correct_answer.strip()
    
    result = {
        "score": round(similarity, 3),
        "wer_score": round(wer, 3),
        "cer_score": round(cer, 3),
        "correct_answer": display_correct_answer,  # Clean version for display
        "user_answer": user_answer,
        "is_correct": similarity >= 0.8,
        "feedback": feedback,
        "exercise_id": exercise_id,
    }

    return result

# AI Chat endpoints
@app.post("/chat/send")
async def send_chat_message(
    message: str = Form(...),
    audio: Optional[UploadFile] = File(None),
    user_id: str = Depends(verify_token)
):
    # In a real implementation, you would:
    # 1. If audio is provided, transcribe it using Whisper
    # 2. Send the message to an AI service (OpenAI, Hugging Face, etc.)
    # 3. Return the AI response
    
    transcribed_text = ""
    if audio:
        # Mock transcription - in real app, use Whisper
        transcribed_text = "This is a mock transcription of your voice message."
    
    # Mock AI response
    responses = [
        "That's a great question! Let me help you with that.",
        "I understand what you're asking. Here's what I think...",
        "Excellent point! Here's some additional information...",
        "I'm glad you asked that. Let me explain...",
        "That's an interesting topic! Here's my perspective...",
    ]
    
    response = random.choice(responses)
    
    return {
        "message": response,
        "transcribed_text": transcribed_text,
        "timestamp": datetime.datetime.utcnow().isoformat(),
    }

# Progress tracking endpoints
@app.get("/progress/summary")
async def get_progress_summary(user_id: str = Depends(verify_token)):
    # Mock progress data with detailed metrics
    progress_data = {
        "total_practices": 25,
        "this_week": 8,
        "this_month": 18,
        "best_score": 92,
        "average_score": 78,
        "streak_days": 5,
        "total_time": 120,  # minutes
        "wer_average": 0.15,
        "cer_average": 0.08,
        "accent_match_average": 0.82,
        "pronunciation_average": 0.85,
    }
    
    return progress_data

@app.get("/progress/history")
async def get_practice_history(user_id: str = Depends(verify_token)):
    # Mock practice history with detailed metrics
    history = [
        {"date": "2024-01-15", "score": 85, "type": "speaking", "wer": 0.12, "cer": 0.06, "accent_match": 0.85, "pronunciation": 0.88},
        {"date": "2024-01-14", "score": 78, "type": "listening", "wer": 0.18, "cer": 0.10, "accent_match": 0.79, "pronunciation": 0.82},
        {"date": "2024-01-13", "score": 92, "type": "speaking", "wer": 0.08, "cer": 0.04, "accent_match": 0.91, "pronunciation": 0.94},
        {"date": "2024-01-12", "score": 81, "type": "listening", "wer": 0.15, "cer": 0.08, "accent_match": 0.83, "pronunciation": 0.86},
        {"date": "2024-01-11", "score": 76, "type": "speaking", "wer": 0.20, "cer": 0.12, "accent_match": 0.75, "pronunciation": 0.78},
        {"date": "2024-01-10", "score": 88, "type": "listening", "wer": 0.10, "cer": 0.05, "accent_match": 0.87, "pronunciation": 0.90},
        {"date": "2024-01-09", "score": 79, "type": "speaking", "wer": 0.17, "cer": 0.09, "accent_match": 0.80, "pronunciation": 0.83},
    ]
    
    return history

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000) 