# زیرەک (Zirek)

ئەپی بێبەرامبەری قوتابییان بە Flutter بۆ **Android**، **iOS**، **Windows** و **Web** بە هەر سێ زمانی **کوردی (سۆرانی - RTL)**، **عەرەبی (RTL)**، و **ئینگلیزی**، بە فۆنتی **Noto Sans Arabic**.

## تایبەتمەندییەکان / Features
1. **خشتەی هەفتانەی وانەکان (Weekly Timetable)**: ناوی وانە، هۆڵ/پۆل، مامۆستا، کات، و ڕەنگی تایبەت.
2. **ئەرکەکانی ماڵەوە و دێدلاینەکان (Homework & Deadlines)**: ئاستی گرنگی (بەرز/مامناوەند/نزم) و پێشکەوتنی هەفتانە (Weekly Progress).
3. **نۆتیفیکەیشنی لۆکاڵی بێبەرامبەر (Free Local Notifications)**:
   - 24 کاتژمێر و 2 کاتژمێر پێش دێدلاین
   - 24 کاتژمێر پێش تاقیکردنەوە
   - 10 خولەک پێش هەر وانەیەک
   - یادخستنەوەی ئێواران کاتژمێر 8:00ی ئێوارە
4. **گروپی کڵاس بە Firebase (Class Groups)**:
   - چوونەژوورەوە بە ئیمەیڵ/پاسۆرد و Google Sign-In
   - دروستکردن و چوونەژوورەوە بە کۆدی بانگهێشت (Invite Code)
   - بەڕێوەبەری کڵاس (Admin) ئەرک بڵاودەکاتەوە و ڕاستەوخۆ دەچێتە ناو لیستی ئەرکی هەموو ئەندامەکان
   - چاتی ڕاستەوخۆ لەگەڵ ناردنی وێنە (تا 10MB) و ڤیدیۆ (تا 50MB) بە **Cloudinary (Unsigned Upload)**
5. **تاقیکردنەوەکان (Exams)**، **تێبینییەکان (Notes)**، **کاتژمێری تەرکیز (Pomodoro)**، و **Dark Mode**.

## دابەزاندن / Downloads
- **Android APK**: [GitHub Releases (`Zirek-Android.apk`)](https://github.com/shadbakr722-cpu/Zirek/releases/latest)
- **Windows ZIP**: [GitHub Releases (`Zirek-Windows.zip`)](https://github.com/shadbakr722-cpu/Zirek/releases/latest)
- **Web / iOS (PWA)**: [https://shadbakr722-cpu.github.io/Zirek/](https://shadbakr722-cpu.github.io/Zirek/)

## ڕێکخستنی Firebase و Cloudinary
1. بۆ چالاککردنی گروپی کڵاس، فەرمانی `flutterfire configure` لە پڕۆژەکەدا جێبەجێ بکە بۆ نوێکردنەوەی `lib/firebase_options.dart` و فایلەکانی `firestore.rules` لە Firebase Console بڵاوبکەرەوە.
2. بۆ ناردنی وێنە و ڤیدیۆ لە چاتدا، لە بەشی **ڕێکخستنەکان (Settings)** لەناو ئەپەکەدا `Cloud Name` و `Unsigned Upload Preset` ی هەژماری Cloudinary دابنێ.
