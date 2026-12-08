# Survey Mate (رفيقك الذكي في أعمال المساحة)

A premium, offline-first surveying toolkit for surveyors, civil engineers, and surveying students built with Flutter.

## 🌟 App Identity & Branding

- **Official App Name:** Survey Mate
- **Package Directory:** `survey_mate`
- **Display Name:** Survey Mate
- **Arabic Tagline:** رفيقك الذكي في أعمال المساحة
- **Language & Direction:** Arabic UI with full RTL support (`Directionality(textDirection: TextDirection.rtl)`)
- **Theme & Identity:** Premium surveying instrument look with Deep Navy (`#101C2C`), Secondary Navy (`#192A40`), and Gold Accent (`#D6AD60`).

---

## 🎨 Visual Design System

- **Primary Navy:** `#101C2C`
- **Secondary Navy:** `#192A40`
- **Gold Accent:** `#D6AD60`
- **Light Background:** `#F4F6F9`
- **White Cards:** `#FFFFFF`
- **Primary Text:** `#182333`
- **Secondary Text:** `#778396`
- **Success:** `#248A65`
- **Error:** `#C94C4C`

---

## 📐 8 Main Surveying Categories

1. **المناسيب والميزانية:** حساب المناسيب وفروق الارتفاع وأعمال الميزانية (منسوب سطح الميزان H.I، فرق الارتفاع والانحدار).
2. **المسافات والزوايا:** حساب المسافات الأفقية والمائلة والاتجاهات (المسافة المائلة للأفقية، الانحراف الدائري والربعي).
3. **الأشكال الهندسية:** حساب المساحات والأطوال والمحيطات (مساحة المثلث بهيرون، القطاع والقطعة الدائرية).
4. **الإحداثيات والترافيرس:** حساب الإحداثيات والمسافات وإقفال الترافيرس (الانحراف والمسافة إلى إحداثيات، المسافة والانحراف بين نقطتين).
5. **مساحة الطرق:** القطاعات الطولية والعرضية والمناسيب التصميمية (المنحنى الدائري البسيط، منسوب التصميم عند محطة).
6. **الحفر والردم والكميات:** حساب كميات الحفر والردم وأحجام القطاعات (متوسط المساحات، حجم الموشور).
7. **مكتبة القوانين:** القوانين والرموز والأمثلة الهندسية (قوانين المثلثات، قواعد الميزانية).
8. **المشاريع والدفتر الميداني:** حفظ المشاريع والنقاط والقراءات محليًا بدون إنترنت.

---

## 🛠 Features Implemented in Milestone 1

- **Offline-First Architecture:** Clean modular feature-first layout under `lib/`.
- **Arabic RTL Navigation:** Custom bottom navigation bar (الرئيسية, الحاسبات, مشاريعي, الإعدادات).
- **Interactive Technical Canvas:** Reusable `CustomPainter` (`SurveyDiagramWidget`) rendering elevation profiles, coordinate grid axes, triangles, road curves, and earthwork sections.
- **Calculator Screen Template:** Form validation, input units badges (`م`, `م²`, `°`, `%`), primary action button ("احسب"), structured result cards, and formula explanations.
- **Settings & Theme Toggle:** Dark and Light mode support with units and precision customization.

---

## 🧪 Testing & Code Quality

Run tests and analysis:
```bash
flutter analyze
flutter test
```
