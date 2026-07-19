import 'dart:async';
import 'package:flutter/foundation.dart';
import '../database/database_helper.dart';
import '../models/note_model.dart';
import '../services/api_service.dart';

class SyncService {
  static final SyncService instance = SyncService._init();
  SyncService._init();

  final _dbHelper = DatabaseHelper.instance;
  final _apiService = ApiService.instance;

  // Stream controller to notify notes provider to refresh when sync completes
  final StreamController<void> _syncCompleteController = StreamController<void>.broadcast();
  Stream<void> get onSyncComplete => _syncCompleteController.stream;

  bool _isSyncing = false;
  bool get isSyncing => _isSyncing;

  /// Runs the full synchronization flow:
  /// 1. Process pending deletes
  /// 2. Push local pending/edited notes
  /// 3. Pull updates from server
  Future<void> sync() async {
    if (_isSyncing) return;
    _isSyncing = true;
    
    try {
      if (_apiService.isOfflineSimulated) {
        return; // Don't proceed if API is offline
      }

      // Step 1: Process pending deletes
      final pendingDeletes = await _dbHelper.getPendingDeletes();
      for (final deleteId in pendingDeletes) {
        try {
          await _apiService.deleteNote(deleteId);
          await _dbHelper.removePendingDelete(deleteId);
        } catch (e) {
          debugPrint('Error syncing delete for note $deleteId: $e');
        }
      }

      // Step 2: Push pending local notes
      final localNotes = await _dbHelper.getNotes();
      final pendingNotes = localNotes.where((note) => note.syncStatus == SyncStatus.pending).toList();

      for (final note in pendingNotes) {
        try {
          // Push to server
          final serverResponseNote = await _apiService.syncNote(note);
          
          // Update local DB with new version & Synced status
          final syncedNote = note.copyWith(
            syncStatus: SyncStatus.synced,
            version: serverResponseNote.version,
            lastModified: serverResponseNote.lastModified,
            clearServerData: true,
          );
          await _dbHelper.updateNote(syncedNote);
        } on ConflictException catch (e) {
          // A conflict occurred! Server version is newer than local base version.
          // We set status to conflict and save the server version metadata for user selection.
          final conflictNote = note.copyWith(
            syncStatus: SyncStatus.conflict,
            serverTitle: e.serverNote.title,
            serverContent: e.serverNote.content,
            serverVersion: e.serverNote.version,
          );
          await _dbHelper.updateNote(conflictNote);
        } catch (e) {
          debugPrint('Error pushing note ${note.id}: $e');
        }
      }

      // Step 3: Pull remote updates to local DB
      final remoteNotes = await _apiService.fetchNotes();
      final localNotesAfterPushes = await _dbHelper.getNotes();

      for (final remoteNote in remoteNotes) {
        final localMatch = localNotesAfterPushes.firstWhere(
          (n) => n.id == remoteNote.id,
          orElse: () => NoteModel(
            id: '',
            title: '',
            content: '',
            syncStatus: SyncStatus.synced,
            lastModified: DateTime.fromMillisecondsSinceEpoch(0),
            version: 0,
          ),
        );

        if (localMatch.id.isEmpty) {
          // Note doesn't exist locally at all, save it
          await _dbHelper.insertNote(remoteNote.copyWith(syncStatus: SyncStatus.synced));
        } else {
          // Note exists locally. Let's compare versions.
          if (localMatch.syncStatus == SyncStatus.synced) {
            if (remoteNote.version > localMatch.version) {
              // Remote is newer, update local directly
              await _dbHelper.updateNote(remoteNote.copyWith(syncStatus: SyncStatus.synced));
            }
          } else if (localMatch.syncStatus == SyncStatus.pending) {
            // Local is pending, and remote is also different
            if (remoteNote.version != localMatch.version) {
              // Conflict! The remote has changed since local started editing.
              final conflictNote = localMatch.copyWith(
                syncStatus: SyncStatus.conflict,
                serverTitle: remoteNote.title,
                serverContent: remoteNote.content,
                serverVersion: remoteNote.version,
              );
              await _dbHelper.updateNote(conflictNote);
            }
          }
        }
      }

      // Also clean up local notes that were deleted on server by checking if we have notes marked 'synced' but not on server
      final currentLocalNotes = await _dbHelper.getNotes();
      final remoteIds = remoteNotes.map((n) => n.id).toSet();
      for (final localNote in currentLocalNotes) {
        if (localNote.syncStatus == SyncStatus.synced && !remoteIds.contains(localNote.id)) {
          // Deleted on server, so delete locally
          await _dbHelper.deleteNoteLocallyDirectly(localNote.id);
        }
      }

      _syncCompleteController.add(null);
    } catch (e) {
      debugPrint('Sync failed: $e');
    } finally {
      _isSyncing = false;
    }
  }

  /// Manually resolve conflict by either:
  /// - keeping local: increments client version to match server, triggers sync again
  /// - keeping server: overwrites local with server values
  /// - merging: saves merged note locally, sets to pending, triggers sync again
  Future<void> resolveConflict(NoteModel note, String resolvedTitle, String resolvedContent, int finalVersion) async {
    final resolvedNote = note.copyWith(
      title: resolvedTitle,
      content: resolvedContent,
      syncStatus: SyncStatus.pending,
      version: finalVersion,
      clearServerData: true,
      lastModified: DateTime.now(),
    );
    await _dbHelper.updateNote(resolvedNote);
    
    // Trigger sync to push resolution
    await sync();
  }
}
