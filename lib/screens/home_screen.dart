import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/note_model.dart';
import '../providers/auth_provider.dart';
import '../providers/connectivity_provider.dart';
import '../providers/notes_provider.dart';
import '../services/api_service.dart';
import 'conflict_resolve_screen.dart';
import 'note_detail_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  String _searchQuery = "";
  bool _showMockServerPanel = false;

  // Controller for manual mock server edits to trigger conflict
  final _mockEditTitleController = TextEditingController();
  final _mockEditContentController = TextEditingController();
  String? _mockEditSelectedId;

  Widget _buildSyncBadge(SyncStatus status) {
    Color color;
    IconData icon;
    String label;

    switch (status) {
      case SyncStatus.synced:
        color = Colors.tealAccent;
        icon = Icons.done_all_rounded;
        label = "Synced";
        break;
      case SyncStatus.pending:
        color = Colors.orangeAccent;
        icon = Icons.hourglass_empty_rounded;
        label = "Pending Sync";
        break;
      case SyncStatus.conflict:
        color = Colors.redAccent;
        icon = Icons.warning_amber_rounded;
        label = "Conflict";
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.4), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final notes = ref.watch(notesProvider);
    final user = ref.watch(authProvider);
    final connectivity = ref.watch(connectivityProvider);
    final isOnline = connectivity == ConnectivityState.online;

    // Filter notes based on search query
    final filteredNotes = notes.where((note) {
      final q = _searchQuery.toLowerCase();
      return note.title.toLowerCase().contains(q) || note.content.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A), // Premium Dark Blue Slate
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E293B),
        elevation: 0,
        title: Row(
          children: [
            CircleAvatar(
              backgroundColor: Colors.tealAccent.withOpacity(0.2),
              child: Text(
                (user?.username.isNotEmpty == true) ? user!.username[0].toUpperCase() : 'G',
                style: const TextStyle(color: Colors.tealAccent, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user?.username ?? "Guest Member",
                  style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                ),
                Text(
                  user?.email ?? "guest@notesapp.io",
                  style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 10),
                ),
              ],
            ),
          ],
        ),
        actions: [
          // Connection Switch Badge
          Row(
            children: [
              Icon(
                isOnline ? Icons.wifi_rounded : Icons.wifi_off_rounded,
                color: isOnline ? Colors.tealAccent : Colors.redAccent,
                size: 20,
              ),
              const SizedBox(width: 8),
              Switch(
                value: isOnline,
                activeColor: Colors.tealAccent,
                inactiveThumbColor: Colors.redAccent,
                onChanged: (value) {
                  // Toggle simulation state
                  ref.read(connectivityProvider.notifier).toggleSimulation(!value);
                },
              ),
            ],
          ),
          IconButton(
            icon: Icon(
              Icons.dns_rounded,
              color: _showMockServerPanel ? Colors.tealAccent : Colors.white54,
            ),
            tooltip: "Mock API DB Panel",
            onPressed: () {
              setState(() {
                _showMockServerPanel = !_showMockServerPanel;
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: Colors.white54),
            onPressed: () {
              ref.read(authProvider.notifier).logout();
              Navigator.pushReplacementNamed(context, '/');
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Simulated Offline status bar if offline
          if (!isOnline)
            Container(
              color: Colors.redAccent.withOpacity(0.2),
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.cloud_off_rounded, color: Colors.redAccent, size: 14),
                  SizedBox(width: 6),
                  Text(
                    "Working Offline • Local Edits are queued",
                    style: TextStyle(color: Colors.redAccent, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),

          // Search Bar
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              onChanged: (val) {
                setState(() {
                  _searchQuery = val;
                });
              },
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: "Search your notes...",
                hintStyle: TextStyle(color: Colors.white.withOpacity(0.35)),
                prefixIcon: const Icon(Icons.search_rounded, color: Colors.white54),
                filled: true,
                fillColor: const Color(0xFF1E293B),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),

          // Sliding Mock Remote API Server panel
          if (_showMockServerPanel) _buildMockServerDashboard(isOnline),

          // Main Notes grid/list list view
          Expanded(
            child: filteredNotes.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.note_alt_outlined,
                          size: 64,
                          color: Colors.white.withOpacity(0.2),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          "No notes found",
                          style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 16),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          "Create your first note by clicking the '+' button.",
                          style: TextStyle(color: Colors.white.withOpacity(0.25), fontSize: 12),
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: () async {
                      if (isOnline) {
                        await ref.read(notesProvider.notifier).syncNotes();
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("Cannot refresh sync while offline!"),
                            duration: Duration(seconds: 2),
                          ),
                        );
                      }
                    },
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: filteredNotes.length,
                      itemBuilder: (context, index) {
                        final note = filteredNotes[index];
                        return Card(
                          color: const Color(0xFF1E293B),
                          margin: const EdgeInsets.only(bottom: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: note.syncStatus == SyncStatus.conflict
                                ? const BorderSide(color: Colors.redAccent, width: 1.5)
                                : BorderSide(color: Colors.white.withOpacity(0.05), width: 1),
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () {
                              if (note.syncStatus == SyncStatus.conflict) {
                                // Navigate to conflict resolution screen
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => ConflictResolveScreen(note: note),
                                  ),
                                );
                              } else {
                                // Edit Note Detail screen
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => NoteDetailScreen(note: note),
                                  ),
                                );
                              }
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          note.title,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      _buildSyncBadge(note.syncStatus),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    note.content,
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.7),
                                      fontSize: 14,
                                    ),
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        "v${note.version} • ${note.lastModified.toLocal().toString().substring(11, 16)}",
                                        style: TextStyle(
                                          color: Colors.white.withOpacity(0.3),
                                          fontSize: 11,
                                        ),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 20),
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(),
                                        onPressed: () {
                                          ref.read(notesProvider.notifier).deleteNote(note.id);
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            const SnackBar(
                                              content: Row(
                                                children: [
                                                  Icon(Icons.delete_sweep_rounded, color: Colors.redAccent),
                                                  SizedBox(width: 10),
                                                  Text("Note deleted successfully"),
                                                ],
                                              ),
                                              backgroundColor: Color(0xFF1E293B),
                                              behavior: SnackBarBehavior.floating,
                                              duration: Duration(seconds: 2),
                                            ),
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.tealAccent,
        foregroundColor: Colors.black,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: const Icon(Icons.add_rounded, size: 30),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const NoteDetailScreen(),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMockServerDashboard(bool isOnline) {
    final mockNotes = ApiService.instance.getRawRemoteNotes();
    
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.tealAccent.withOpacity(0.3), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.dns_rounded, color: Colors.tealAccent, size: 18),
                  SizedBox(width: 8),
                  Text(
                    "Simulated REST Server Control",
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ],
              ),
              Text(
                "DB Count: ${mockNotes.length}",
                style: const TextStyle(color: Colors.tealAccent, fontSize: 12),
              ),
            ],
          ),
          const Divider(color: Colors.white24, height: 16),
          const Text(
            "Modify Mock Server db Directly to Trigger Sync Conflicts:",
            style: TextStyle(color: Colors.white60, fontSize: 11, fontStyle: FontStyle.italic),
          ),
          const SizedBox(height: 8),
          
          if (mockNotes.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8.0),
              child: Text(
                "No notes are currently stored on the simulated mock server.",
                style: TextStyle(color: Colors.white38, fontSize: 12),
              ),
            )
          else ...[
            DropdownButton<String>(
              dropdownColor: const Color(0xFF1E293B),
              value: _mockEditSelectedId,
              hint: const Text("Select note to modify remote version", style: TextStyle(color: Colors.white54, fontSize: 12)),
              style: const TextStyle(color: Colors.white, fontSize: 13),
              isExpanded: true,
              underline: const SizedBox(),
              items: mockNotes.map((n) {
                return DropdownMenuItem<String>(
                  value: n.id,
                  child: Text("${n.title} (v${n.version})"),
                );
              }).toList(),
              onChanged: (val) {
                setState(() {
                  _mockEditSelectedId = val;
                  final selectedNote = mockNotes.firstWhere((n) => n.id == val);
                  _mockEditTitleController.text = selectedNote.title;
                  _mockEditContentController.text = selectedNote.content;
                });
              },
            ),
            const SizedBox(height: 8),
            if (_mockEditSelectedId != null) ...[
              TextField(
                controller: _mockEditTitleController,
                style: const TextStyle(color: Colors.white, fontSize: 13),
                decoration: const InputDecoration(
                  labelText: "Remote Server Title Update",
                  labelStyle: TextStyle(color: Colors.tealAccent, fontSize: 11),
                  contentPadding: EdgeInsets.symmetric(vertical: 4),
                ),
              ),
              const SizedBox(height: 4),
              TextField(
                controller: _mockEditContentController,
                style: const TextStyle(color: Colors.white, fontSize: 13),
                decoration: const InputDecoration(
                  labelText: "Remote Server Content Update",
                  labelStyle: TextStyle(color: Colors.tealAccent, fontSize: 11),
                  contentPadding: EdgeInsets.symmetric(vertical: 4),
                ),
              ),
              const SizedBox(height: 10),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.tealAccent,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: () {
                  if (_mockEditSelectedId != null) {
                    // Update server directly
                    ApiService.instance.forceRemoteUpdate(
                      _mockEditSelectedId!,
                      _mockEditTitleController.text,
                      _mockEditContentController.text,
                    );
                    
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text("Server DB modified directly! Make changes locally offline to create a conflict."),
                        backgroundColor: Colors.teal,
                      ),
                    );
                    
                    setState(() {
                      _mockEditSelectedId = null;
                      _mockEditTitleController.clear();
                      _mockEditContentController.clear();
                    });
                  }
                },
                child: const Text("Apply Server-side Change", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              ),
            ],
          ]
        ],
      ),
    );
  }
}
