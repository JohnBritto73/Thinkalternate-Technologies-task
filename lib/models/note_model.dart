enum SyncStatus {
  synced,
  pending,
  conflict,
}

class NoteModel {
  final String id;
  final String title;
  final String content;
  final SyncStatus syncStatus;
  final DateTime lastModified;
  final int version; // For optimistic concurrency / conflict detection
  final String? serverTitle; // Server version stored locally in case of conflict
  final String? serverContent; // Server version stored locally in case of conflict
  final int? serverVersion; // Server version number stored locally for conflict comparison

  NoteModel({
    required this.id,
    required this.title,
    required this.content,
    required this.syncStatus,
    required this.lastModified,
    required this.version,
    this.serverTitle,
    this.serverContent,
    this.serverVersion,
  });

  NoteModel copyWith({
    String? id,
    String? title,
    String? content,
    SyncStatus? syncStatus,
    DateTime? lastModified,
    int? version,
    String? serverTitle,
    String? serverContent,
    int? serverVersion,
    bool clearServerData = false,
  }) {
    return NoteModel(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      syncStatus: syncStatus ?? this.syncStatus,
      lastModified: lastModified ?? this.lastModified,
      version: version ?? this.version,
      serverTitle: clearServerData ? null : (serverTitle ?? this.serverTitle),
      serverContent: clearServerData ? null : (serverContent ?? this.serverContent),
      serverVersion: clearServerData ? null : (serverVersion ?? this.serverVersion),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'syncStatus': syncStatus.index,
      'lastModified': lastModified.toIso8601String(),
      'version': version,
      'serverTitle': serverTitle,
      'serverContent': serverContent,
      'serverVersion': serverVersion,
    };
  }

  factory NoteModel.fromMap(Map<String, dynamic> map) {
    return NoteModel(
      id: map['id'] as String,
      title: map['title'] as String,
      content: map['content'] as String,
      syncStatus: SyncStatus.values[map['syncStatus'] as int],
      lastModified: DateTime.parse(map['lastModified'] as String),
      version: map['version'] as int,
      serverTitle: map['serverTitle'] as String?,
      serverContent: map['serverContent'] as String?,
      serverVersion: map['serverVersion'] as int?,
    );
  }

  // To send to remote server (which doesn't care about internal sqlite sync status details)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'lastModified': lastModified.toIso8601String(),
      'version': version,
    };
  }

  factory NoteModel.fromJson(Map<String, dynamic> json) {
    return NoteModel(
      id: json['id'] as String,
      title: json['title'] as String,
      content: json['content'] as String,
      syncStatus: SyncStatus.synced,
      lastModified: DateTime.parse(json['lastModified'] as String),
      version: json['version'] as int? ?? 1,
    );
  }
}
