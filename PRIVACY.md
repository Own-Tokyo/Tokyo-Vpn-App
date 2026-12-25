# Privacy

Tokyo Vpn is a client app. It has no accounts, no advertising and no analytics of its own.

- **Your traffic** goes to the server of the subscription or config you add. That server's operator can see what any VPN/proxy operator can see. Choose servers you trust.
- **Your configs and settings** are stored on your device only.
- **Crash and diagnostic reports** are not sent anywhere automatically. This build has no upload endpoint. A report is only created when you choose to share it yourself.
- **Data the app fetches from GitHub:** routing rule-sets, app lists for per-app routing, and the optional free-configs list (from this repository). GitHub sees the request like any web request.
- **The core** (hiddify-core) is third-party code built by its own authors. Its network behaviour is theirs; its source is at https://github.com/hiddify/hiddify-core.

Questions: Telegram @TokyoVpns or an issue at https://github.com/Own-Tokyo/Tokyo-Vpn-App/issues.

_This text was written for the fork and describes the code as it is. If you change the code (for example by adding analytics or a crash-report endpoint), update it._
