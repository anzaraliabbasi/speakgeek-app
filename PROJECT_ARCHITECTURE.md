# 📐 SpeakGeek Project Architecture

Complete overview of how the SpeakGeek app works, connects, and uses databases.

---

## 🏗️ System Architecture

```
┌─────────────────┐         HTTP/HTTPS         ┌─────────────────┐
│                 │ ◄─────────────────────────► │                 │
│  Flutter App    │      API Calls (Dio)      │  FastAPI        │
│  (Frontend)     │                            │  Backend        │
│                 │                            │                 │
│  - Dart/Flutter │                            │  - Python       │
│  - Provider     │                            │  - FastAPI      │
│  - State Mgmt   │                            │  - Uvicorn      │
└─────────────────┘                            └─────────────────┘
                                                       │
                                                       │ Reads/Writes
                                                       ▼
                                              ┌─────────────────┐
                                              │  JSON Database  │
                                              │  mock_db.json   │
                                              │                 │
                                              │  (Development)  │
                                              └─────────────────┘
```

---

## 📱 Flutter App Structure

### **Configuration Layer**
- **File:** `lib/config/app_config.dart`
- **Purpose:** Stores backend URL/IP address
- **Key Variables:**
  ```dart
  static const String backendIp = '192.168.100.11';  // Local IP
  static const int backendPort = 8000;
  static String get baseUrl => 'http://$backendIp:$backendPort';
  ```
- **For Production:** Change to `https://your-backend-url.com`

### **Service Layer**

#### 1. **API Service** (`lib/services/api_service.dart`)
- **Purpose:** All HTTP communication with backend
- **Technology:** Dio (HTTP client)
- **Features:**
  - Automatic token injection via interceptors
  - Error handling
  - Timeout configuration
  - Base URL from `AppConfig`

**Key Methods:**
```dart
- login(email, password)
- register(name, email, password)
- getCurrentUser()
- analyzeSpeech(audioFile, targetSentence)
- getTopics()
- getListeningExercises()
- sendChatMessage(message)
- getProgress()
```

#### 2. **Auth Service** (`lib/services/auth_service.dart`)
- **Purpose:** Authentication logic
- **Responsibilities:**
  - Login/Registration
  - Token management
  - User session handling
  - Logout

**Flow:**
```
User Login → API Service → Backend → Returns Token
         ↓
    Store Token (Secure Storage)
         ↓
    Set Token in API Service
         ↓
    Store User Data
```

#### 3. **Storage Service** (`lib/services/storage_service.dart`)
- **Purpose:** Local data persistence
- **Technologies:**
  - `flutter_secure_storage` - For sensitive data (tokens)
  - `shared_preferences` - For app settings

**Stored Data:**
- Auth tokens (secure)
- User data (secure)
- Onboarding completion status

### **State Management**
- **File:** `lib/models/app_state.dart`
- **Technology:** Provider pattern
- **Manages:**
  - User authentication state
  - Current user data
  - Onboarding status
  - Loading states
  - Error states

### **Screens/UI Layer**

**Main Screens:**
1. **Auth Screen** - Login/Registration
2. **Home Screen** - Module selection
3. **Speaking Practice** - Record & analyze speech
4. **Listening Practice** - Audio exercises
5. **IELTS Book** - PDF viewer with audio
6. **IELTS Test Question** - Test with scoring
7. **AI Chat** - Chat interface
8. **Progress Tracker** - User statistics
9. **Profile Screen** - User settings

---

## 🔧 Backend Structure

### **Technology Stack**
- **Framework:** FastAPI (Python)
- **Server:** Uvicorn (ASGI server)
- **Authentication:** JWT (JSON Web Tokens)
- **CORS:** FastAPI CORS middleware
- **File Upload:** FastAPI multipart

### **File Structure**
```
backend/
├── main.py              # Main FastAPI application
├── requirements.txt     # Python dependencies
├── mock_db.json         # JSON database (development)
├── audio/              # Audio files storage
├── .env                # Environment variables (create this)
└── Procfile            # For deployment platforms
```

### **API Endpoints**

#### **Authentication:**
```
POST   /auth/register    - Create new user
POST   /auth/login       - User login
GET    /auth/me          - Get current user
PUT    /auth/me          - Update user profile
```

#### **Speaking Practice:**
```
GET    /speaking/topics                    - Get practice topics
GET    /speaking/sentences/{topic}         - Get sentences by topic
POST   /speaking/analyze                   - Analyze speech audio
GET    /speaking/whisper_available         - Check Whisper availability
POST   /speaking/transcribe_snippet         - Transcribe audio
```

#### **Listening Practice:**
```
GET    /listening/exercises                - Get listening exercises
POST   /listening/check                     - Check listening answers
GET    /audio/{filename}.json              - Get audio transcript
```

#### **AI Chat:**
```
POST   /chat/send                          - Send chat message
```

#### **Progress:**
```
GET    /progress/summary                   - Get user progress
GET    /progress/history                   - Get practice history
```

### **Database (Current - Development)**

**Type:** JSON File (`mock_db.json`)

**Structure:**
```json
{
  "users": {
    "user-id-1": {
      "id": "uuid",
      "email": "user@example.com",
      "name": "User Name",
      "password": "hashed-password",
      "selected_language": "en",
      "selected_accent": "en-US",
      "created_at": "timestamp",
      "updated_at": "timestamp"
    }
  },
  "tokens": {}
}
```

**Limitations:**
- ❌ Not suitable for production
- ❌ No concurrent access safety
- ❌ Data can be lost
- ✅ Simple for development

**For Production:** Use PostgreSQL, MySQL, or MongoDB

---

## 🔄 Data Flow Examples

### **1. User Login Flow**

```
┌──────────┐
│  User    │
│  Enters  │
│  Creds   │
└────┬─────┘
     │
     ▼
┌─────────────────┐
│  Auth Screen    │
│  (UI)           │
└────┬────────────┘
     │
     ▼
┌─────────────────┐
│  AppState       │
│  .login()       │
└────┬────────────┘
     │
     ▼
┌─────────────────┐
│  AuthService    │
│  .login()       │
└────┬────────────┘
     │
     ▼
┌─────────────────┐      HTTP POST      ┌─────────────────┐
│  ApiService     │ ──────────────────► │  FastAPI        │
│  .login()       │                     │  /auth/login     │
└─────────────────┘                     └────┬────────────┘
     │                                        │
     │  Response: {                          │
     │    access_token,                       │
     │    user: {...}                        │
     │  }                                    │
     │                                        │
     │                                        ▼
     │                              ┌─────────────────┐
     │                              │  Verify Creds   │
     │                              │  Generate JWT    │
     │                              │  Return Token   │
     │                              └─────────────────┘
     │
     ▼
┌─────────────────┐
│  Store Token    │
│  (Secure)       │
└────┬────────────┘
     │
     ▼
┌─────────────────┐
│  Store User     │
│  Update State   │
└────┬────────────┘
     │
     ▼
┌─────────────────┐
│  Navigate to    │
│  Home Screen    │
└─────────────────┘
```

### **2. Speech Analysis Flow**

```
User Records Audio
     │
     ▼
Upload to Backend (/speaking/analyze)
     │
     ▼
Backend Processes:
  - Extract audio features
  - Run accent classifier
  - Calculate WER/CER
  - Compare with target sentence
     │
     ▼
Return Analysis Results
     │
     ▼
Display to User
```

---

## 🔐 Security

### **Authentication:**
- JWT tokens for API authentication
- Tokens stored securely using `flutter_secure_storage`
- Tokens included in `Authorization: Bearer <token>` header

### **Current Security Issues (Fix for Production):**
- ⚠️ CORS allows all origins (`*`) - restrict in production
- ⚠️ Hardcoded SECRET_KEY - use environment variable
- ⚠️ Passwords stored in plain text - hash passwords
- ⚠️ No rate limiting - add rate limiting
- ⚠️ No HTTPS enforcement - use SSL certificates

---

## 🗄️ Database Options

### **Current: JSON File**
- ✅ Simple
- ✅ No setup needed
- ❌ Not production-ready
- ❌ No concurrent access

### **Recommended: PostgreSQL**
```python
# Install
pip install psycopg2-binary sqlalchemy

# Connection
DATABASE_URL = "postgresql://user:pass@localhost/speakgeek"

# Already in requirements.txt!
```

### **Alternative: SQLite**
```python
# Simple file-based database
DATABASE_URL = "sqlite:///./speakgeek.db"
```

---

## 📊 API Connection Details

### **How Flutter Connects to Backend:**

1. **Base URL Configuration:**
   ```dart
   // In app_config.dart
   static String get baseUrl => 'http://192.168.100.11:8000';
   ```

2. **API Service Initialization:**
   ```dart
   // In api_service.dart
   _dio.options.baseUrl = baseUrl;
   _dio.options.connectTimeout = Duration(seconds: 30);
   ```

3. **Request with Authentication:**
   ```dart
   // Interceptor adds token automatically
   _dio.interceptors.add(InterceptorsWrapper(
     onRequest: (options, handler) {
       if (_authToken != null) {
         options.headers['Authorization'] = 'Bearer $_authToken';
       }
       handler.next(options);
     },
   ));
   ```

4. **Example API Call:**
   ```dart
   final response = await _dio.post('/auth/login', data: {
     'email': email,
     'password': password,
   });
   ```

---

## 🚀 Deployment Architecture

### **Development:**
```
Flutter App (Local) → Backend (Local:8000) → JSON DB
```

### **Production:**
```
Flutter App (Device) → Backend (Cloud) → PostgreSQL
                     ↓
                HTTPS/SSL
```

### **Recommended Stack:**
- **Backend:** Render.com / Railway.app / DigitalOcean
- **Database:** PostgreSQL (managed or self-hosted)
- **Storage:** Cloud storage for audio files (AWS S3, etc.)
- **CDN:** For static assets (optional)

---

## 📝 Key Files Reference

### **Flutter App:**
- `lib/config/app_config.dart` - Backend URL configuration
- `lib/services/api_service.dart` - All API calls
- `lib/services/auth_service.dart` - Authentication
- `lib/services/storage_service.dart` - Local storage
- `lib/models/app_state.dart` - Global state

### **Backend:**
- `backend/main.py` - FastAPI application
- `backend/mock_db.json` - JSON database
- `backend/requirements.txt` - Dependencies
- `backend/.env` - Environment variables (create this)

---

## 🔄 Complete Request-Response Cycle

1. **User Action** (e.g., login)
2. **UI calls AppState method**
3. **AppState calls AuthService**
4. **AuthService calls ApiService**
5. **ApiService makes HTTP request** (with token if available)
6. **Backend processes request**
7. **Backend reads/writes to database**
8. **Backend returns JSON response**
9. **ApiService parses response**
10. **AuthService stores token/user**
11. **AppState updates state**
12. **UI rebuilds with new data**

---

## 🎯 Summary

- **Frontend:** Flutter app using Provider for state management
- **Backend:** FastAPI Python server
- **Database:** JSON file (dev) → PostgreSQL (production)
- **Authentication:** JWT tokens
- **Storage:** Secure storage for tokens, SharedPreferences for settings
- **Communication:** HTTP/HTTPS REST API
- **Deployment:** Cloud platforms (Render, Railway, etc.)

---

**For deployment instructions, see:**
- `QUICK_DEPLOY.md` - Fast deployment guide
- `DEPLOYMENT_GUIDE.md` - Complete deployment guide

