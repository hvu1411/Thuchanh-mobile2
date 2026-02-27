import 'dart:convert';
import 'dart:ui';

class DrawingPoint {
  final double x;
  final double y;
  final double strokeWidth;
  final int colorValue;

  DrawingPoint({
    required this.x,
    required this.y,
    this.strokeWidth = 3.0,
    this.colorValue = 0xFF000000,
  });

  Map<String, dynamic> toJson() {
    return {
      'x': x,
      'y': y,
      'strokeWidth': strokeWidth,
      'colorValue': colorValue,
    };
  }

  factory DrawingPoint.fromJson(Map<String, dynamic> json) {
    return DrawingPoint(
      x: (json['x'] as num).toDouble(),
      y: (json['y'] as num).toDouble(),
      strokeWidth: (json['strokeWidth'] as num?)?.toDouble() ?? 3.0,
      colorValue: json['colorValue'] as int? ?? 0xFF000000,
    );
  }

  Offset toOffset() => Offset(x, y);
}

class DrawingStroke {
  final List<DrawingPoint> points;
  final double strokeWidth;
  final int colorValue;

  DrawingStroke({
    required this.points,
    this.strokeWidth = 3.0,
    this.colorValue = 0xFF000000,
  });

  Map<String, dynamic> toJson() {
    return {
      'points': points.map((p) => p.toJson()).toList(),
      'strokeWidth': strokeWidth,
      'colorValue': colorValue,
    };
  }

  factory DrawingStroke.fromJson(Map<String, dynamic> json) {
    return DrawingStroke(
      points: (json['points'] as List<dynamic>)
          .map((p) => DrawingPoint.fromJson(p as Map<String, dynamic>))
          .toList(),
      strokeWidth: (json['strokeWidth'] as num?)?.toDouble() ?? 3.0,
      colorValue: json['colorValue'] as int? ?? 0xFF000000,
    );
  }
}

class Note {
  final String id;
  String title;
  String content;
  DateTime updatedAt;
  List<String> imagePaths;
  List<DrawingStroke> drawingStrokes;

  Note({
    required this.id,
    this.title = '',
    this.content = '',
    DateTime? updatedAt,
    List<String>? imagePaths,
    List<DrawingStroke>? drawingStrokes,
  })  : updatedAt = updatedAt ?? DateTime.now(),
        imagePaths = imagePaths ?? [],
        drawingStrokes = drawingStrokes ?? [];

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'updatedAt': updatedAt.toIso8601String(),
      'imagePaths': imagePaths,
      'drawingStrokes': drawingStrokes.map((s) => s.toJson()).toList(),
    };
  }

  factory Note.fromJson(Map<String, dynamic> json) {
    return Note(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
      content: json['content'] as String? ?? '',
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      imagePaths: (json['imagePaths'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      drawingStrokes: (json['drawingStrokes'] as List<dynamic>?)
              ?.map((s) => DrawingStroke.fromJson(s as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  static String encodeList(List<Note> notes) {
    final List<Map<String, dynamic>> jsonList =
        notes.map((note) => note.toJson()).toList();
    return jsonEncode(jsonList);
  }

  static List<Note> decodeList(String jsonString) {
    final List<dynamic> jsonList = jsonDecode(jsonString) as List<dynamic>;
    return jsonList
        .map((json) => Note.fromJson(json as Map<String, dynamic>))
        .toList();
  }
}