# ExoCalc — логотип

Цвет продукта: #FF8A3D  ·  фон иконки: #161A22  ·  шрифт: Space Grotesk

## Файлы
- `icon/AppIcon.appiconset/` — готовый набор иконок для Xcode (macOS)
- `icon/AppIcon.icns` — иконка для сборки без Xcode / Tauri / Electron
- `icon/icon-1024.png`, `icon/icon.svg` — мастер-иконка 1024×1024
- `web/` — favicon и иконки для сайта/PWA
- `logo/mark-dark-bg.svg|png` — знак для тёмного фона
- `logo/mark-light-bg.svg|png` — знак для светлого фона
- `logo/lockup-dark-bg.svg|png`, `logo/lockup-light-bg.svg|png` — знак + надпись (текст в кривых)

## Применение (Swift / Xcode)
1. Удалить старую папку `Assets.xcassets/AppIcon.appiconset`.
2. Скопировать на её место `icon/AppIcon.appiconset` из этого архива.
3. Product → Clean Build Folder, затем собрать.

## Без Xcode (SwiftPM / ручная сборка .app)
1. Положить `icon/AppIcon.icns` в `MyApp.app/Contents/Resources/`.
2. В `Info.plist` указать `CFBundleIconFile` = `AppIcon`.

## Веб (favicon, PWA)
1. Скопировать содержимое `web/` в `public/`.
2. В `<head>`:

```html
<link rel="icon" href="/favicon.ico" sizes="48x48">
<link rel="icon" href="/favicon.svg" type="image/svg+xml">
<link rel="apple-touch-icon" href="/apple-touch-icon.png">
<link rel="manifest" href="/site.webmanifest">
<meta name="theme-color" content="#161A22">
```

## Tauri / Electron
- Tauri: `npx tauri icon icon/icon-1024.png`
- Electron (electron-builder): `build.mac.icon` = `icon/AppIcon.icns`
