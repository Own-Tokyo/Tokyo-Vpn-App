# Tokyo Vpn

A free, open-source VPN/proxy client for Android, built on [Hiddify](https://github.com/hiddify/hiddify-app) (sing-box based core).

> **This is a fork, not the official Hiddify app.** See [NOTICE](NOTICE). Licence: GPL-3.0 ([LICENSE.md](LICENSE.md)).

- Channel: [@TokyoVpns](https://t.me/TokyoVpns)
- Source: https://github.com/Own-Tokyo/Tokyo-Vpn-App
- Privacy: [PRIVACY.md](PRIVACY.md) · Terms: [TERMS.md](TERMS.md)

## Build

Builds run on GitHub Actions, see [GUIDE_FA.md](GUIDE_FA.md) (Persian, step by step).

| Workflow | What it does |
| --- | --- |
| `Android test APK (no key)` | Builds APKs signed with the debug key. No secrets needed. |
| `Android release (signed)` | Builds APKs signed with your key from the repository secrets `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD`. |
| `Core update (weekly)` | Opens a Pull Request when a newer, compatible hiddify-core exists. |

The prebuilt core version is pinned in `tools/cores.txt` (with its SHA-256). Run scripts with `bash tools/<name>.sh`.

The app has no in-app self-update: new versions are installed from the releases page.

## Credits

Hiddify authors and contributors wrote the app this fork is built from. Thank you.

---

## فارسی

Tokyo Vpn یک کلاینت VPN/پروکسی متن‌باز برای اندروید است که از روی پروژه‌ی [Hiddify](https://github.com/hiddify/hiddify-app) ساخته شده. **این نسخه‌ی رسمی Hiddify نیست** و فورک با مجوز GPL-3.0 است. راهنمای ساخت قدم‌به‌قدم در [GUIDE_FA.md](GUIDE_FA.md) است.
