# Angular 14 + Node 16 (`fnm`) Portable Setup

One-command Windows 10/11 installer that sets up **fnm**, **Node v16.20.2**, **Angular CLI 14.2.13**, and a verified **Angular 14 (Routing + CSS)** starter project at `C:\Projects\angular14-app` (or `%USERPROFILE%\Projects\angular14-app`) **without touching your existing Node version** (Node 12/14/18/20/22/24 stays intact as default).

## Quick Run (Paste in CMD & Press Enter)

### Option 1: Open Internet (Online — ~19 KB script)
Use when `https://registry.npmjs.org` is accessible:
```cmd
curl -fsSL https://raw.githubusercontent.com/mdiaad03-cloud/angular14-usb-setup/main/setup-angular14-online.bat -o "%TEMP%\setup-angular14-online.bat" && "%TEMP%\setup-angular14-online.bat"
```

### Option 2: Restricted / Fortinet Wi-Fi or Pre-bundled Packages (~115 MB GitHub Release)
Use when `registry.npmjs.org` is blocked/intercepted on campus/lab Wi-Fi (downloads the pre-cached bundle from GitHub Releases and installs **100% offline** from `npm`):
```cmd
rmdir /s /q "%TEMP%\a14_setup" 2>nul & mkdir "%TEMP%\a14_setup" && curl -fSL https://github.com/mdiaad03-cloud/angular14-usb-setup/releases/download/v1.0.0/angular14-setup-bundle.zip -o "%TEMP%\a14_setup\bundle.zip" && tar -xf "%TEMP%\a14_setup\bundle.zip" -C "%TEMP%\a14_setup" && "%TEMP%\a14_setup\setup-angular14-offline.bat"
```

## What It Sets Up
- Installs `fnm` and Node `v16.20.2` alongside any existing Node (preserves existing `system` Node or existing `fnm default`).
- Installs `@angular/cli@14` (`14.2.13`) under Node 16.
- Creates `angular14-app` with Routing & CSS, pins `@types/node` to `16.18.126` (fixes TypeScript 4.7 compile errors), and writes `.nvmrc` (`16`).
- Verifies `ng build`, clears incompatible `NODE_OPTIONS=--openssl-legacy-provider` inside setup & `serve.bat`, configures PowerShell `$PROFILE` auto-switching, generates `serve.bat`, and opens VS Code.
