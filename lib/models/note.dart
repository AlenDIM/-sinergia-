import 'dart:convert';

class Note {
  String id;
  String title;
  String content;
  DateTime createdDate;
  DateTime? modifiedDate;
  List<String> tags;

  Note({
    required this.id,
    required this.title,
    required this.content,
    required this.createdDate,
    this.modifiedDate,
    this.tags = const [],
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'created_date': createdDate.toIso8601String(),
      'modified_date': modifiedDate?.toIso8601String(),
      'tags': tags,
    };
  }

  factory Note.fromJson(Map<String, dynamic> json) {
    return Note(
      id: json['id'],
      title: json['title'],
      content: json['content'],
      createdDate: DateTime.parse(json['created_date']),
      modifiedDate: json['modified_date'] != null
          ? DateTime.parse(json['modified_date'])
          : null,
      tags: List<String>.from(json['tags'] ?? []),
    );
  }

  String toJsonString() {
    return jsonEncode(toJson());
  }

  factory Note.fromJsonString(String jsonString) {
    return Note.fromJson(jsonDecode(jsonString));
  }

  Note copyWith({
    String? id,
    String? title,
    String? content,
    DateTime? createdDate,
    DateTime? modifiedDate,
    List<String>? tags,
  }) {
    return Note(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      createdDate: createdDate ?? this.createdDate,
      modifiedDate: modifiedDate ?? this.modifiedDate,
      tags: tags ?? this.tags,
    );
  }

  String get fileName => 'note_$id.json';

  bool containsText(String query) {
    final lowercaseQuery = query.toLowerCase();
    return title.toLowerCase().contains(lowercaseQuery) ||
        content.toLowerCase().contains(lowercaseQuery) ||
        tags.any((tag) => tag.toLowerCase().contains(lowercaseQuery));
  }
}
