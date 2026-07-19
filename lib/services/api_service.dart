import '../models/note_model.dart';

/// Simulates a remote REST API.
/// It also allows connecting to a real base URL if configured,
/// but defaults to a fully functional memory-based simulation so that the app
/// works out of the box without spinning up JSON Server.
class ApiService {
  static final ApiService instance = ApiService._init();
  ApiService._init();

  // For simulation
  bool _isOfflineSimulated = false;
  bool get isOfflineSimulated => _isOfflineSimulated;
  
  // Set simulated offline state
  void setOfflineSimulation(bool offline) {
    _isOfflineSimulated = offline;
  }

  // Local simulated remote DB
  final Map<String, NoteModel> _remoteDatabase = {};
  
  // Expose the mock remote DB contents for the UI dashboard (for test/visual feedback)
  List<NoteModel> getRawRemoteNotes() {
    return _remoteDatabase.values.toList();
  }

  // Force remote change to simulate conflicts
  void forceRemoteUpdate(String id, String title, String content) {
    final existing = _remoteDatabase[id];
    final currentVer = existing?.version ?? 0;
    _remoteDatabase[id] = NoteModel(
      id: id,
      title: title,
      content: content,
      syncStatus: SyncStatus.synced,
      lastModified: DateTime.now(),
      version: currentVer + 1,
    );
  }

  Future<void> simulateNetworkLatency() async {
    await Future.delayed(const Duration(milliseconds: 600));
  }

  // --- API Calls ---

  Future<List<NoteModel>> fetchNotes() async {
    await simulateNetworkLatency();
    if (_isOfflineSimulated) {
      throw Exception('Network unavailable (Simulated Offline)');
    }
    
    // Return all remote notes
    return _remoteDatabase.values.toList();
  }

  Future<NoteModel> getNote(String id) async {
    await simulateNetworkLatency();
    if (_isOfflineSimulated) {
      throw Exception('Network unavailable (Simulated Offline)');
    }

    if (!_remoteDatabase.containsKey(id)) {
      throw Exception('Note not found');
    }
    return _remoteDatabase[id]!;
  }

  /// Pushes a note to the remote.
  /// If the server has a newer version, returns HTTP 409 (conflict) containing server version.
  /// If versions match or note doesn't exist, updates remote note and increments server version.
  Future<NoteModel> syncNote(NoteModel localNote) async {
    await simulateNetworkLatency();
    if (_isOfflineSimulated) {
      throw Exception('Network unavailable (Simulated Offline)');
    }

    final remoteNote = _remoteDatabase[localNote.id];

    if (remoteNote != null) {
      // Conflict detection!
      // If local version is less than remote version, we have a conflict.
      if (localNote.version < remoteNote.version) {
        throw ConflictException(
          message: 'Conflict detected: Server version is newer',
          serverNote: remoteNote,
        );
      }
      
      // Update remote version
      final updatedNote = NoteModel(
        id: localNote.id,
        title: localNote.title,
        content: localNote.content,
        syncStatus: SyncStatus.synced,
        lastModified: DateTime.now(),
        version: remoteNote.version + 1, // Server increments version
      );
      _remoteDatabase[localNote.id] = updatedNote;
      return updatedNote;
    } else {
      // Create new note on server
      final updatedNote = NoteModel(
        id: localNote.id,
        title: localNote.title,
        content: localNote.content,
        syncStatus: SyncStatus.synced,
        lastModified: DateTime.now(),
        version: localNote.version, // Starts at client version (usually 1)
      );
      _remoteDatabase[localNote.id] = updatedNote;
      return updatedNote;
    }
  }

  Future<void> deleteNote(String id) async {
    await simulateNetworkLatency();
    if (_isOfflineSimulated) {
      throw Exception('Network unavailable (Simulated Offline)');
    }
    _remoteDatabase.remove(id);
  }
}

class ConflictException implements Exception {
  final String message;
  final NoteModel serverNote;

  ConflictException({required this.message, required this.serverNote});

  @override
  String toString() => 'ConflictException: $message';
}
