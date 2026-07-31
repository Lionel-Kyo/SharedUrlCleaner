# Shared Url Cleaner

A lightweight, privacy-focused Flutter application designed to resolve shortened links, follow HTTP redirect chains, and strip tracking parameters before copying clean URLs directly to your clipboard.

![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter)
![Android](https://img.shields.io/badge/Android-Supported-3DDC84?logo=android)
![License](https://img.shields.io/badge/License-MIT-blue.svg)

---

## Key Features

- **Redirect Unshortener:** Automatically resolves short links (e.g., `bit.ly`, `t.co`, `youtu.be`) across up to 5 HTTP redirect hops using low-level HTTP requests.
- **Tracking Parameter Removal:** Strips privacy-invasive tracking keys (like `utm_*`, `fbclid`, `gclid`) while preserving essential query parameters (e.g., YouTube video ID `v` and timestamp `t`).
- **Seamless Android Share Menu (`android.intent.action.SEND`):** Clean shared links directly from any Android app without opening the full application UI.
- **Automatic Clipboard Integration:** Automatically copies sanitized links to your clipboard for instant sharing.
- **Material 3 Dark Theme:** Built with Flutter's Material 3 design system featuring an sleek dark theme.

---

## How It Works

```text
[ Raw / Shortened URL ]
          │
          ▼
 [ 1. URL Extraction & Sanitization ]
          │
          ▼
 [ 2. HTTP Redirect Follower ] ── (Resolves up to 5 hops with custom User-Agent)
          │
          ▼
 [ 3. Query Parameter Filter ] ── (Removes trackers; keeps essential keys like 'v', 't')
          │
          ▼
[ Cleaned Link Copied to Clipboard ]