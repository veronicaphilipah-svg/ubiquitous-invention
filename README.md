# Day to Day Assistant

Order groceries and get them delivered. Making everyday life easier.

A Flutter app for Android and iPhone with two sides: the customer, who shops, checks out and tracks orders, and the shop owner, who handles orders, products, stock, payments and reports.

## Set it up

You need [Flutter](https://docs.flutter.dev/get-started) 3.47 or newer and [Git](https://git-scm.com).

```
dart tool/setup.dart
flutter run
```

The first line is needed once. It adds the Android and iPhone folders, the app name, the photo permissions and the icon.

## Get an Android app without Android Studio

Push to GitHub, open **Actions**, open the latest run, and download `day-to-day-assistant-android` under **Artifacts**. Unzip it and open the `.apk` on an Android phone.

## What is in each file

| File | What it does |
| --- | --- |
| `lib/store.dart` | All data and rules: products, cart, orders, stock, payments |
| `lib/reports.dart` | Reports, and the PDF and Excel files |
| `lib/customer.dart` | Customer screens |
| `lib/admin.dart` | Shop owner screens |
| `lib/ui.dart` | Colours, text styles, buttons and shared pieces |
| `lib/main.dart` | Starts the app |
| `test/` | Checks. Run them with `flutter test` |

## This is a trial version

- Data is kept on one phone only. Orders do not travel between phones yet.
- There are no passwords, and anyone can open the shop owner side.
- No payment is taken. The shop marks Mobile Money as paid by hand.
- The release build is signed with a test key. It installs on phones, but Google Play needs your own key.

Fonts: Figtree and Bricolage Grotesque, under the SIL Open Font License (see `assets/fonts`).
