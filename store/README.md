# Play Store assets

| File | Play Console field | Spec |
|---|---|---|
| `icon-512.png` | App icon | 512×512, 32-bit PNG |
| `feature-1024x500.png` | Feature graphic | 1024×500, PNG without alpha |
| `screenshots/01.png` … `07.png` | Phone screenshots | 1080×1920 (9:16) |
| `video/shareshikhi-promo-1080p.mp4` | Promo video (upload to YouTube, paste the link) | 1920×1080, 30 fps, about 33 s, silent |

The screenshots show the real app screens with sample data (prices are illustrative).

## Regenerate
Everything is built from the HTML in `src/` with headless Chrome.

1. App screens (real Flutter UI, sample data from `test/screenshots/showcase_backend.dart`):
   `SCREENSHOTS=1 flutter test --update-goldens test/screenshots` → `test/screenshots/out/`
2. Icon, feature graphic, framed screenshots: open `src/icon.html`, `src/feature.html`,
   `src/shot.html#1`…`#7` in headless Chrome at the sizes above, for example
   `chrome --headless=new --screenshot=out.png --window-size=1080,1920 --allow-file-access-from-files file:///…/shot.html#1`
3. Launcher icons: `src/mark.html#<full|fg|bg|mono>,<px>` (see `android/app/src/main/res/mipmap-*`).
4. Video: `cd tools && npm install && npm run video`

Change the captions in `src/shot.html` and `src/promo.html`. The app name appears in
`feature.html`, `promo.html` and the Android label.
