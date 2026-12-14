# SmartCare Virtual Hospital (Flutter + Dart + Local DB)

نموذج تعليمي لمستشفى افتراضي مبني على تصميم Figma الموجود في الملف.
قاعدة البيانات محلية (Hive) وتعمل على Android / iOS / Web / Windows.

## التشغيل
```bash
cd smartcare_virtual_hospital
flutter create .          # يولّد مجلدات android/ios/web الناقصة (لا يمس lib)
flutter pub get
flutter run -d chrome     # أو أي جهاز/محاكي
flutter test              # اختبارات منطق القياسات الحيوية
```

## حسابات تجريبية (كلمة المرور 1234)
- طبيب: `dr.ahmed@smartcare.demo`
- مريض: `ali@smartcare.demo`

## الشاشات
Home · Departments · Register · Login · Appointment Booking · Doctor Dashboard · Patient Monitoring

## مزامنة FHIR (اختيارية)
الحفظ المحلي (Hive) هو المصدر الأساسي ويعمل بدون إنترنت. من حساب الطبيب: **FHIR Sync**
1. فعّلي المفتاح (مع تنبيه الخصوصية) ← 2. Test connection ← 3. Sync now.

يُرسل: Patient, Practitioner, Appointment, Observation (HR, BP panel, SpO2, Temp, Glucose بترميز LOINC)
إلى `https://hapi.fhir.org/baseR4` (خادم عام: بيانات وهمية فقط). لا يُرسل الهاتف/الإيميل/العنوان/الهوية/كلمة المرور.
كل مورد له معرّف فريد لكل تثبيت، فإعادة المزامنة لا تكرّر السجلات.

## قاعدة البيانات (Hive boxes)
departments · doctors · patients · appointments · vitals · meta · fhir_sync

كل البيانات وهمية. كلمات المرور مخزّنة كـ SHA-256 للأغراض التعليمية فقط؛
النظام الحقيقي يحتاج خادماً وتشفيراً مناسباً (bcrypt/argon2) وموافقة المريض.
