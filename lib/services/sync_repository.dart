// ADDED: Sync repository implementing push + pull
import 'package:dio/dio.dart';
import 'package:isar/isar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api_client.dart';
import '../utils/api_config.dart';
import '../models/note.dart';
import '../models/task.dart';
import '../models/voice_memo.dart';
import '../models/sync_status.dart';
import 'database_service.dart';

class SyncRepository {
  final ApiClient _client;
  final DatabaseService _db;
  static const _lastServerTimeKey = 'last_server_time';

  SyncRepository(this._client, this._db);

  Future<String?> _getLastServerTime() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_lastServerTimeKey);
  }

  Future<void> _setLastServerTime(String iso) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastServerTimeKey, iso);
  }

  Map<String, dynamic> _noteToItem(Note n) => {
    'id': n.uuid,
    'type': 'note',
    'title': n.title,
    'content': n.content,
    'is_completed': false,
    'audio_url': null,
    'client_updated_at': n.updatedAt.toUtc().toIso8601String(),
    'is_deleted': n.isDeleted,
  };

  Map<String, dynamic> _taskToItem(Task t) => {
    'id': t.uuid,
    'type': 'task',
    'title': t.title,
    'content': t.description,
    'is_completed': t.isCompleted,
    'audio_url': null,
    'client_updated_at': t.updatedAt.toUtc().toIso8601String(),
    'is_deleted': t.isDeleted,
  };

  Map<String, dynamic> _memoToItem(VoiceMemo m) => {
    'id': m.uuid,
    'type': 'voice',
    'title': null,
    'content': m.transcription,
    'is_completed': false,
    'audio_url': m.audioUrl,
    'client_updated_at': m.updatedAt.toUtc().toIso8601String(),
    'is_deleted': m.isDeleted,
  };

  Future<void> push() async {
    final isar = await DatabaseService.instance;

    final pendingNotes = await isar.notes
        .filter()
        .syncStatusEqualTo(SyncStatus.pending)
        .findAll();
    final pendingTasks = await isar.tasks
        .filter()
        .syncStatusEqualTo(SyncStatus.pending)
        .findAll();
    final pendingMemos = await isar.voiceMemos
        .filter()
        .syncStatusEqualTo(SyncStatus.pending)
        .findAll();

    final items = <Map<String, dynamic>>[
      ...pendingNotes.map(_noteToItem),
      ...pendingTasks.map(_taskToItem),
      ...pendingMemos.map(_memoToItem),
    ];

    if (items.isEmpty) return;

    final response = await _client.dio.post(
      ApiConfig.syncPush,
      data: {'items': items},
    );

    final data = response.data as Map<String, dynamic>;
    final accepted = (data['accepted'] as List<dynamic>).cast<String>().toSet();
    final conflicts = (data['conflicts'] as List<dynamic>?) ?? [];

    await isar.writeTxn(() async {
      for (final n in pendingNotes) {
        if (accepted.contains(n.uuid)) {
          n.syncStatus = SyncStatus.synced;
          await isar.notes.put(n);
        }
      }
      for (final t in pendingTasks) {
        if (accepted.contains(t.uuid)) {
          t.syncStatus = SyncStatus.synced;
          await isar.tasks.put(t);
        }
      }
      for (final m in pendingMemos) {
        if (accepted.contains(m.uuid)) {
          m.syncStatus = SyncStatus.synced;
          await isar.voiceMemos.put(m);
        }
      }

      // Apply server versions for conflicts (last-write-wins from server)
      for (final c in conflicts) {
        final item = c as Map<String, dynamic>;
        await _upsertItem(isar, item);
      }
    });

    if (data['server_time'] != null) {
      await _setLastServerTime(data['server_time'] as String);
    }
  }

  Future<void> pull() async {
    final since = await _getLastServerTime();
    final response = await _client.dio.get(
      ApiConfig.syncPull,
      queryParameters: since != null ? {'since': since} : null,
    );

    final data = response.data as Map<String, dynamic>;
    final items = (data['items'] as List<dynamic>?) ?? [];
    final serverTime = data['server_time'] as String?;

    final isar = await DatabaseService.instance;
    await isar.writeTxn(() async {
      for (final raw in items) {
        await _upsertItem(isar, raw as Map<String, dynamic>);
      }
    });

    if (serverTime != null) {
      await _setLastServerTime(serverTime);
    }
  }

  Future<void> _upsertItem(Isar isar, Map<String, dynamic> item) async {
    final type = item['type'] as String?;
    final uuid = item['id'] as String;
    final isDeleted = item['is_deleted'] as bool? ?? false;
    final clientUpdated = DateTime.parse(item['client_updated_at'] as String);
    final title = item['title'] as String?;
    final content = item['content'] as String?;
    final isCompleted = item['is_completed'] as bool? ?? false;
    final audioUrl = item['audio_url'] as String?;

    if (type == 'note') {
      var note = await isar.notes.filter().uuidEqualTo(uuid).findFirst();
      note ??= Note();
      note.uuid = uuid;
      note.title = title ?? '';
      note.content = content ?? '';
      note.updatedAt = clientUpdated;
      note.createdAt = note.createdAt.isBefore(DateTime(2000))
          ? clientUpdated
          : note.createdAt;
      note.isDeleted = isDeleted;
      note.syncStatus = SyncStatus.synced;
      await isar.notes.put(note);
    } else if (type == 'task') {
      var task = await isar.tasks.filter().uuidEqualTo(uuid).findFirst();
      task ??= Task();
      task.uuid = uuid;
      task.title = title ?? '';
      task.description = content;
      task.isCompleted = isCompleted;
      task.updatedAt = clientUpdated;
      task.createdAt = task.createdAt.isBefore(DateTime(2000))
          ? clientUpdated
          : task.createdAt;
      task.isDeleted = isDeleted;
      task.syncStatus = SyncStatus.synced;
      await isar.tasks.put(task);
    } else if (type == 'voice') {
      var memo = await isar.voiceMemos.filter().uuidEqualTo(uuid).findFirst();
      memo ??= VoiceMemo();
      memo.uuid = uuid;
      memo.localPath = memo.localPath.isEmpty ? '' : memo.localPath;
      memo.transcription = content;
      memo.audioUrl = audioUrl;
      memo.updatedAt = clientUpdated;
      memo.createdAt = memo.createdAt.isBefore(DateTime(2000))
          ? clientUpdated
          : memo.createdAt;
      memo.isDeleted = isDeleted;
      memo.syncStatus = SyncStatus.synced;
      if (memo.durationMs == 0) memo.durationMs = 0;
      await isar.voiceMemos.put(memo);
    }
  }

  /// Full sync: push then pull
  Future<void> syncNow() async {
    try {
      await push();
      await pull();
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) rethrow;
      // Offline or other network error – keep local pending state
      rethrow;
    }
  }
}
