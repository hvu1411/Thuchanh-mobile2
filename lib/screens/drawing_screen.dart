import 'package:flutter/material.dart';
import '../models/note.dart';

class DrawingScreen extends StatefulWidget {
  final List<DrawingStroke> initialStrokes;

  const DrawingScreen({super.key, required this.initialStrokes});

  @override
  State<DrawingScreen> createState() => _DrawingScreenState();
}

class _DrawingScreenState extends State<DrawingScreen> {
  List<DrawingStroke> _strokes = [];
  List<DrawingPoint> _currentPoints = [];

  double _strokeWidth = 3.0;
  Color _selectedColor = Colors.black;

  final List<Color> _colors = [
    Colors.black,
    Colors.red,
    Colors.blue,
    Colors.green,
    Colors.orange,
    Colors.purple,
    Colors.brown,
    Colors.pink,
  ];

  @override
  void initState() {
    super.initState();
    _strokes = List.from(widget.initialStrokes);
  }

  void _onPanStart(DragStartDetails details) {
    final point = DrawingPoint(
      x: details.localPosition.dx,
      y: details.localPosition.dy,
      strokeWidth: _strokeWidth,
      colorValue: _selectedColor.value,
    );
    setState(() {
      _currentPoints = [point];
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    final point = DrawingPoint(
      x: details.localPosition.dx,
      y: details.localPosition.dy,
      strokeWidth: _strokeWidth,
      colorValue: _selectedColor.value,
    );
    setState(() {
      _currentPoints.add(point);
    });
  }

  void _onPanEnd(DragEndDetails details) {
    setState(() {
      _strokes.add(DrawingStroke(
        points: List.from(_currentPoints),
        strokeWidth: _strokeWidth,
        colorValue: _selectedColor.value,
      ));
      _currentPoints = [];
    });
  }

  void _undo() {
    if (_strokes.isNotEmpty) {
      setState(() {
        _strokes.removeLast();
      });
    }
  }

  void _clear() {
    setState(() {
      _strokes.clear();
      _currentPoints.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('Viết tay', style: TextStyle(fontSize: 18)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context, _strokes),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.undo),
            tooltip: 'Hoàn tác',
            onPressed: _undo,
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Xóa tất cả',
            onPressed: _clear,
          ),
          IconButton(
            icon: const Icon(Icons.check),
            tooltip: 'Xong',
            onPressed: () => Navigator.pop(context, _strokes),
          ),
        ],
      ),
      body: Column(
        children: [
          // Thanh công cụ: chọn màu + kích thước nét
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            color: Colors.grey.shade100,
            child: Row(
              children: [
                // Chọn màu
                ...(_colors.map((color) => GestureDetector(
                      onTap: () => setState(() => _selectedColor = color),
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _selectedColor == color
                                ? Colors.white
                                : Colors.transparent,
                            width: 2,
                          ),
                          boxShadow: _selectedColor == color
                              ? [
                                  BoxShadow(
                                    color: color.withOpacity(0.5),
                                    blurRadius: 6,
                                    spreadRadius: 1,
                                  )
                                ]
                              : null,
                        ),
                      ),
                    ))),
                const Spacer(),
                // Kích thước nét vẽ
                const Icon(Icons.line_weight, size: 18),
                const SizedBox(width: 4),
                SizedBox(
                  width: 80,
                  child: Slider(
                    value: _strokeWidth,
                    min: 1.0,
                    max: 12.0,
                    onChanged: (v) => setState(() => _strokeWidth = v),
                  ),
                ),
              ],
            ),
          ),

          // Vùng vẽ
          Expanded(
            child: GestureDetector(
              onPanStart: _onPanStart,
              onPanUpdate: _onPanUpdate,
              onPanEnd: _onPanEnd,
              child: ClipRect(
                child: CustomPaint(
                  painter: _DrawingPainter(
                    strokes: _strokes,
                    currentPoints: _currentPoints,
                    currentColor: _selectedColor,
                    currentStrokeWidth: _strokeWidth,
                  ),
                  size: Size.infinite,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DrawingPainter extends CustomPainter {
  final List<DrawingStroke> strokes;
  final List<DrawingPoint> currentPoints;
  final Color currentColor;
  final double currentStrokeWidth;

  _DrawingPainter({
    required this.strokes,
    required this.currentPoints,
    required this.currentColor,
    required this.currentStrokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Nền trắng
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = Colors.white,
    );

    // Vẽ các nét đã lưu
    for (final stroke in strokes) {
      _drawStroke(canvas, stroke.points, Color(stroke.colorValue),
          stroke.strokeWidth);
    }

    // Vẽ nét đang vẽ
    if (currentPoints.isNotEmpty) {
      _drawStroke(canvas, currentPoints, currentColor, currentStrokeWidth);
    }
  }

  void _drawStroke(
      Canvas canvas, List<DrawingPoint> points, Color color, double width) {
    if (points.length < 2) return;

    final paint = Paint()
      ..color = color
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final path = Path();
    path.moveTo(points.first.x, points.first.y);

    for (int i = 1; i < points.length; i++) {
      path.lineTo(points[i].x, points[i].y);
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _DrawingPainter oldDelegate) => true;
}