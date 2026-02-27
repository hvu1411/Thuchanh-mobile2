import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import '../models/note.dart';
import '../services/note_storage.dart';
import 'drawing_screen.dart';

class EditScreen extends StatefulWidget {
  final Note note;
  final bool isNew;

  const EditScreen({super.key, required this.note, this.isNew = false});

  @override
  State<EditScreen> createState() => _EditScreenState();
}

class _EditScreenState extends State<EditScreen> {
  late TextEditingController _titleController;
  late TextEditingController _contentController;
  late List<String> _imagePaths;
  late List<DrawingStroke> _drawingStrokes;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.note.title);
    _contentController = TextEditingController(text: widget.note.content);
    _imagePaths = List.from(widget.note.imagePaths);
    _drawingStrokes = List.from(widget.note.drawingStrokes);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  // ---- CHỌN ẢNH ----
  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (pickedFile != null) {
        // Copy ảnh vào thư mục app để lưu trữ vĩnh viễn
        final appDir = await getApplicationDocumentsDirectory();
        final fileName = '${const Uuid().v4()}.jpg';
        final savedPath = '${appDir.path}/$fileName';
        await File(pickedFile.path).copy(savedPath);

        setState(() {
          _imagePaths.add(savedPath);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không thể chọn ảnh: $e')),
        );
      }
    }
  }

  void _showImagePickerDialog() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Thêm ảnh',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.camera_alt, color: Colors.blue),
                title: const Text('Chụp ảnh'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library, color: Colors.green),
                title: const Text('Chọn từ thư viện'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickImage(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---- XÓA ẢNH ----
  void _removeImage(int index) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa ảnh'),
        content: const Text('Bạn có muốn xóa ảnh này không?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              setState(() {
                _imagePaths.removeAt(index);
              });
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
  }

  // ---- MỞ MÀN HÌNH VẼ TAY ----
  Future<void> _openDrawing() async {
    final result = await Navigator.push<List<DrawingStroke>>(
      context,
      MaterialPageRoute(
        builder: (_) => DrawingScreen(initialStrokes: _drawingStrokes),
      ),
    );
    if (result != null) {
      setState(() {
        _drawingStrokes = result;
      });
    }
  }

  // ---- AUTO-SAVE KHI BACK ----
  Future<void> _saveAndExit() async {
    final title = _titleController.text.trim();
    final content = _contentController.text.trim();

    // Ghi chú mới mà trống hoàn toàn → không lưu
    if (widget.isNew &&
        title.isEmpty &&
        content.isEmpty &&
        _imagePaths.isEmpty &&
        _drawingStrokes.isEmpty) {
      Navigator.pop(context);
      return;
    }

    widget.note.title = title;
    widget.note.content = content;
    widget.note.updatedAt = DateTime.now();
    widget.note.imagePaths = _imagePaths;
    widget.note.drawingStrokes = _drawingStrokes;

    final notes = await NoteStorage.loadNotes();
    final existingIndex = notes.indexWhere((n) => n.id == widget.note.id);

    if (existingIndex >= 0) {
      notes[existingIndex] = widget.note;
    } else {
      notes.add(widget.note);
    }

    await NoteStorage.saveNotes(notes);

    if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, dynamic result) async {
        if (didPop) return;
        await _saveAndExit();
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Theme.of(context).colorScheme.inversePrimary,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: _saveAndExit,
          ),
          title: const Text(
            'Ghi chú',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
          ),
          elevation: 0,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ---- Tiêu đề ----
              TextField(
                controller: _titleController,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
                decoration: const InputDecoration(
                  hintText: 'Tiêu đề',
                  hintStyle: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey,
                  ),
                  border: InputBorder.none,
                ),
                maxLines: null,
                textCapitalization: TextCapitalization.sentences,
              ),
              const Divider(height: 1, thickness: 0.5),
              const SizedBox(height: 8),

              // ---- Nội dung ----
              TextField(
                controller: _contentController,
                style: const TextStyle(fontSize: 16, height: 1.6),
                decoration: const InputDecoration(
                  hintText: 'Bắt đầu viết ghi chú...',
                  hintStyle: TextStyle(fontSize: 16, color: Colors.grey),
                  border: InputBorder.none,
                ),
                maxLines: null,
                keyboardType: TextInputType.multiline,
                textCapitalization: TextCapitalization.sentences,
              ),
              const SizedBox(height: 16),

              // ---- HIỂN THỊ ẢNH ĐÃ THÊM ----
              if (_imagePaths.isNotEmpty) ...[
                const Text(
                  'Ảnh đính kèm',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 150,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _imagePaths.length,
                    itemBuilder: (context, index) {
                      final path = _imagePaths[index];
                      return Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.file(
                                File(path),
                                width: 150,
                                height: 150,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(
                                  width: 150,
                                  height: 150,
                                  color: Colors.grey.shade200,
                                  child: const Icon(Icons.broken_image,
                                      size: 40, color: Colors.grey),
                                ),
                              ),
                            ),
                            Positioned(
                              top: 4,
                              right: 4,
                              child: GestureDetector(
                                onTap: () => _removeImage(index),
                                child: Container(
                                  decoration: const BoxDecoration(
                                    color: Colors.red,
                                    shape: BoxShape.circle,
                                  ),
                                  padding: const EdgeInsets.all(4),
                                  child: const Icon(Icons.close,
                                      size: 16, color: Colors.white),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // ---- HIỂN THỊ BẢN VẼ TAY ----
              if (_drawingStrokes.isNotEmpty) ...[
                const Text(
                  'Chữ viết tay',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: _openDrawing,
                  child: Container(
                    height: 200,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: CustomPaint(
                        painter: _MiniDrawingPainter(strokes: _drawingStrokes),
                        size: Size.infinite,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ],
          ),
        ),

        // ---- THANH CÔNG CỤ DƯỚI: Thêm ảnh + Viết tay ----
        bottomNavigationBar: SafeArea(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              border: Border(
                top: BorderSide(color: Colors.grey.shade300, width: 0.5),
              ),
            ),
            child: Row(
              children: [
                // Nút thêm ảnh
                IconButton(
                  onPressed: _showImagePickerDialog,
                  icon: const Icon(Icons.image_outlined),
                  tooltip: 'Thêm ảnh',
                  color: Colors.blue,
                  iconSize: 28,
                ),
                const SizedBox(width: 8),
                // Nút viết tay
                IconButton(
                  onPressed: _openDrawing,
                  icon: const Icon(Icons.draw_outlined),
                  tooltip: 'Viết tay',
                  color: Colors.deepPurple,
                  iconSize: 28,
                ),
                const Spacer(),
                // Số ảnh đính kèm
                if (_imagePaths.isNotEmpty)
                  Text(
                    '${_imagePaths.length} ảnh',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Painter nhỏ để hiển thị preview bản vẽ trong edit screen
class _MiniDrawingPainter extends CustomPainter {
  final List<DrawingStroke> strokes;

  _MiniDrawingPainter({required this.strokes});

  @override
  void paint(Canvas canvas, Size size) {
    for (final stroke in strokes) {
      if (stroke.points.length < 2) continue;

      final paint = Paint()
        ..color = Color(stroke.colorValue)
        ..strokeWidth = stroke.strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;

      final path = Path();
      path.moveTo(stroke.points.first.x, stroke.points.first.y);
      for (int i = 1; i < stroke.points.length; i++) {
        path.lineTo(stroke.points[i].x, stroke.points[i].y);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _MiniDrawingPainter oldDelegate) => true;
}