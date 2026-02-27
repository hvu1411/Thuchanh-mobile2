import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../models/note.dart';
import '../services/note_storage.dart';
import 'edit_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Note> _allNotes = [];
  List<Note> _filteredNotes = [];
  final TextEditingController _searchController = TextEditingController();
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadNotes();
    _searchController.addListener(_filterNotes);
  }

  @override
  void dispose() {
    _searchController.removeListener(_filterNotes);
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadNotes() async {
    setState(() => _isLoading = true);
    final notes = await NoteStorage.loadNotes();
    notes.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    setState(() {
      _allNotes = notes;
      _filterNotes();
      _isLoading = false;
    });
  }

  void _filterNotes() {
    final query = _searchController.text.toLowerCase().trim();
    setState(() {
      if (query.isEmpty) {
        _filteredNotes = List.from(_allNotes);
      } else {
        _filteredNotes = _allNotes
            .where((note) => note.title.toLowerCase().contains(query))
            .toList();
      }
    });
  }

  Future<void> _navigateToEdit({Note? note}) async {
    final isNew = note == null;
    final editNote = note ??
        Note(
          id: const Uuid().v4(),
          updatedAt: DateTime.now(),
        );

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EditScreen(note: editNote, isNew: isNew),
      ),
    );
    await _loadNotes();
  }

  Future<void> _confirmDelete(Note note) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Xác nhận xóa'),
        content: const Text('Bạn có chắc chắn muốn xóa ghi chú này không?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('OK'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      _allNotes.removeWhere((n) => n.id == note.id);
      await NoteStorage.saveNotes(_allNotes);
      _filterNotes();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Đã xóa ghi chú'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }

  // =============================================
  // BUILD CHÍNH
  // =============================================
  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      // ----- APPBAR: Hiển thị đúng cú pháp yêu cầu -----
      appBar: AppBar(
        title: const Text(
          'Smart Note - Nguyễn Văn A - SV001', // ← SỬA TÊN & MÃ SV CỦA BẠN
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        backgroundColor: colorScheme.inversePrimary,
        centerTitle: true,
      ),

      body: Column(
        children: [
          // ----- SEARCH BAR: Bo góc tròn, icon kính lúp, lọc real-time -----
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Tìm kiếm ghi chú...',
                hintStyle: TextStyle(color: Colors.grey.shade500),
                prefixIcon: Icon(Icons.search, color: Colors.grey.shade600),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () => _searchController.clear(),
                      )
                    : null,
                filled: true,
                fillColor: colorScheme.surfaceContainerHighest.withOpacity(0.4),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide:
                      BorderSide(color: colorScheme.primary, width: 1.5),
                ),
              ),
            ),
          ),

          // ----- NỘI DUNG: Loading / Empty / Grid -----
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredNotes.isEmpty
                    ? _buildEmptyState()
                    : _buildNoteGrid(),
          ),
        ],
      ),

      // ----- FAB: Nút thêm mới (+) góc dưới phải -----
      floatingActionButton: FloatingActionButton(
        onPressed: () => _navigateToEdit(),
        tooltip: 'Thêm ghi chú mới',
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        shape: const CircleBorder(),
        child: const Icon(Icons.add, size: 28),
      ),
    );
  }

  // =============================================
  // TRẠNG THÁI TRỐNG: Hình minh họa mờ + dòng chữ
  // =============================================
  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.note_alt_outlined,
              size: 120,
              color: Colors.grey.shade300,
            ),
            const SizedBox(height: 24),
            Text(
              'Bạn chưa có ghi chú nào,\nhãy tạo mới nhé!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                color: Colors.grey.shade500,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =============================================
  // DANH SÁCH LƯỚI 2 CỘT: Masonry / Staggered Grid
  // =============================================
  Widget _buildNoteGrid() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: MasonryGridView.count(
        crossAxisCount: 2, // Bắt buộc 2 cột
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        itemCount: _filteredNotes.length,
        itemBuilder: (context, index) {
          final note = _filteredNotes[index];
          return _buildNoteCard(note);
        },
      ),
    );
  }

  // =============================================
  // THẺ GHI CHÚ (CARD): Bo góc, đổ bóng, swipe xóa
  // =============================================
  Widget _buildNoteCard(Note note) {
    final dateFormat = DateFormat('dd/MM/yyyy HH:mm');

    // Màu pastel ngẫu nhiên cho mỗi thẻ
    final cardColors = [
      Colors.amber.shade50,
      Colors.blue.shade50,
      Colors.green.shade50,
      Colors.pink.shade50,
      Colors.purple.shade50,
      Colors.teal.shade50,
      Colors.orange.shade50,
      Colors.cyan.shade50,
    ];
    final cardColor = cardColors[note.id.hashCode.abs() % cardColors.length];

    return Dismissible(
      key: Key(note.id),
      direction: DismissDirection.endToStart,
      // Nền đỏ + icon thùng rác khi vuốt
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        decoration: BoxDecoration(
          color: Colors.red.shade400,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.white, size: 30),
      ),
      confirmDismiss: (direction) async {
        await _confirmDelete(note);
        return false;
      },
      child: GestureDetector(
        onTap: () => _navigateToEdit(note: note),
        child: Card(
          elevation: 2, // Đổ bóng nhẹ
          shadowColor: Colors.black.withOpacity(0.1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16), // Bo góc
          ),
          color: cardColor,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // --- Tiêu đề: In đậm, tối đa 1 dòng, overflow ... ---
                if (note.title.isNotEmpty)
                  Text(
                    note.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                if (note.title.isNotEmpty) const SizedBox(height: 8),

                // --- Nội dung tóm tắt: Nhạt màu, tối đa 3 dòng, overflow ... ---
                if (note.content.isNotEmpty)
                  Text(
                    note.content,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade700,
                      height: 1.4,
                    ),
                  ),
                if (note.content.isNotEmpty) const SizedBox(height: 10),

                // --- Ghi chú trống ---
                if (note.title.isEmpty && note.content.isEmpty)
                  Text(
                    'Ghi chú trống',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade400,
                      fontStyle: FontStyle.italic,
                    ),
                  ),

                // --- Thời gian: dd/MM/yyyy HH:mm ở góc dưới thẻ ---
                const SizedBox(height: 4),
                Text(
                  dateFormat.format(note.updatedAt),
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey.shade500,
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