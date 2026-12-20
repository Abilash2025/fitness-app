# Installing and keeping the app on your iPhone (from a Windows PC)

The app is built for free by GitHub on a Mac in the cloud. You download the result and put it on your phone with Sideloadly using a free Apple ID. Nothing here costs money.

## 1. Get the app file
1. Open the repository on GitHub and go to **Actions**.
2. Click the latest green run on **main** (a green tick means the tests passed).
3. Scroll to **Artifacts** and download **FitnessApp-unsigned-ipa**. Unzip it to get `FitnessApp.ipa`.

## 2. One-time phone and PC setup
1. Install **iTunes** and **iCloud for Windows** from apple.com (not the Microsoft Store versions), then **Sideloadly** from sideloadly.io.
2. On the iPhone, turn on **Developer Mode**: Settings > Privacy & Security > Developer Mode > on, then restart when asked.
3. Connect the phone with a cable and tap **Trust This Computer**.

## 3. Install
1. Open Sideloadly, pick your iPhone, drag in `FitnessApp.ipa`, enter your Apple ID and press **Start**.
2. On the phone, open Settings > General > VPN & Device Management, tap your Apple ID and choose **Trust**.
3. Open the app.

## 4. The 7-day refresh
Apps signed with a free Apple ID stop opening after **7 days**. Your data stays on the phone, but you must re-sign:
1. **Back up first**: Profile > Settings > Backup > *Back up to a file*, and save it to Files or iCloud Drive.
2. Run Sideloadly again with the same IPA (or a newer one) and the same Apple ID. Install over the old app so your data is kept. Don't delete the app first.
3. If the data is ever lost, reinstall and use *Restore from a file*.

Sideloadly can also refresh automatically while the phone and PC are on the same Wi-Fi with Sideloadly running.

## 5. Optional: USDA food search
Search needs internet. A free key from fdc.nal.usda.gov/api-key-signup.html (Profile > Settings) gives higher limits. USDA's service sometimes fails on its side; the app then shows USDA's own error message.

## Updating the app
Download the newest IPA after each merged change and install it over the old one, as in step 4.
