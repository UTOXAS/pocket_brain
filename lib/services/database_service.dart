import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pocket_brain/models/sync_status.dart';
import '../models/note.dart';
import '../models/task.dart';
import '../models/voice_memo.dart';

class DatabaseService {
  static Isar? _isar;

  static Future<Isar> get instance async {
    if (_isar != null) return _isar!;
    final dir = await getApplicationDocumentsDirectory();
    _isar = await Isar.open(
      [NoteSchema, TaskSchema, VoiceMemoSchema],
      directory: dir.path,
      name: 'pocket_brain',
    );
    return _isar!;
  }

  // Notes – only non-deleted
  Future<List<Note>> getAllNotes() async {
    final isar = await instance;
    return isar.notes
        .filter()
        .isDeletedEqualTo(false)
        .sortByUpdatedAtDesc()
        .findAll();
  }

  Future<void> putNote(Note note) async {
    final isar = await instance;
    await isar.writeTxn(() => isar.notes.put(note));
  }

  // MODIFIED: soft-delete
  Future<void> deleteNote(String uuid) async {
    final isar = await instance;
    await isar.writeTxn(() async {
      final note = await isar.notes.filter().uuidEqualTo(uuid).findFirst();
      if (note != null) {
        note.isDeleted = true;
        note.updatedAt = DateTime.now();
        note.syncStatus = SyncStatus.pending;
        await isar.notes.put(note);
      }
    });
  }

  // Tasks
  Future<List<Task>> getAllTasks() async {
    final isar = await instance;
    return isar.tasks
        .filter()
        .isDeletedEqualTo(false)
        .sortByUpdatedAtDesc()
        .findAll();
  }

  Future<void> putTask(Task task) async {
    final isar = await instance;
    await isar.writeTxn(() => isar.tasks.put(task));
  }

  // MODIFIED: soft-delete
  Future<void> deleteTask(String uuid) async {
    final isar = await instance;
    await isar.writeTxn(() async {
      final task = await isar.tasks.filter().uuidEqualTo(uuid).findFirst();
      if (task != null) {
        task.isDeleted = true;
        task.updatedAt = DateTime.now();
        task.syncStatus = SyncStatus.pending;
        await isar.tasks.put(task);
      }
    });
  }

  // Voice Memos
  Future<List<VoiceMemo>> getAllMemos() async {
    final isar = await instance;
    return isar.voiceMemos
        .filter()
        .isDeletedEqualTo(false)
        .sortByUpdatedAtDesc()
        .findAll();
  }

  Future<void> putMemo(VoiceMemo memo) async {
    final isar = await instance;
    await isar.writeTxn(() => isar.voiceMemos.put(memo));
  }

  // MODIFIED: soft-delete
  Future<void> deleteMemo(String uuid) async {
    final isar = await instance;
    await isar.writeTxn(() async {
      final memo = await isar.voiceMemos.filter().uuidEqualTo(uuid).findFirst();
      if (memo != null) {
        memo.isDeleted = true;
        memo.updatedAt = DateTime.now();
        memo.syncStatus = SyncStatus.pending;
        await isar.voiceMemos.put(memo);
      }
    });
  }

  Future<int> pendingCount() async {
    final isar = await instance;
    final notes = await isar.notes
        .filter()
        .syncStatusEqualTo(SyncStatus.pending)
        .count();
    final tasks = await isar.tasks
        .filter()
        .syncStatusEqualTo(SyncStatus.pending)
        .count();
    final memos = await isar.voiceMemos
        .filter()
        .syncStatusEqualTo(SyncStatus.pending)
        .count();
    return notes + tasks + memos;
  }
}
