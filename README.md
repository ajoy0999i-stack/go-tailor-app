# Go Tailor (গো টেইলার — লামিয়া টেইলার্স)

> ### [Download Go Tailor APK (Direct Download)](https://github.com/ajoy0999i-stack/go-tailor-app/raw/main/releases/app-release.apk)
> Android Release APK (`v1.0.0` • ~51.1 MB • `releases/app-release.apk`)

Ultra-lightweight, 100% offline-first Bangla Android app built with Flutter (Material 3) and bundled `Noto Sans Bengali` typography.

## Features
- **Material 3 Bangla UI:** Pure white background (`#FFFFFF`), soft cards (`#F8F9FA`), Google Blue/Green/Yellow/Red semantic palette, bundled `Noto Sans Bengali` fonts (Regular, Medium, SemiBold, Bold), and normal/large font size toggle.
- **3-Tab Navigation:**
  1. **হোম (Home):** Shop header, current Bangla date, offline badge, floating Bangla voice search bar, `+ নতুন চালান তৈরি করুন`, 2×2 summary cards (orders, deliveries, tappable due balance filter, collected), quick actions, and recent challans.
  2. **চালান তালিকা (Challan List):** Search by phone, name, or challan number (with Bangla voice search) and filter chips (`সব চালান`, `আজ ডেলিভারি`, `চলমান`, `রেডি`, `বকেয়া`).
  3. **হিসাব ও তথ্য (Accounts & Info):** Business summary stats, tailoring vs. retail revenue breakdown, status counts, and Next Challan Number editor.
- **New Order & Retail/Wholesale:**
  - **সেলাই সার্ভিস:** 4 organized categories (সালোয়ার কামিজ, ব্লাউজ, পেটিকোট ও স্কার্ট, ফর্মাল ড্রেস ও বোরকা) + Urgent Fee + Custom Item/Extra Charge.
  - **কাপড় ও বিক্রি:** 7 yardage fabrics (`0.5` step with quick chips `১`, `১.৫`, `২`, `২.৫`, `৩`, `৩.৫`, `৪`, `৫ গজ`) + 5 ready retail/wholesale items + custom item option.
  - **Instant Tap-to-Edit Persistent Pricing:** Tap any price badge to adjust with `-50`, `-10`, `+10`, `+50` or numeric input and save permanently offline.
- **Measurements & Digital Cash Memo:**
  - Phone auto-fill, Bangla voice-to-text input for names/measurements/notes, 5 measurement categories (`jama`, `blouse`, `salwar`, `petticoat`, `burka`) with inch values and style tags, advance/due calculation, and shareable Digital Cash Memo (text & PNG image).
  - Dedicated **মাপ খাতা** (Measurement Book) for saved customer measurements.
- **Offline Storage & Settings:**
  - SQLite (`sqflite`) + `SharedPreferences` storage.
  - Full Settings screen: Shop & Memo editor, Master Rate List manager (edit/add/reset defaults), one-tap JSON backup export/import (file, copy, paste), font size toggle, and Bangla voice test.

## APK Download
- [Download Go Tailor APK (Direct Download)](https://github.com/ajoy0999i-stack/go-tailor-app/raw/main/releases/app-release.apk) — `releases/app-release.apk` (SHA-1 in `releases/app-release.apk.sha1`).

## Build from Source
```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```
