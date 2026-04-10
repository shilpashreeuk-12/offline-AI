class Lesson {
  final String id;
  final String title;
  final String content;
  final String keywords;
  final String summary;

  Lesson({
    required this.id,
    required this.title,
    required this.content,
    required this.keywords,
    required this.summary,
  });

  factory Lesson.fromJson(Map<String, dynamic> json) {
    return Lesson(
      id: json['id'],
      title: json['title'],
      content: json['content'],
      keywords: json['keywords'],
      summary: json['summary'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'keywords': keywords,
      'summary': summary,
    };
  }

  factory Lesson.fromMap(Map<String, dynamic> map) {
    return Lesson(
      id: map['id'],
      title: map['title'],
      content: map['content'],
      keywords: map['keywords'],
      summary: map['summary'],
    );
  }
}
