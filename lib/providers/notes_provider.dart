import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../database/database_helper.dart';
import '../models/note_model.dart';
import '../services/sync_service.dart';
import 'connectivity_provider.dart';

class NotesNotifier extends StateNotifier<List<NoteModel>> {
  final Ref _ref;
  final _dbHelper = DatabaseHelper.instance;
  final _uuid = const Uuid();
  StreamSubscription? _syncSubscription;

  NotesNotifier(this._ref) : super([]) {
    _loadNotes();
    
  
    _ref.listen<ConnectivityState>(connectivityProvider, (previous, next) {
      if (next == ConnectivityState.online) {
        syncNotes();
      }
    });

    // Refresh local notes listing whenever sync operations complete
    _syncSubscription = SyncService.instance.onSyncComplete.listen((_) {
      _loadNotes();
    });
  }

  Future<void> _loadNotes() async {
    final notes = await _dbHelper.getNotes();
    state = notes;
  }

  Future<void> addNote(String title, String content) async {
    final newNote = NoteModel(
      id: _uuid.v4(),
      title: title,
      content: content,
      syncStatus: SyncStatus.pending,
      lastModified: DateTime.now(),
      version: 1,
    );

    await _dbHelper.insertNote(newNote);
    await _loadNotes();

    // Trigger sync check
    if (_ref.read(connectivityProvider) == ConnectivityState.online) {
      syncNotes();
    }
  }

  Future<void> editNote(NoteModel note, String newTitle, String newContent) async {
    // Increment local version and mark pending
    final updatedNote = note.copyWith(
      title: newTitle,
      content: newContent,
      syncStatus: SyncStatus.pending,
      version: note.version + 1,
      lastModified: DateTime.now(),
    );

    await _dbHelper.updateNote(updatedNote);
    await _loadNotes();

    // Trigger sync check
    if (_ref.read(connectivityProvider) == ConnectivityState.online) {
      syncNotes();
    }
  }

  Future<void> deleteNote(String id) async {
    await _dbHelper.deleteNote(id);
    await _loadNotes();

    // Trigger sync check
    if (_ref.read(connectivityProvider) == ConnectivityState.online) {
      syncNotes();
    }
  }

  Future<void> syncNotes() async {
    await SyncService.instance.sync();
    await _loadNotes();
  }

  @override
  void dispose() {
    _syncSubscription?.cancel();
    super.dispose();
  }
}

final notesProvider = StateNotifierProvider<NotesNotifier, List<NoteModel>>((ref) {
  return NotesNotifier(ref);
});
