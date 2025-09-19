import 'dart:io';
import 'dart:convert';
import 'package:path_provider/path_provider.dart';
import '../models/note.dart';

class FileService {
  static final FileService _instance = FileService._internal();
  factory FileService() => _instance;
  FileService._internal();

  static const String _notesDirectory = 'notes';
  static const String _indexFileName = 'notes_index.json';

  Future<Directory> get _notesDir async {
    final appDir = await getApplicationDocumentsDirectory();
    final notesDir = Directory('${appDir.path}/$_notesDirectory');
    if (!await notesDir.exists()) {
      await notesDir.create(recursive: true);
    }
    return notesDir;
  }

  Future<File> get _indexFile async {
    final notesDir = await _notesDir;
    return File('${notesDir.path}/$_indexFileName');
  }

  Future<List<String>> _loadNotesIndex() async {
    try {
      final indexFile = await _indexFile;
      if (!await indexFile.exists()) {
        return [];
      }

      final content = await indexFile.readAsString();
      final List<dynamic> indexList = jsonDecode(content);
      return indexList.cast<String>();
    } catch (e) {
      return [];
    }
  }

  Future<void> _saveNotesIndex(List<String> noteIds) async {
    final indexFile = await _indexFile;
    await indexFile.writeAsString(jsonEncode(noteIds));
  }

  Future<void> saveNote(Note note) async {
    try {
      final notesDir = await _notesDir;
      final noteFile = File('${notesDir.path}/${note.fileName}');

      await noteFile.writeAsString(note.toJsonString());

      // Обновляем индекс
      final index = await _loadNotesIndex();
      if (!index.contains(note.id)) {
        index.add(note.id);
        await _saveNotesIndex(index);
      }
    } catch (e) {
      throw Exception('Ошибка сохранения заметки: $e');
    }
  }

  Future<Note?> loadNote(String noteId) async {
    try {
      final notesDir = await _notesDir;
      final noteFile = File('${notesDir.path}/note_$noteId.json');

      if (!await noteFile.exists()) {
        return null;
      }

      final content = await noteFile.readAsString();
      return Note.fromJsonString(content);
    } catch (e) {
      return null;
    }
  }

  Future<List<Note>> loadAllNotes() async {
    try {
      final noteIds = await _loadNotesIndex();
      final List<Note> notes = [];

      for (final noteId in noteIds) {
        final note = await loadNote(noteId);
        if (note != null) {
          notes.add(note);
        }
      }

      // Сортируем по дате создания (новые сначала)
      notes.sort((a, b) => b.createdDate.compareTo(a.createdDate));
      return notes;
    } catch (e) {
      return [];
    }
  }

  Future<List<Note>> searchNotes(String query) async {
    try {
      final allNotes = await loadAllNotes();
      return allNotes.where((note) => note.containsText(query)).toList();
    } catch (e) {
      return [];
    }
  }

  Future<List<Note>> searchNotesByDate(DateTime date) async {
    try {
      final allNotes = await loadAllNotes();
      return allNotes.where((note) {
        final noteDate = note.createdDate;
        return noteDate.year == date.year &&
            noteDate.month == date.month &&
            noteDate.day == date.day;
      }).toList();
    } catch (e) {
      return [];
    }
  }

  Future<List<Note>> searchNotesByTag(String tag) async {
    try {
      final allNotes = await loadAllNotes();
      return allNotes
          .where(
            (note) => note.tags.any(
              (noteTag) => noteTag.toLowerCase().contains(tag.toLowerCase()),
            ),
          )
          .toList();
    } catch (e) {
      return [];
    }
  }

  Future<void> deleteNote(String noteId) async {
    try {
      final notesDir = await _notesDir;
      final noteFile = File('${notesDir.path}/note_$noteId.json');

      if (await noteFile.exists()) {
        await noteFile.delete();
      }

      // Удаляем из индекса
      final index = await _loadNotesIndex();
      index.remove(noteId);
      await _saveNotesIndex(index);
    } catch (e) {
      throw Exception('Ошибка удаления заметки: $e');
    }
  }

  Future<bool> noteExists(String noteId) async {
    final notesDir = await _notesDir;
    final noteFile = File('${notesDir.path}/note_$noteId.json');
    return await noteFile.exists();
  }

  Future<List<String>> getAllTags() async {
    try {
      final allNotes = await loadAllNotes();
      final Set<String> allTags = {};

      for (final note in allNotes) {
        allTags.addAll(note.tags);
      }

      final sortedTags = allTags.toList();
      sortedTags.sort();
      return sortedTags;
    } catch (e) {
      return [];
    }
  }

  Future<Map<String, dynamic>> getStatistics() async {
    try {
      final allNotes = await loadAllNotes();
      final allTags = await getAllTags();

      return {
        'totalNotes': allNotes.length,
        'totalTags': allTags.length,
        'averageContentLength': allNotes.isEmpty
            ? 0
            : allNotes
                      .map((note) => note.content.length)
                      .reduce((a, b) => a + b) /
                  allNotes.length,
        'oldestNote': allNotes.isEmpty
            ? null
            : allNotes
                  .map((note) => note.createdDate)
                  .reduce((a, b) => a.isBefore(b) ? a : b),
        'newestNote': allNotes.isEmpty
            ? null
            : allNotes
                  .map((note) => note.createdDate)
                  .reduce((a, b) => a.isAfter(b) ? a : b),
      };
    } catch (e) {
      return {
        'totalNotes': 0,
        'totalTags': 0,
        'averageContentLength': 0,
        'oldestNote': null,
        'newestNote': null,
      };
    }
  }
}
