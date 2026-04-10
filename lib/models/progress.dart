import 'package:uuid/uuid.dart';

class Progress {
  final int? id;
  final String lessonId;
  final int isCompleted;
  final int quizScore;
  final int isSynced;
  final String uniqueEventId;

  Progress({
    this.id,
    required this.lessonId,
    required this.isCompleted,
    required this.quizScore,
    required this.isSynced,
    String? uniqueEventId,
  }) : this.uniqueEventId = uniqueEventId ?? const Uuid().v4();

  Map<String, dynamic> toMap() {
    var map = <String, dynamic>{
      'lessonId': lessonId,
      'isCompleted': isCompleted,
      'quizScore': quizScore,
      'isSynced': isSynced,
      'unique_event_id': uniqueEventId,
    };
    if (id != null) {
      map['id'] = id;
    }
    return map;
  }

  factory Progress.fromMap(Map<String, dynamic> map) {
    return Progress(
      id: map['id'],
      lessonId: map['lessonId'],
      isCompleted: map['isCompleted'],
      quizScore: map['quizScore'],
      isSynced: map['isSynced'],
      uniqueEventId: map['unique_event_id'],
    );
  }
}
