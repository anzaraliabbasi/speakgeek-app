# 🚀 SpeakGeek Deployment Guide

Complete guide to deploy your SpeakGeek app to production.

---

## 📋 Table of Contents

1. [Deployment Options](#deployment-options)
2. [Backend Deployment](#backend-deployment)
3. [Flutter App Deployment](#flutter-app-deployment)
4. [Database Setup](#database-setup)
5. [Environment Configuration](#environment-configuration)
6. [Security Checklist](#security-checklist)

---

## 🌐 Deployment Options

### Option 1: Cloud Platforms (Recommended)

#### **Backend Hosting:**
- **Render.com** (Free tier available) - Easy FastAPI deployment
- **Railway.app** (Free tier) - Simple deployment
- **Heroku** (Paid) - Reliable but more expensive
- **DigitalOcean** (Paid) - Full control, $5/month
- **AWS EC2** (Paid) - Scalable, complex setup
- **Google Cloud Run** (Pay per use) - Serverless option

#### **Flutter App:**
- **Google Play Store** (Android)
- **Apple App Store** (iOS)
- **Firebase App Distribution** (Beta testing)
- **Direct APK/IPA distribution**

### Option 2: VPS/Server (Self-hosted)

- **DigitalOcean Droplet**
- **Linode**
- **Vultr**
- **AWS EC2**
- **Your own server**

---

## 🔧 Backend Deployment

### Step 1: Prepare Backend for Production

1. **Create `.env` file** (for environment variables):
```bash
cd backend
touch .env
```

2. **Add to `.env`:**
```env
SECRET_KEY=your-super-secret-key-change-this-in-production
DATABASE_URL=postgresql://user:password@localhost/speakgeek
ENVIRONMENT=production
ALLOWED_ORIGINS=https://yourdomain.com,https://www.yourdomain.com
```

3. **Update `main.py` to use environment variables:**
   - Already supports `.env` via `python-dotenv`
   - Update CORS origins for production
   - Change SECRET_KEY to use environment variable

### Step 2: Deploy to Render.com (Easiest)

1. **Create account** at [render.com](https://render.com)

2. **Create new Web Service:**
   - Connect your GitHub repository
   - Build command: `cd backend && pip install -r requirements.txt`
   - Start command: `cd backend && uvicorn main:app --host 0.0.0.0 --port $PORT`
   - Environment: `Python 3`

3. **Add Environment Variables:**
   - `SECRET_KEY`: Generate a random secret key
   - `DATABASE_URL`: (if using PostgreSQL)
   - `ENVIRONMENT`: `production`

4. **Get your backend URL:**
   - Render provides: `https://your-app.onrender.com`
   - Note this URL for Flutter app config

### Step 3: Deploy to Railway.app

1. **Install Railway CLI:**
```bash
npm i -g @railway/cli
railway login
```

2. **Initialize project:**
```bash
cd backend
railway init
railway up
```

3. **Set environment variables:**
```bash
railway variables set SECRET_KEY=your-secret-key
railway variables set ENVIRONMENT=production
```

4. **Deploy:**
```bash
railway up
```

### Step 4: Deploy to VPS (DigitalOcean/Linode)

1. **SSH into your server:**
```bash
ssh root@your-server-ip
```

2. **Install dependencies:**
```bash
apt update
apt install python3 python3-pip nginx
pip3 install -r requirements.txt
```

3. **Clone your repository:**
```bash
git clone your-repo-url
cd New_App/backend
```

4. **Create systemd service:**
```bash
sudo nano /etc/systemd/system/speakgeek.service
```

5. **Service file content:**
```ini
[Unit]
Description=SpeakGeek API
After=network.target

[Service]
User=www-data
WorkingDirectory=/path/to/New_App/backend
Environment="PATH=/usr/bin"
ExecStart=/usr/bin/python3 -m uvicorn main:app --host 0.0.0.0 --port 8000
Restart=always

[Install]
WantedBy=multi-user.target
```

6. **Start service:**
```bash
sudo systemctl enable speakgeek
sudo systemctl start speakgeek
```

7. **Setup Nginx reverse proxy:**
```bash
sudo nano /etc/nginx/sites-available/speakgeek
```

8. **Nginx config:**
```nginx
server {
    listen 80;
    server_name your-domain.com;

    location / {
        proxy_pass http://127.0.0.1:8000;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    }
}
```

9. **Enable site:**
```bash
sudo ln -s /etc/nginx/sites-available/speakgeek /etc/nginx/sites-enabled/
sudo nginx -t
sudo systemctl restart nginx
```

---

## 📱 Flutter App Deployment

### Step 1: Update App Config for Production

1. **Update `lib/config/app_config.dart`:**
```dart
class AppConfig {
  // Production backend URL
  static const String backendIp = 'your-backend-url.com'; // No http://
  static const int backendPort = 443; // HTTPS port
  
  // Or use full URL
  static String get baseUrl => 'https://your-backend-url.com';
  
  // For development (comment out in production)
  // static const String backendIp = '192.168.100.11';
  // static const int backendPort = 8000;
}
```

2. **Or create environment-based config:**
```dart
class AppConfig {
  static const bool isProduction = bool.fromEnvironment('PRODUCTION', defaultValue: false);
  
  static String get baseUrl {
    if (isProduction) {
      return 'https://your-backend-url.com';
    } else {
      return 'http://192.168.100.11:8000';
    }
  }
}
```

### Step 2: Build Flutter App

#### **For Android (APK):**
```bash
cd speak_geek_app
flutter build apk --release
# Output: build/app/outputs/flutter-apk/app-release.apk
```

#### **For Android (App Bundle - Play Store):**
```bash
flutter build appbundle --release
# Output: build/app/outputs/bundle/release/app-release.aab
```

#### **For iOS:**
```bash
flutter build ios --release
# Then open Xcode and archive
```

### Step 3: Publish to Stores

#### **Google Play Store:**
1. Create developer account ($25 one-time)
2. Go to [Google Play Console](https://play.google.com/console)
3. Create new app
4. Upload AAB file
5. Fill in store listing
6. Submit for review

#### **Apple App Store:**
1. Create Apple Developer account ($99/year)
2. Open Xcode
3. Archive your app
4. Upload to App Store Connect
5. Submit for review

---

## 🗄️ Database Setup

### Current Setup (JSON File - Development)
- Uses `mock_db.json` - fine for development
- **Not suitable for production** - data can be lost

### Production Database Options

#### **Option 1: PostgreSQL (Recommended)**

1. **Install PostgreSQL:**
```bash
sudo apt install postgresql postgresql-contrib
```

2. **Create database:**
```bash
sudo -u postgres psql
CREATE DATABASE speakgeek;
CREATE USER speakgeek_user WITH PASSWORD 'your-password';
GRANT ALL PRIVILEGES ON DATABASE speakgeek TO speakgeek_user;
\q
```

2. **Update backend to use PostgreSQL:**
   - Already has `sqlalchemy` and `psycopg2` in requirements
   - Need to create models and migrate from JSON

#### **Option 2: MongoDB (NoSQL)**
- Good for flexible schema
- Easy to migrate from JSON

#### **Option 3: SQLite (Simple)**
- File-based database
- Good for small deployments
- No separate server needed

---

## 🔐 Environment Configuration

### Backend `.env` File Template

```env
# Environment
ENVIRONMENT=production

# Security
SECRET_KEY=generate-a-random-32-character-secret-key-here
ALGORITHM=HS256

# Database
DATABASE_URL=postgresql://user:password@localhost:5432/speakgeek

# CORS
ALLOWED_ORIGINS=https://yourdomain.com,https://www.yourdomain.com

# Server
HOST=0.0.0.0
PORT=8000

# ML Models (optional)
WHISPER_MODEL=base
ACCENT_MODEL_PATH=../AI Model/accent_model.onnx
```

### Update `main.py` for Production

```python
import os
from dotenv import load_dotenv

load_dotenv()

# Use environment variables
SECRET_KEY = os.getenv("SECRET_KEY", "your-secret-key-here")
ENVIRONMENT = os.getenv("ENVIRONMENT", "development")

# CORS - restrict in production
if ENVIRONMENT == "production":
    allowed_origins = os.getenv("ALLOWED_ORIGINS", "").split(",")
else:
    allowed_origins = ["*"]

app.add_middleware(
    CORSMiddleware,
    allow_origins=allowed_origins,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)
```

---

## ✅ Security Checklist

Before going live:

- [ ] Change `SECRET_KEY` to a strong random value
- [ ] Update CORS to only allow your app domains
- [ ] Use HTTPS (SSL certificate)
- [ ] Move from JSON database to PostgreSQL/SQLite
- [ ] Remove debug print statements
- [ ] Set proper error handling (don't expose stack traces)
- [ ] Add rate limiting
- [ ] Use environment variables for secrets
- [ ] Enable authentication on all protected endpoints
- [ ] Regular backups of database
- [ ] Monitor logs for suspicious activity

---

## 🚀 Quick Start: Render.com Deployment

**Fastest way to go live:**

1. **Backend:**
   ```bash
   # Push code to GitHub
   git add .
   git commit -m "Prepare for production"
   git push
   
   # Go to render.com, create new Web Service
   # Connect GitHub repo
   # Set build: cd backend && pip install -r requirements.txt
   # Set start: cd backend && uvicorn main:app --host 0.0.0.0 --port $PORT
   ```

2. **Update Flutter app:**
   ```dart
   // In app_config.dart
   static String get baseUrl => 'https://your-app.onrender.com';
   ```

3. **Build and distribute:**
   ```bash
   flutter build apk --release
   # Share APK or upload to Play Store
   ```

---

## 📞 Support

If you encounter issues:
1. Check backend logs
2. Verify environment variables
3. Test API endpoints with Postman/curl
4. Check CORS settings
5. Verify database connection

---

## 🎯 Next Steps

1. Choose your hosting platform
2. Deploy backend
3. Update Flutter app config
4. Build and test
5. Publish to app stores

**Good luck with your deployment! 🚀**

