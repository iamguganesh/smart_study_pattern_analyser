import 'package:flutter/material.dart';

enum TreeGrowthStage {
  none,      // 0 minutes
  seedling,  // 1-15 minutes
  young,     // 16-30 minutes
  bush,      // 31-60 minutes
  smallTree, // 61-120 minutes
  largeTree, // 121+ minutes
}

class FocusTreeWidget extends StatefulWidget {
  final int focusMinutes;
  final DateTime date;
  final bool isToday;
  final VoidCallback? onTap;

  const FocusTreeWidget({
    super.key,
    required this.focusMinutes,
    required this.date,
    this.isToday = false,
    this.onTap,
  });

  @override
  State<FocusTreeWidget> createState() => _FocusTreeWidgetState();
}

class _FocusTreeWidgetState extends State<FocusTreeWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _swayAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat(reverse: true);

    _swayAnimation = Tween<double>(begin: -0.02, end: 0.02).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  TreeGrowthStage _getGrowthStage() {
    if (widget.focusMinutes == 0) return TreeGrowthStage.none;
    if (widget.focusMinutes <= 15) return TreeGrowthStage.seedling;
    if (widget.focusMinutes <= 30) return TreeGrowthStage.young;
    if (widget.focusMinutes <= 60) return TreeGrowthStage.bush;
    if (widget.focusMinutes <= 120) return TreeGrowthStage.smallTree;
    return TreeGrowthStage.largeTree;
  }

  @override
  Widget build(BuildContext context) {
    final stage = _getGrowthStage();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        width: 80,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: widget.isToday
              ? Theme.of(context).colorScheme.primaryContainer.withOpacity(0.3)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: widget.isToday
              ? Border.all(
                  color: Theme.of(context).colorScheme.primary,
                  width: 2,
                )
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Tree visualization
            SizedBox(
              height: 100,
              width: 60,
              child: AnimatedBuilder(
                animation: _swayAnimation,
                builder: (context, child) {
                  return Transform.rotate(
                    angle: stage != TreeGrowthStage.none ? _swayAnimation.value : 0,
                    child: CustomPaint(
                      painter: TreePainter(
                        stage: stage,
                        isDark: isDark,
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            // Date label
            Text(
              '${widget.date.day}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: widget.isToday ? FontWeight.bold : FontWeight.normal,
                color: widget.isToday
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).textTheme.bodySmall?.color,
              ),
            ),
            // Focus time
            if (widget.focusMinutes > 0)
              Text(
                '${widget.focusMinutes}m',
                style: TextStyle(
                  fontSize: 10,
                  color: Colors.grey[600],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class TreePainter extends CustomPainter {
  final TreeGrowthStage stage;
  final bool isDark;

  TreePainter({required this.stage, required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final centerX = size.width / 2;
    final bottomY = size.height;

    switch (stage) {
      case TreeGrowthStage.none:
        _drawSoil(canvas, size);
        break;
      case TreeGrowthStage.seedling:
        _drawSoil(canvas, size);
        _drawSeedling(canvas, centerX, bottomY);
        break;
      case TreeGrowthStage.young:
        _drawSoil(canvas, size);
        _drawYoungPlant(canvas, centerX, bottomY);
        break;
      case TreeGrowthStage.bush:
        _drawSoil(canvas, size);
        _drawBush(canvas, centerX, bottomY);
        break;
      case TreeGrowthStage.smallTree:
        _drawSoil(canvas, size);
        _drawSmallTree(canvas, centerX, bottomY);
        break;
      case TreeGrowthStage.largeTree:
        _drawSoil(canvas, size);
        _drawLargeTree(canvas, centerX, bottomY);
        break;
    }
  }

  void _drawSoil(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = isDark ? Colors.brown[800]! : Colors.brown[300]!
      ..style = PaintingStyle.fill;

    canvas.drawRect(
      Rect.fromLTWH(0, size.height - 8, size.width, 8),
      paint,
    );
  }

  void _drawSeedling(Canvas canvas, double x, double y) {
    final stemPaint = Paint()
      ..color = Colors.green[700]!
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final leafPaint = Paint()
      ..color = Colors.green[400]!
      ..style = PaintingStyle.fill;

    // Stem
    canvas.drawLine(Offset(x, y - 8), Offset(x, y - 20), stemPaint);

    // Small leaves
    canvas.drawCircle(Offset(x - 3, y - 18), 3, leafPaint);
    canvas.drawCircle(Offset(x + 3, y - 18), 3, leafPaint);
  }

  void _drawYoungPlant(Canvas canvas, double x, double y) {
    final stemPaint = Paint()
      ..color = Colors.green[700]!
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    final leafPaint = Paint()
      ..color = Colors.green[500]!
      ..style = PaintingStyle.fill;

    // Stem
    canvas.drawLine(Offset(x, y - 8), Offset(x, y - 35), stemPaint);

    // Leaves
    for (int i = 0; i < 3; i++) {
      final yPos = y - 15 - (i * 8);
      canvas.drawCircle(Offset(x - 5, yPos), 4, leafPaint);
      canvas.drawCircle(Offset(x + 5, yPos), 4, leafPaint);
    }
  }

  void _drawBush(Canvas canvas, double x, double y) {
    final trunkPaint = Paint()
      ..color = Colors.brown[700]!
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke;

    final foliagePaint = Paint()
      ..color = Colors.green[600]!
      ..style = PaintingStyle.fill;

    // Trunk
    canvas.drawLine(Offset(x, y - 8), Offset(x, y - 25), trunkPaint);

    // Foliage (multiple circles)
    canvas.drawCircle(Offset(x, y - 35), 12, foliagePaint);
    canvas.drawCircle(Offset(x - 8, y - 30), 10, foliagePaint);
    canvas.drawCircle(Offset(x + 8, y - 30), 10, foliagePaint);
    canvas.drawCircle(Offset(x, y - 45), 10, foliagePaint);
  }

  void _drawSmallTree(Canvas canvas, double x, double y) {
    final trunkPaint = Paint()
      ..color = Colors.brown[800]!
      ..strokeWidth = 5
      ..style = PaintingStyle.stroke;

    final branchPaint = Paint()
      ..color = Colors.brown[700]!
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    final foliagePaint = Paint()
      ..color = Colors.green[700]!
      ..style = PaintingStyle.fill;

    // Trunk
    canvas.drawLine(Offset(x, y - 8), Offset(x, y - 45), trunkPaint);

    // Branches
    canvas.drawLine(Offset(x, y - 35), Offset(x - 10, y - 45), branchPaint);
    canvas.drawLine(Offset(x, y - 35), Offset(x + 10, y - 45), branchPaint);

    // Foliage
    canvas.drawCircle(Offset(x, y - 55), 15, foliagePaint);
    canvas.drawCircle(Offset(x - 12, y - 48), 12, foliagePaint);
    canvas.drawCircle(Offset(x + 12, y - 48), 12, foliagePaint);
    canvas.drawCircle(Offset(x, y - 65), 12, foliagePaint);
  }

  void _drawLargeTree(Canvas canvas, double x, double y) {
    final trunkPaint = Paint()
      ..color = Colors.brown[900]!
      ..strokeWidth = 6
      ..style = PaintingStyle.stroke;

    final branchPaint = Paint()
      ..color = Colors.brown[800]!
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke;

    final foliagePaint = Paint()
      ..color = Colors.green[800]!
      ..style = PaintingStyle.fill;

    final darkFoliagePaint = Paint()
      ..color = Colors.green[900]!
      ..style = PaintingStyle.fill;

    // Trunk
    canvas.drawLine(Offset(x, y - 8), Offset(x, y - 55), trunkPaint);

    // Branches
    canvas.drawLine(Offset(x, y - 45), Offset(x - 15, y - 55), branchPaint);
    canvas.drawLine(Offset(x, y - 45), Offset(x + 15, y - 55), branchPaint);
    canvas.drawLine(Offset(x, y - 35), Offset(x - 12, y - 45), branchPaint);
    canvas.drawLine(Offset(x, y - 35), Offset(x + 12, y - 45), branchPaint);

    // Large foliage
    canvas.drawCircle(Offset(x, y - 70), 18, darkFoliagePaint);
    canvas.drawCircle(Offset(x - 15, y - 60), 15, foliagePaint);
    canvas.drawCircle(Offset(x + 15, y - 60), 15, foliagePaint);
    canvas.drawCircle(Offset(x, y - 80), 14, foliagePaint);
    canvas.drawCircle(Offset(x - 10, y - 75), 12, darkFoliagePaint);
    canvas.drawCircle(Offset(x + 10, y - 75), 12, darkFoliagePaint);
  }

  @override
  bool shouldRepaint(TreePainter oldDelegate) {
    return oldDelegate.stage != stage || oldDelegate.isDark != isDark;
  }
}
