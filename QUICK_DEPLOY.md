# 🚀 Quick Deployment Guide

## Fastest Way to Go Live (5 minutes)

### Option 1: Render.com (Recommended - Free Tier)

1. **Push code to GitHub:**
   ```bash
   git add .
   git commit -m "Ready for deployment"
   git push origin main
   ```

2. **Deploy on Render:**
   - Go to [render.com](https://render.com)
   - Sign up/login
   - Click "New +" → "Web Service"
   - Connect your GitHub repository
   - Select your repository

3. **Configure:**
   - **Name:** `speakgeek-api`
   - **Environment:** `Python 3`
   - **Build Command:** `cd backend && pip install -r requirements.txt`
   - **Start Command:** `cd backend && uvicorn main:app --host 0.0.0.0 --port $PORT`

4. **Add Environment Variables:**
   - Click "Environment" tab
   - Add:
     - `SECRET_KEY`: Generate with `python -c "import secrets; print(secrets.token_urlsafe(32))"`
     - `ENVIRONMENT`: `production`
     - `ALLOWED_ORIGINS`: `*` (or your domain)

5. **Deploy:**
   - Click "Create Web Service"
   - Wait 5-10 minutes for first deployment
   - Copy your URL: `https://your-app.onrender.com`

6. **Update Flutter App:**
   ```dart
   // In speak_geek_app/lib/config/app_config.dart
   static String get baseUrl => 'https://your-app.onrender.com';
   ```

7. **Build Flutter App:**
   ```bash
   cd speak_geek_app
   flutter build apk --release
   ```

---

### Option 2: Railway.app (Also Free)

1. **Install Railway CLI:**
   ```bash
   npm i -g @railway/cli
   railway login
   ```

2. **Deploy:**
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

4. **Get URL:**
   - Railway provides a URL automatically
   - Update Flutter app config with this URL

---

## 📱 Update Flutter App for Production

1. **Edit `lib/config/app_config.dart`:**
   ```dart
   class AppConfig {
     // Production URL (replace with your backend URL)
     static String get baseUrl => 'https://your-backend-url.com';
     
     // For development (comment out in production)
     // static const String backendIp = '192.168.100.11';
     // static const int backendPort = 8000;
   }
   ```

2. **Build for release:**
   ```bash
   cd speak_geek_app
   
   # Android APK
   flutter build apk --release
   
   # Android App Bundle (for Play Store)
   flutter build appbundle --release
   
   # iOS (requires Mac)
   flutter build ios --release
   ```

---

## ✅ Checklist Before Going Live

- [ ] Backend deployed and accessible
- [ ] Flutter app config updated with backend URL
- [ ] SECRET_KEY changed to a secure random value
- [ ] Test login/registration works
- [ ] Test all features (speaking, listening, IELTS)
- [ ] Build release APK/AAB
- [ ] Test release build on device

---

## 🔧 Troubleshooting

**Backend not accessible?**
- Check Render/Railway logs
- Verify environment variables are set
- Test with: `curl https://your-backend-url.com/docs`

**Flutter app can't connect?**
- Verify backend URL in `app_config.dart`
- Check CORS settings in backend
- Ensure backend is running

**Build errors?**
- Run `flutter clean`
- Run `flutter pub get`
- Check `pubspec.yaml` for dependencies

---

## 📞 Need Help?

See full deployment guide: `DEPLOYMENT_GUIDE.md`

