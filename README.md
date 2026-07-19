# Project Details

This project is an offline-first notes application built with Flutter. Users can create, edit, and manage notes even when there is no internet connection. All note changes are stored locally first and then synchronized with a remote API automatically once connectivity is restored.

## Core Requirements
- Users can create, view, edit, and delete notes without internet access.
- Local changes are persisted securely on the device using local storage.
- When the device reconnects, pending changes are synced to the remote server.
- The app detects conflict situations where both the local and server versions of the same note have been modified.
- Conflict resolution options are provided to the user so they can choose the correct final version.

## Features
- Offline note management
- Local data persistence for immediate updates
- Automatic synchronization when the network becomes available
- Conflict detection for note updates made on both local and remote copies
- Conflict resolution workflow with user-friendly choices
- Flutter-based mobile application structure

## How to Run
1. Make sure Flutter is installed and configured.
2. Open the project folder.
3. Install dependencies:

   ```bash
   flutter pub get
   ```

4. Run the app:

   ```bash
   flutter run
   ```

5. If you want to run it on a specific device or platform, you can use:

   ```bash
   flutter devices
   flutter run -d <device-id>
   ```

## Project Purpose
The main objective of this assignment is to demonstrate an offline-first synchronization model for notes. The application should behave reliably even in low-connectivity environments while preserving data consistency through conflict handling.

## Expected Behavior
- Create or edit a note while offline.
- Confirm that the note is saved locally.
- Reconnect to the internet.
- Verify that the note is synchronized with the remote API.
- If both local and server versions were changed, the app should detect the conflict and allow the user to resolve it.

## Notes
This project focuses on the assignment requirements around local-first note editing, remote sync, and conflict resolution rather than a purely online-only data flow.
