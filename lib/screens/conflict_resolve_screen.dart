import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/note_model.dart';
import '../services/sync_service.dart';

class ConflictResolveScreen extends ConsumerStatefulWidget {
  final NoteModel note;

  const ConflictResolveScreen({super.key, required this.note});

  @override
  ConsumerState<ConflictResolveScreen> createState() => _ConflictResolveScreenState();
}

class _ConflictResolveScreenState extends ConsumerState<ConflictResolveScreen> {
  late String _mergedTitle;
  late String _mergedContent;
  bool _isMerging = false;

  @override
  void initState() {
    super.initState();
    // Default merged view to local title and both contents concatenated
    _mergedTitle = widget.note.title;
    _mergedContent = "${widget.note.content}\n\n=== Merged Server Version ===\n${widget.note.serverContent ?? ''}";
  }

  void _resolveWith(String title, String content, int version) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(color: Colors.tealAccent),
      ),
    );

    // Run remote conflict resolution trigger
    await SyncService.instance.resolveConflict(
      widget.note,
      title,
      content,
      version,
    );

    if (mounted) {
      Navigator.pop(context); // Dismiss loading dialog
      Navigator.pop(context); // Back to home
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Conflict resolved and synced successfully!"),
          backgroundColor: Colors.teal,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final note = widget.note;
    final textStyle = const TextStyle(color: Colors.white);
    
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: const Text("Resolve Note Conflict", style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF1E1E1E),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              color: const Color(0xFFFFECB3),
              margin: const EdgeInsets.only(bottom: 20),
              child: const Padding(
                padding: EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, color: Colors.amber, size: 28),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        "This note was edited locally and on the server. Please select a version to keep or merge them.",
                        style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w600),
                      ),
                    )
                  ],
                ),
              ),
            ),
            
            // Side-by-Side Comparison
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Local version
                Expanded(
                  child: Card(
                    color: const Color(0xFF1E1E1E),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: const BorderSide(color: Colors.cyan, width: 1.5),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.phone_android_rounded, color: Colors.cyan, size: 20),
                              SizedBox(width: 6),
                              Text("Local Version", style: TextStyle(color: Colors.cyan, fontWeight: FontWeight.bold)),
                            ],
                          ),
                          const Divider(color: Colors.white24, height: 20),
                          Text("Title:", style: TextStyle(color: Colors.white54, fontSize: 12)),
                          Text(note.title, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 12),
                          Text("Content:", style: TextStyle(color: Colors.white54, fontSize: 12)),
                          Text(note.content, style: const TextStyle(color: Colors.white70, fontSize: 14)),
                          const SizedBox(height: 12),
                          Text("Version: v${note.version}", style: const TextStyle(color: Colors.white38, fontSize: 11)),
                          const SizedBox(height: 20),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.cyan,
                              foregroundColor: Colors.black,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: () => _resolveWith(note.title, note.content, note.serverVersion ?? note.version),
                            child: const Text("Keep Local"),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                // Server version
                Expanded(
                  child: Card(
                    color: const Color(0xFF1E1E1E),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: const BorderSide(color: Colors.tealAccent, width: 1.5),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.cloud_queue_rounded, color: Colors.tealAccent, size: 20),
                              SizedBox(width: 6),
                              Text("Server Version", style: TextStyle(color: Colors.tealAccent, fontWeight: FontWeight.bold)),
                            ],
                          ),
                          const Divider(color: Colors.white24, height: 20),
                          Text("Title:", style: TextStyle(color: Colors.white54, fontSize: 12)),
                          Text(note.serverTitle ?? 'Untitled', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 12),
                          Text("Content:", style: TextStyle(color: Colors.white54, fontSize: 12)),
                          Text(note.serverContent ?? '', style: const TextStyle(color: Colors.white70, fontSize: 14)),
                          const SizedBox(height: 12),
                          Text("Version: v${note.serverVersion ?? 1}", style: const TextStyle(color: Colors.white38, fontSize: 11)),
                          const SizedBox(height: 20),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.tealAccent,
                              foregroundColor: Colors.black,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: () => _resolveWith(
                              note.serverTitle ?? note.title,
                              note.serverContent ?? note.content,
                              note.serverVersion ?? 1,
                            ),
                            child: const Text("Keep Server"),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 24),
            
            // Custom Merge Tool
            Card(
              color: const Color(0xFF1E1E1E),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "Custom Merge Resolution",
                          style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        Switch(
                          value: _isMerging,
                          activeColor: Colors.tealAccent,
                          onChanged: (val) {
                            setState(() {
                              _isMerging = val;
                            });
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (_isMerging) ...[
                      TextField(
                        style: textStyle,
                        decoration: const InputDecoration(
                          labelText: "Merged Title",
                          labelStyle: TextStyle(color: Colors.tealAccent),
                          enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white38)),
                          focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.tealAccent)),
                        ),
                        controller: TextEditingController(text: _mergedTitle)
                          ..addListener(() {
                            // Quick assign controller change without rebuilding everything
                          }),
                        onChanged: (val) => _mergedTitle = val,
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        style: textStyle,
                        maxLines: null,
                        decoration: const InputDecoration(
                          labelText: "Merged Content",
                          labelStyle: TextStyle(color: Colors.tealAccent),
                          enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white38)),
                          focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.tealAccent)),
                        ),
                        controller: TextEditingController(text: _mergedContent),
                        onChanged: (val) => _mergedContent = val,
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.tealAccent,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () {
                          // Merge action sends combined version keeping server version counter to satisfy safety edits
                          _resolveWith(_mergedTitle, _mergedContent, note.serverVersion ?? note.version);
                        },
                        child: const Center(
                          child: Text("Save & Apply Merged Note", style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ] else
                      const Text(
                        "Toggle the switch to edit and customize a merged version of the note manually.",
                        style: TextStyle(color: Colors.white38, fontSize: 13),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
class ColorOption {
  static const Color amberContainer = Color(0xFFFFECB3);
}
