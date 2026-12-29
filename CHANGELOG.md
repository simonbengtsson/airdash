# Changelog

### v3.0.1 29 Dec 2026

- [fix] Transfers could fail when calculating the transfer speed between two progress updates in the same millisecond
- [fix] Fall back to the default connection config when it is missing or malformed (self hosting)
- [fix] Unify filenames to be safe and consistent across platforms
- [improvement] Updated macOS app icon

### v3.0.0 (unreleased)

- [new] Dark mode
- [fix] Sharing several files at once from other apps on iOS could crash the app
- [fix] Files shared from other apps on Android were ignored
- [fix] Transfers could fail when connection messages arrived out of order or before the connection was ready
- [fix] Picking large files on Android no longer crashes the app
- [fix] Selected or received files could be deleted while still in use
- [fix] More reliable transfers to and from Windows by capping the message size
- [removed] Experimental menu bar (tray) mode on macOS
- [improvement] Clearer error messages when the connection is lost or there is no internet connection
- [improvement] Clear message when pairing times out
- [internal] Upgrade Flutter and libraries, and move to the material_ui package
- [internal] Move backend functions to Node.js 26 and Cloud Functions 2nd gen

### v2.0.159 2 Sept 2024

- Update libraries and Android target version

### v2.0.152 22 June 2023

- [new] Add ability to change save location on mac
- [new] Improve file location dialog ui
- [new] Add an experimental option to run the app in the menu bar on macos
- [new] Add an experimental option to auto start mac app (macos 13+ only)
- [new] Auto select files and urls from pasteboard
- [fix] Remove receive status after url received

### v2.0.146 19 November 2022

- [new] Enable sending of multiple files
- [new] Add ability to change save location on windows and linux
- [new] Add option to open received files folder on windows, mac and linux

### v2.0.142 15 November 2022

- [new] Linux support!
- [improvement] Improve app icon on Android
- [internal] Dependency upgrades
- [internal] Update app icon generation script
- [internal] Remove custom version script for msix package

### v2.0.141 14 November 2022

- [internal] Improved error and analytics logs
- [internal] Upgrade to flutter 3.3

### v2.0.134 15 August 2022

- [internal] Use strong mode for implicit-casts and implicit-dynamic
- [internal] Use simple_peer library for connection
- [internal] Update third party libraries
- [internal] Add connection type logging
- [internal] Use higher timeout for data receiver

### v2.0.131 27 July 2022

- [new] Support for Apple Silicon
- [improvement] Set minimum window size on windows
- [fix] Open files app instead of gallery for file selection
- [internal] Update third party libraries

### v2.0.130 23 July 2022

- [internal] Mostly refactoring and fixes in preparation for open source
