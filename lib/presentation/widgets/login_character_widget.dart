import 'package:flutter/material.dart';

enum CharacterState {
  wave,       // Idle - waving hi
  thumbsUp,   // Email field focused
  thumbsDown, // Error state
  coverEyes,  // Password field focused
}

class LoginCharacterWidget extends StatefulWidget {
  final CharacterState state;
  final bool showClosedEyes;

  const LoginCharacterWidget({
    super.key,
    required this.state,
    this.showClosedEyes = false,
  });

  @override
  State<LoginCharacterWidget> createState() => _LoginCharacterWidgetState();
}

class _LoginCharacterWidgetState extends State<LoginCharacterWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _waveAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    )..repeat(reverse: true);

    _waveAnimation = Tween<double>(begin: -0.3, end: 0.3).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 200,
      width: 200,
      child: AnimatedBuilder(
        animation: _waveAnimation,
        builder: (context, child) {
          return CustomPaint(
            painter: CharacterPainter(
              state: widget.state,
              waveAngle: widget.state == CharacterState.wave ? _waveAnimation.value : 0,
              isDark: Theme.of(context).brightness == Brightness.dark,
              showClosedEyes: widget.showClosedEyes,
            ),
          );
        },
      ),
    );
  }
}

class CharacterPainter extends CustomPainter {
  final CharacterState state;
  final double waveAngle;
  final bool isDark;
  final bool showClosedEyes;

  CharacterPainter({
    required this.state,
    required this.waveAngle,
    required this.isDark,
    required this.showClosedEyes,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final centerX = size.width / 2;
    final centerY = size.height / 2;

    // Colors
    final skinColor = Color(0xFFFFDBB5); // Peach skin tone
    final hairColor = Color(0xFF4A3728); // Brown hair
    final shirtColor = isDark ? Colors.blue[700]! : Colors.blue[500]!;
    final pantsColor = isDark ? Colors.grey[800]! : Colors.grey[700]!;
    final outlineColor = isDark ? Colors.white70 : Colors.black87;
    
    final outlinePaint = Paint()
      ..color = outlineColor
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // Head position
    final headRadius = 28.0;
    final headCenter = Offset(centerX, centerY - 45);

    // Draw body parts in order (back to front)
    
    // Legs
    _drawLegs(canvas, centerX, centerY, pantsColor, outlinePaint);
    
    // Body/Torso
    _drawTorso(canvas, centerX, centerY, shirtColor, outlinePaint);
    
    // Arms based on state
    switch (state) {
      case CharacterState.wave:
        _drawWaveArms(canvas, centerX, centerY, shirtColor, skinColor, outlinePaint);
        break;
      case CharacterState.thumbsUp:
        _drawThumbsUpArms(canvas, centerX, centerY, shirtColor, skinColor, outlinePaint);
        break;
      case CharacterState.thumbsDown:
        _drawThumbsDownArms(canvas, centerX, centerY, shirtColor, skinColor, outlinePaint);
        break;
      case CharacterState.coverEyes:
        _drawCoverEyesArms(canvas, centerX, centerY, headCenter, shirtColor, skinColor, outlinePaint);
        break;
    }
    
    // Neck
    final neckPaint = Paint()..color = skinColor;
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(centerX, centerY - 18),
        width: 12,
        height: 8,
      ),
      neckPaint,
    );
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(centerX, centerY - 18),
        width: 12,
        height: 8,
      ),
      outlinePaint,
    );
    
    // Head
    canvas.drawCircle(headCenter, headRadius, Paint()..color = skinColor);
    canvas.drawCircle(headCenter, headRadius, outlinePaint);

    // Hair
    _drawHair(canvas, headCenter, headRadius, hairColor, outlinePaint);

    // Face
    _drawFace(canvas, headCenter, showClosedEyes);
  }

  void _drawHair(Canvas canvas, Offset headCenter, double headRadius, Color hairColor, Paint outlinePaint) {
    final hairPaint = Paint()..color = hairColor;
    
    // Hair as semicircle on top of head
    final hairPath = Path();
    hairPath.addArc(
      Rect.fromCircle(center: headCenter, radius: headRadius),
      -3.14, // Start from left
      3.14,  // Sweep to right (top half)
    );
    hairPath.close();
    
    canvas.drawPath(hairPath, hairPaint);
    canvas.drawPath(hairPath, outlinePaint);
    
    // Hair strands for detail
    final strandPaint = Paint()
      ..color = hairColor.withOpacity(0.7)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    
    canvas.drawLine(
      Offset(headCenter.dx - 10, headCenter.dy - headRadius + 5),
      Offset(headCenter.dx - 8, headCenter.dy - headRadius - 2),
      strandPaint,
    );
    canvas.drawLine(
      Offset(headCenter.dx, headCenter.dy - headRadius + 3),
      Offset(headCenter.dx, headCenter.dy - headRadius - 3),
      strandPaint,
    );
    canvas.drawLine(
      Offset(headCenter.dx + 10, headCenter.dy - headRadius + 5),
      Offset(headCenter.dx + 8, headCenter.dy - headRadius - 2),
      strandPaint,
    );
  }

  void _drawFace(Canvas canvas, Offset headCenter, bool showClosedEyes) {
    if (showClosedEyes) {
      // Draw closed eyes (curved lines)
      final closedEyePaint = Paint()
        ..color = Colors.black
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      
      // Left closed eye
      final leftEyePath = Path();
      leftEyePath.moveTo(headCenter.dx - 14, headCenter.dy - 5);
      leftEyePath.quadraticBezierTo(
        headCenter.dx - 10,
        headCenter.dy - 3,
        headCenter.dx - 6,
        headCenter.dy - 5,
      );
      canvas.drawPath(leftEyePath, closedEyePaint);
      
      // Right closed eye
      final rightEyePath = Path();
      rightEyePath.moveTo(headCenter.dx + 6, headCenter.dy - 5);
      rightEyePath.quadraticBezierTo(
        headCenter.dx + 10,
        headCenter.dy - 3,
        headCenter.dx + 14,
        headCenter.dy - 5,
      );
      canvas.drawPath(rightEyePath, closedEyePaint);
    } else {
      // Draw open eyes
      final eyePaint = Paint()
        ..color = Colors.black
        ..style = PaintingStyle.fill;

      // Eyes
      canvas.drawCircle(
        Offset(headCenter.dx - 10, headCenter.dy - 5),
        4,
        eyePaint,
      );
      canvas.drawCircle(
        Offset(headCenter.dx + 10, headCenter.dy - 5),
        4,
        eyePaint,
      );

      // Eye highlights
      final highlightPaint = Paint()..color = Colors.white;
      canvas.drawCircle(
        Offset(headCenter.dx - 9, headCenter.dy - 6),
        1.5,
        highlightPaint,
      );
      canvas.drawCircle(
        Offset(headCenter.dx + 11, headCenter.dy - 6),
        1.5,
        highlightPaint,
      );
    }

    // Smile
    final smilePaint = Paint()
      ..color = Colors.black
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    
    final smilePath = Path();
    smilePath.moveTo(headCenter.dx - 12, headCenter.dy + 8);
    smilePath.quadraticBezierTo(
      headCenter.dx,
      headCenter.dy + 16,
      headCenter.dx + 12,
      headCenter.dy + 8,
    );
    canvas.drawPath(smilePath, smilePaint);
  }

  void _drawTorso(Canvas canvas, double centerX, double centerY, Color shirtColor, Paint outlinePaint) {
    // Torso as rounded rectangle
    final torsoRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(centerX, centerY + 5),
        width: 50,
        height: 45,
      ),
      Radius.circular(8),
    );
    
    canvas.drawRRect(torsoRect, Paint()..color = shirtColor);
    canvas.drawRRect(torsoRect, outlinePaint);
  }

  void _drawLegs(Canvas canvas, double centerX, double centerY, Color pantsColor, Paint outlinePaint) {
    final legPaint = Paint()..color = pantsColor;
    
    // Left leg
    final leftLeg = RRect.fromRectAndRadius(
      Rect.fromLTWH(centerX - 20, centerY + 25, 15, 35),
      Radius.circular(5),
    );
    canvas.drawRRect(leftLeg, legPaint);
    canvas.drawRRect(leftLeg, outlinePaint);
    
    // Right leg
    final rightLeg = RRect.fromRectAndRadius(
      Rect.fromLTWH(centerX + 5, centerY + 25, 15, 35),
      Radius.circular(5),
    );
    canvas.drawRRect(rightLeg, legPaint);
    canvas.drawRRect(rightLeg, outlinePaint);
    
    // Shoes
    final shoePaint = Paint()..color = Colors.brown[700]!;
    
    // Left shoe
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(centerX - 12, centerY + 65),
        width: 18,
        height: 8,
      ),
      shoePaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(centerX - 12, centerY + 65),
        width: 18,
        height: 8,
      ),
      outlinePaint,
    );
    
    // Right shoe
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(centerX + 12, centerY + 65),
        width: 18,
        height: 8,
      ),
      shoePaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(centerX + 12, centerY + 65),
        width: 18,
        height: 8,
      ),
      outlinePaint,
    );
  }

  void _drawWaveArms(Canvas canvas, double centerX, double centerY, Color shirtColor, Color skinColor, Paint outlinePaint) {
    // Left arm (down)
    final leftArmPath = Path();
    leftArmPath.moveTo(centerX - 20, centerY - 5);
    leftArmPath.lineTo(centerX - 35, centerY + 15);
    
    canvas.drawPath(
      leftArmPath,
      Paint()
        ..color = shirtColor
        ..strokeWidth = 12
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(leftArmPath, outlinePaint);
    
    // Left hand
    canvas.drawCircle(
      Offset(centerX - 35, centerY + 15),
      7,
      Paint()..color = skinColor,
    );
    canvas.drawCircle(
      Offset(centerX - 35, centerY + 15),
      7,
      outlinePaint,
    );

    // Right arm (waving)
    final waveX = centerX + 35 + (waveAngle * 8);
    final waveY = centerY - 25 + (waveAngle * 6);
    
    final rightArmPath = Path();
    rightArmPath.moveTo(centerX + 20, centerY - 5);
    rightArmPath.lineTo(waveX, waveY);
    
    canvas.drawPath(
      rightArmPath,
      Paint()
        ..color = shirtColor
        ..strokeWidth = 12
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(rightArmPath, outlinePaint);
    
    // Waving hand
    canvas.drawCircle(
      Offset(waveX, waveY),
      7,
      Paint()..color = skinColor,
    );
    canvas.drawCircle(
      Offset(waveX, waveY),
      7,
      outlinePaint,
    );
  }

  void _drawThumbsUpArms(Canvas canvas, double centerX, double centerY, Color shirtColor, Color skinColor, Paint outlinePaint) {
    // Left arm (down)
    final leftArmPath = Path();
    leftArmPath.moveTo(centerX - 20, centerY - 5);
    leftArmPath.lineTo(centerX - 35, centerY + 15);
    
    canvas.drawPath(
      leftArmPath,
      Paint()
        ..color = shirtColor
        ..strokeWidth = 12
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(leftArmPath, outlinePaint);
    
    // Left hand
    canvas.drawCircle(
      Offset(centerX - 35, centerY + 15),
      7,
      Paint()..color = skinColor,
    );
    canvas.drawCircle(
      Offset(centerX - 35, centerY + 15),
      7,
      outlinePaint,
    );

    // Right arm (extended for thumbs up) - IMPROVED POSITION
    final thumbsUpArmX = centerX + 45;
    final thumbsUpArmY = centerY - 10;
    
    final rightArmPath = Path();
    rightArmPath.moveTo(centerX + 20, centerY - 5);
    rightArmPath.lineTo(thumbsUpArmX, thumbsUpArmY);
    
    canvas.drawPath(
      rightArmPath,
      Paint()
        ..color = shirtColor
        ..strokeWidth = 12
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(rightArmPath, outlinePaint);
    
    // IMPROVED THUMBS UP HAND
    final thumbCenter = Offset(thumbsUpArmX, thumbsUpArmY);
    
    // Fist (vertical oval)
    final fistRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: thumbCenter,
        width: 12,
        height: 18,
      ),
      Radius.circular(6),
    );
    
    canvas.drawRRect(fistRect, Paint()..color = skinColor);
    canvas.drawRRect(fistRect, outlinePaint);
    
    // THUMB - pointing UP clearly
    final thumbPath = Path();
    thumbPath.moveTo(thumbCenter.dx - 6, thumbCenter.dy - 5);
    thumbPath.lineTo(thumbCenter.dx - 6, thumbCenter.dy - 18);
    thumbPath.arcToPoint(
      Offset(thumbCenter.dx + 2, thumbCenter.dy - 18),
      radius: Radius.circular(4),
    );
    thumbPath.lineTo(thumbCenter.dx + 2, thumbCenter.dy - 5);
    thumbPath.close();
    
    canvas.drawPath(thumbPath, Paint()..color = skinColor);
    canvas.drawPath(
      thumbPath,
      Paint()
        ..color = outlinePaint.color
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke,
    );
    
    // Thumb nail for detail
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(thumbCenter.dx - 2, thumbCenter.dy - 15),
        width: 4,
        height: 3,
      ),
      Paint()..color = Colors.pink[100]!,
    );
  }

  void _drawThumbsDownArms(Canvas canvas, double centerX, double centerY, Color shirtColor, Color skinColor, Paint outlinePaint) {
    // Left arm (down)
    final leftArmPath = Path();
    leftArmPath.moveTo(centerX - 20, centerY - 5);
    leftArmPath.lineTo(centerX - 35, centerY + 15);
    
    canvas.drawPath(
      leftArmPath,
      Paint()
        ..color = shirtColor
        ..strokeWidth = 12
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(leftArmPath, outlinePaint);
    
    // Left hand
    canvas.drawCircle(
      Offset(centerX - 35, centerY + 15),
      7,
      Paint()..color = skinColor,
    );
    canvas.drawCircle(
      Offset(centerX - 35, centerY + 15),
      7,
      outlinePaint,
    );

    // Right arm (extended for thumbs down)
    final thumbsDownArmX = centerX + 45;
    final thumbsDownArmY = centerY + 10;
    
    final rightArmPath = Path();
    rightArmPath.moveTo(centerX + 20, centerY - 5);
    rightArmPath.lineTo(thumbsDownArmX, thumbsDownArmY);
    
    canvas.drawPath(
      rightArmPath,
      Paint()
        ..color = shirtColor
        ..strokeWidth = 12
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(rightArmPath, outlinePaint);
    
    // THUMBS DOWN HAND
    final thumbCenter = Offset(thumbsDownArmX, thumbsDownArmY);
    
    // Fist (vertical oval)
    final fistRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: thumbCenter,
        width: 12,
        height: 18,
      ),
      Radius.circular(6),
    );
    
    canvas.drawRRect(fistRect, Paint()..color = skinColor);
    canvas.drawRRect(fistRect, outlinePaint);
    
    // THUMB - pointing DOWN clearly
    final thumbPath = Path();
    thumbPath.moveTo(thumbCenter.dx - 6, thumbCenter.dy + 5);
    thumbPath.lineTo(thumbCenter.dx - 6, thumbCenter.dy + 18);
    thumbPath.arcToPoint(
      Offset(thumbCenter.dx + 2, thumbCenter.dy + 18),
      radius: Radius.circular(4),
    );
    thumbPath.lineTo(thumbCenter.dx + 2, thumbCenter.dy + 5);
    thumbPath.close();
    
    canvas.drawPath(thumbPath, Paint()..color = skinColor);
    canvas.drawPath(
      thumbPath,
      Paint()
        ..color = outlinePaint.color
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke,
    );
    
    // Thumb nail for detail
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(thumbCenter.dx - 2, thumbCenter.dy + 15),
        width: 4,
        height: 3,
      ),
      Paint()..color = Colors.pink[100]!,
    );
  }

  void _drawCoverEyesArms(Canvas canvas, double centerX, double centerY, Offset headCenter, Color shirtColor, Color skinColor, Paint outlinePaint) {
    // Left arm to left eye
    final leftArmPath = Path();
    leftArmPath.moveTo(centerX - 20, centerY - 5);
    leftArmPath.lineTo(headCenter.dx - 18, headCenter.dy - 5);
    
    canvas.drawPath(
      leftArmPath,
      Paint()
        ..color = shirtColor
        ..strokeWidth = 12
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(leftArmPath, outlinePaint);

    // Right arm to right eye
    final rightArmPath = Path();
    rightArmPath.moveTo(centerX + 20, centerY - 5);
    rightArmPath.lineTo(headCenter.dx + 18, headCenter.dy - 5);
    
    canvas.drawPath(
      rightArmPath,
      Paint()
        ..color = shirtColor
        ..strokeWidth = 12
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(rightArmPath, outlinePaint);

    // Hands covering eyes
    final handPaint = Paint()..color = skinColor;
    
    // Left hand (palm)
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(headCenter.dx - 18, headCenter.dy - 5),
        width: 16,
        height: 20,
      ),
      handPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(headCenter.dx - 18, headCenter.dy - 5),
        width: 16,
        height: 20,
      ),
      outlinePaint,
    );

    // Right hand (palm)
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(headCenter.dx + 18, headCenter.dy - 5),
        width: 16,
        height: 20,
      ),
      handPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(headCenter.dx + 18, headCenter.dy - 5),
        width: 16,
        height: 20,
      ),
      outlinePaint,
    );
  }

  @override
  bool shouldRepaint(CharacterPainter oldDelegate) {
    return oldDelegate.state != state ||
        oldDelegate.waveAngle != waveAngle ||
        oldDelegate.isDark != isDark ||
        oldDelegate.showClosedEyes != showClosedEyes;
  }
}
