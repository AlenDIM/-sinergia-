import 'package:flutter/material.dart';
import '../services/file_service.dart';

class TagsScreen extends StatefulWidget {
  @override
  _TagsScreenState createState() => _TagsScreenState();
}

class _TagsScreenState extends State<TagsScreen> {
  final FileService _fileService = FileService();
  List<String> tags = [];
  Map<String, int> tagCounts = {};
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadTags();
  }

  Future<void> _loadTags() async {
    setState(() {
      isLoading = true;
    });

    try {
      final allTags = await _fileService.getAllTags();
      final allNotes = await _fileService.loadAllNotes();

      // Подсчитываем количество заметок для каждого тега
      Map<String, int> counts = {};
      for (final tag in allTags) {
        counts[tag] = allNotes.where((note) => note.tags.contains(tag)).length;
      }

      setState(() {
        tags = allTags;
        tagCounts = counts;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        isLoading = false;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Ошибка загрузки тегов: $e')));
    }
  }

  Future<void> _showStatistics() async {
    try {
      final stats = await _fileService.getStatistics();
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Статистика'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildStatItem('Всего заметок:', '${stats['totalNotes']}'),
              _buildStatItem('Всего тегов:', '${stats['totalTags']}'),
              _buildStatItem(
                'Средняя длина:',
                '${(stats['averageContentLength'] as double).toStringAsFixed(0)} символов',
              ),
              if (stats['oldestNote'] != null)
                _buildStatItem(
                  'Первая заметка:',
                  _formatDate(stats['oldestNote']),
                ),
              if (stats['newestNote'] != null)
                _buildStatItem(
                  'Последняя заметка:',
                  _formatDate(stats['newestNote']),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Закрыть'),
            ),
          ],
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Ошибка загрузки статистики: $e')));
    }
  }

  Widget _buildStatItem(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(value, style: TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
  }

  Color _getTagColor(String tag, int count) {
    if (count >= 10) return Colors.red.shade100;
    if (count >= 5) return Colors.orange.shade100;
    if (count >= 3) return Colors.yellow.shade100;
    return Colors.green.shade100;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Теги'),
        actions: [
          IconButton(icon: Icon(Icons.analytics), onPressed: _showStatistics),
        ],
      ),
      body: isLoading
          ? Center(child: CircularProgressIndicator())
          : tags.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.local_offer_outlined,
                    size: 64,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Нет тегов',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Создайте заметки с тегами для их отображения здесь',
                    style: TextStyle(color: Colors.grey),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadTags,
              child: Column(
                children: [
                  // Заголовок с количеством
                  Container(
                    padding: EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Icon(Icons.local_offer, color: Colors.green),
                        SizedBox(width: 8),
                        Text(
                          'Всего тегов: ${tags.length}',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Spacer(),
                        Text(
                          'Нажмите на тег для фильтрации',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Список тегов
                  Expanded(
                    child: ListView.builder(
                      itemCount: tags.length,
                      itemBuilder: (context, index) {
                        final tag = tags[index];
                        final count = tagCounts[tag] ?? 0;

                        return Card(
                          margin: EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 4,
                          ),
                          child: ListTile(
                            leading: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: _getTagColor(tag, count),
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Text(
                                  count.toString(),
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                            ),
                            title: Text(
                              tag,
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: Text(
                              count == 1
                                  ? '1 заметка'
                                  : count < 5
                                  ? '$count заметки'
                                  : '$count заметок',
                              style: TextStyle(color: Colors.grey[600]),
                            ),
                            trailing: Icon(
                              Icons.filter_list,
                              color: Colors.green,
                            ),
                            onTap: () {
                              Navigator.pop(context, tag);
                            },
                          ),
                        );
                      },
                    ),
                  ),

                  // Легенда
                  Container(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Цветовая схема:',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _buildLegendItem('1-2', Colors.green.shade100),
                            _buildLegendItem('3-4', Colors.yellow.shade100),
                            _buildLegendItem('5-9', Colors.orange.shade100),
                            _buildLegendItem('10+', Colors.red.shade100),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Column(
      children: [
        Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.grey.shade300),
          ),
        ),
        SizedBox(height: 4),
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
      ],
    );
  }
}
