import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/note.dart';
import '../services/file_service.dart';
import 'add_edit_note_screen.dart';

class SearchScreen extends StatefulWidget {
  @override
  _SearchScreenState createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FileService _fileService = FileService();
  List<Note> searchResults = [];
  bool isLoading = false;
  bool hasSearched = false;
  String searchType = 'text'; // 'text', 'date', 'tag'

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _performSearch() async {
    if (_searchController.text.trim().isEmpty) return;

    setState(() {
      isLoading = true;
      hasSearched = true;
    });

    try {
      List<Note> results = [];

      switch (searchType) {
        case 'text':
          results = await _fileService.searchNotes(
            _searchController.text.trim(),
          );
          break;
        case 'date':
          try {
            final date = DateFormat(
              'dd.MM.yyyy',
            ).parse(_searchController.text.trim());
            results = await _fileService.searchNotesByDate(date);
          } catch (e) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Неверный формат даты. Используйте ДД.ММ.ГГГГ'),
              ),
            );
            setState(() {
              isLoading = false;
            });
            return;
          }
          break;
        case 'tag':
          results = await _fileService.searchNotesByTag(
            _searchController.text.trim(),
          );
          break;
      }

      setState(() {
        searchResults = results;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        isLoading = false;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Ошибка поиска: $e')));
    }
  }

  void _clearSearch() {
    setState(() {
      _searchController.clear();
      searchResults.clear();
      hasSearched = false;
    });
  }

  String get _searchHint {
    switch (searchType) {
      case 'text':
        return 'Поиск по заголовку или содержанию';
      case 'date':
        return 'Дата (ДД.ММ.ГГГГ)';
      case 'tag':
        return 'Поиск по тегам';
      default:
        return 'Поиск';
    }
  }

  IconData get _searchIcon {
    switch (searchType) {
      case 'text':
        return Icons.text_fields;
      case 'date':
        return Icons.calendar_today;
      case 'tag':
        return Icons.local_offer;
      default:
        return Icons.search;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Поиск заметок'),
        actions: [
          if (hasSearched)
            IconButton(icon: Icon(Icons.clear), onPressed: _clearSearch),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: EdgeInsets.all(16),
            child: Column(
              children: [
                // Переключатель типов поиска
                SegmentedButton<String>(
                  segments: [
                    ButtonSegment<String>(
                      value: 'text',
                      label: Text('Текст'),
                      icon: Icon(Icons.text_fields),
                    ),
                    ButtonSegment<String>(
                      value: 'date',
                      label: Text('Дата'),
                      icon: Icon(Icons.calendar_today),
                    ),
                    ButtonSegment<String>(
                      value: 'tag',
                      label: Text('Теги'),
                      icon: Icon(Icons.local_offer),
                    ),
                  ],
                  selected: {searchType},
                  onSelectionChanged: (Set<String> newSelection) {
                    setState(() {
                      searchType = newSelection.first;
                      _searchController.clear();
                      searchResults.clear();
                      hasSearched = false;
                    });
                  },
                ),
                SizedBox(height: 16),

                // Поле поиска
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        decoration: InputDecoration(
                          labelText: _searchHint,
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(_searchIcon),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                                  icon: Icon(Icons.clear),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() {});
                                  },
                                )
                              : null,
                        ),
                        onChanged: (value) => setState(() {}),
                        onSubmitted: (_) => _performSearch(),
                        keyboardType: searchType == 'date'
                            ? TextInputType.datetime
                            : TextInputType.text,
                      ),
                    ),
                    SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: _searchController.text.trim().isEmpty
                          ? null
                          : _performSearch,
                      child: isLoading
                          ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(Icons.search),
                    ),
                  ],
                ),

                // Статистика результатов
                if (hasSearched && !isLoading) ...[
                  SizedBox(height: 8),
                  Text(
                    'Найдено: ${searchResults.length} заметок',
                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
          Expanded(child: _buildSearchResults()),
        ],
      ),
    );
  }

  Widget _buildSearchResults() {
    if (!hasSearched) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(_searchIcon, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              _searchHint,
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
            if (searchType == 'date') ...[
              SizedBox(height: 8),
              Text(
                'Пример: 25.12.2024',
                style: TextStyle(fontSize: 14, color: Colors.grey[400]),
              ),
            ],
          ],
        ),
      );
    }

    if (isLoading) {
      return Center(child: CircularProgressIndicator());
    }

    if (searchResults.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'Заметки не найдены',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            SizedBox(height: 8),
            Text(
              'Попробуйте изменить запрос или тип поиска',
              style: TextStyle(color: Colors.grey),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: searchResults.length,
      itemBuilder: (context, index) {
        final note = searchResults[index];
        return Card(
          margin: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: ListTile(
            title: Text(
              note.title,
              style: TextStyle(fontWeight: FontWeight.bold),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  note.content,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (note.tags.isNotEmpty) ...[
                  SizedBox(height: 4),
                  Wrap(
                    spacing: 4,
                    children: note.tags
                        .take(3)
                        .map(
                          (tag) => Chip(
                            label: Text(tag, style: TextStyle(fontSize: 10)),
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                            visualDensity: VisualDensity.compact,
                            backgroundColor: Colors.green.shade50,
                          ),
                        )
                        .toList(),
                  ),
                ],
                SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      DateFormat('dd.MM.yyyy HH:mm').format(note.createdDate),
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    if (note.modifiedDate != null) ...[
                      Text(' • ', style: TextStyle(color: Colors.grey)),
                      Icon(Icons.edit, size: 12, color: Colors.grey),
                      SizedBox(width: 2),
                      Text(
                        'изм.',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ],
                ),
              ],
            ),
            trailing: Icon(Icons.arrow_forward_ios, size: 16),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AddEditNoteScreen(note: note),
                ),
              ).then((_) {
                Navigator.pop(context, true);
              });
            },
          ),
        );
      },
    );
  }
}
