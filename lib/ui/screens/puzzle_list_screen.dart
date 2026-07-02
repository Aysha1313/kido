import 'package:flutter/material.dart';
import 'package:collection/collection.dart';
import '../../models/puzzle.dart';
import '../../database/database_helper.dart';
import '../theme/app_theme.dart';
import 'puzzle_detail_screen.dart';
import 'custom_puzzle_builder_screen.dart';

class PuzzleListScreen extends StatefulWidget {
  const PuzzleListScreen({super.key});

  @override
  State<PuzzleListScreen> createState() => _PuzzleListScreenState();
}

class _PuzzleListScreenState extends State<PuzzleListScreen> {
  Map<int, List<Puzzle>> _levels = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPuzzles();
  }

  Future<void> _loadPuzzles() async {
    setState(() => _isLoading = true);
    final puzzles = await DatabaseHelper.instance.getAllPuzzles();
    setState(() {
      _levels = groupBy(puzzles, (Puzzle p) => p.level);
      _isLoading = false;
    });
  }

  Future<void> _deletePuzzle(Puzzle p) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('Delete Puzzle',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: Text(
          'Delete "${p.title}"?\nThis cannot be undone.',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel',
                  style: TextStyle(color: Colors.white54))),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete',
                  style: TextStyle(color: Colors.redAccent))),
        ],
      ),
    );
    if (confirm == true) {
      await DatabaseHelper.instance.deletePuzzle(p.id);
      _loadPuzzles();
    }
  }

  Future<void> _renamePuzzle(Puzzle p) async {
    final ctrl = TextEditingController(text: p.title);
    final newName = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('Rename Puzzle',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'New puzzle name',
            hintStyle: TextStyle(color: Colors.white38),
            enabledBorder:
                UnderlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
            focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: AppTheme.accent)),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel',
                  style: TextStyle(color: Colors.white54))),
          TextButton(
              onPressed: () => Navigator.pop(context, ctrl.text.trim()),
              child: const Text('Save',
                  style: TextStyle(color: AppTheme.accent))),
        ],
      ),
    );
    if (newName != null && newName.isNotEmpty && newName != p.title) {
      await DatabaseHelper.instance.renamePuzzle(p.id, newName);
      _loadPuzzles();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.surface,
        title: const Text('♠ Kida ♣',
            style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.4,
                color: Colors.white)),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Header banner
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFFD4A017),
                        const Color(0xFFF0C040),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Column(
                    children: [
                      const Text('Single Player Card Puzzles',
                          style: TextStyle(
                              color: Colors.black87,
                              fontSize: 18,
                              fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      Text('Win the target tricks by playing smart.',
                          style: TextStyle(
                              color: Colors.black.withOpacity(0.65),
                              fontSize: 13)),
                    ],
                  ),
                ),
                // Puzzle list
                Expanded(
                  child: _levels.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.extension_off,
                                  size: 48, color: Colors.white24),
                              const SizedBox(height: 12),
                              const Text('No puzzles yet.',
                                  style: TextStyle(
                                      color: Colors.white54, fontSize: 15)),
                              const Text('Tap Admin Builder to create one.',
                                  style: TextStyle(
                                      color: Colors.white38, fontSize: 12)),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _levels.keys.length,
                          itemBuilder: (context, index) {
                            final sortedLevels = _levels.keys.toList()..sort();
                            final level = sortedLevels[index];
                            final puzzles = _levels[level]!;
                            return Card(
                              margin: const EdgeInsets.only(bottom: 16),
                              color: AppTheme.surface,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: BorderSide(color: Colors.white.withOpacity(0.05)),
                              ),
                              elevation: 4,
                              child: Theme(
                                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                                child: ExpansionTile(
                                  initiallyExpanded: index == 0,
                                  iconColor: AppTheme.accent,
                                  collapsedIconColor: Colors.white54,
                                  tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  title: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12, vertical: 6),
                                        decoration: BoxDecoration(
                                          color:
                                              AppTheme.accent.withOpacity(0.15),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          border: Border.all(
                                              color: AppTheme.accent
                                                  .withOpacity(0.4)),
                                        ),
                                        child: Text('Level $level',
                                            style: const TextStyle(
                                                color: AppTheme.accent,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 15)),
                                      ),
                                      const SizedBox(width: 12),
                                      Text('${puzzles.length} puzzle${puzzles.length == 1 ? '' : 's'}',
                                          style: const TextStyle(
                                              color: Colors.white54,
                                              fontSize: 13)),
                                    ],
                                  ),
                                  childrenPadding: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
                                  children: puzzles.map((p) => Padding(
                                        padding:
                                            const EdgeInsets.only(bottom: 10),
                                        child: _PuzzleCard(
                                          puzzle: p,
                                          onDelete: () => _deletePuzzle(p),
                                          onRename: () => _renamePuzzle(p),
                                        ),
                                      )).toList(),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => const CustomPuzzleBuilderScreen()),
          );
          if (result == true) _loadPuzzles();
        },
        icon: const Icon(Icons.add),
        label: const Text('Admin Builder'),
        backgroundColor: AppTheme.accent,
        foregroundColor: Colors.black,
      ),
    );
  }
}

// ── Puzzle card widget ────────────────────────────────────────────────────────

class _PuzzleCard extends StatelessWidget {
  final Puzzle puzzle;
  final VoidCallback onDelete;
  final VoidCallback onRename;

  const _PuzzleCard({
    required this.puzzle,
    required this.onDelete,
    required this.onRename,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => PuzzleDetailScreen(puzzle: puzzle)),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppTheme.cardBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white10),
        ),
        child: Row(
          children: [
            // Number badge
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppTheme.accent.withOpacity(0.12),
                shape: BoxShape.circle,
                border: Border.all(
                    color: AppTheme.accent.withOpacity(0.3)),
              ),
              child: Center(
                child: Text(
                  '${puzzle.puzzleNumber}',
                  style: const TextStyle(
                      color: AppTheme.accent,
                      fontWeight: FontWeight.bold,
                      fontSize: 15),
                ),
              ),
            ),
            const SizedBox(width: 12),
            // Title + description
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(puzzle.title,
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 14)),
                  const SizedBox(height: 3),
                  Text(puzzle.description,
                      style: const TextStyle(
                          color: Colors.white38, fontSize: 11),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            // Edit menu
            PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'rename') onRename();
                if (v == 'delete') onDelete();
              },
              color: AppTheme.surface,
              icon: const Icon(Icons.more_vert, color: Colors.white38, size: 20),
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: 'rename',
                  child: Row(children: [
                    Icon(Icons.edit, size: 16, color: Colors.white70),
                    SizedBox(width: 8),
                    Text('Rename',
                        style: TextStyle(color: Colors.white70, fontSize: 13)),
                  ]),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(children: [
                    Icon(Icons.delete_outline, size: 16, color: Colors.redAccent),
                    SizedBox(width: 8),
                    Text('Delete',
                        style:
                            TextStyle(color: Colors.redAccent, fontSize: 13)),
                  ]),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
