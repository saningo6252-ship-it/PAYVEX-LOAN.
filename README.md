# Payvex Loan

Payvex Loan is a quick and simple mobile loan application built with **Flutter**, using `SharedPreferences` for local storage and `file_picker` for file and image selection.

## Key Features
* **Sign Up & Login:** Create an account with name, phone number, password, and optional referral link or code, or sign in to an existing account.
* **Home Screen:** Gallery-uploaded profile photo, account/loan status (`Unverified`, `Waiting for approval`, `Approved`, or `Rejected`), credit limit starting at **$500**, referral bonus increase per successful invite, invite friend button that generates and copies the referral link, plus Privacy Policy and Terms & Conditions links.
* **5-Step Loan Application:**
  1. Personal and contact details (full name, date of birth, gender, phone, email, country, city, postal code)
  2. Employment/business status, monthly income, and emergency contact (name, phone, relationship)
  3. Loan amount, duration (14, 30, or 60 days), purpose, and bank account details
  4. ID type and uploads for ID front, ID back, and selfie
  5. Terms agreement, 4-digit PIN, and any admin-configured custom fields
* **Application Tracking & Profile:** View submitted loan applications and their status, manage profile details, and log out.
* **Admin Dashboard:** Review applicant details, approve or reject applications, update the referral link, and add or edit custom form fields.

## APK Build (GitHub Actions)
Changes on the `main` branch run GitHub Actions to execute `flutter analyze`, `flutter test`, and build `app-release.apk`.
