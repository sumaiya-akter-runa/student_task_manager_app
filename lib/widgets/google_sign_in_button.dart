import 'package:flutter/material.dart';

/// Outlined "Sign in with Google" button.
///
/// Uses the official Google "G" logo in a small clipped circle so we don't
/// need to ship any extra image assets. The button itself shows a small
/// [CircularProgressIndicator] when [isLoading] is true so the user always
/// gets visual feedback during the (potentially slow) native flow.
class GoogleSignInButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final bool isLoading;
  final String label;

  const GoogleSignInButton({
    super.key,
    required this.onPressed,
    this.isLoading = false,
    this.label = 'Continue with Google',
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: OutlinedButton(
        onPressed: isLoading ? null : onPressed,
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: Colors.grey.shade300, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          backgroundColor: Colors.white,
          foregroundColor: Colors.black87,
        ),
        child: isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _GoogleLogo(size: 22),
                  const SizedBox(width: 12),
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Minimal, dependency-free Google "G" logo drawn with [CustomPainter] so
/// we don't need any extra image asset.
class _GoogleLogo extends StatelessWidget {
  final double size;
  const _GoogleLogo({required this.size});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _GoogleLogoPainter()),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Offset.zero & size;
    final r = rect.shortestSide / 2;

    final blue = const Color(0xFF4285F4);
    final red = const Color(0xFFEA4335);
    final yellow = const Color(0xFFFBBC05);
    final green = const Color(0xFF34A853);

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.12
      ..strokeCap = StrokeCap.butt;

    // The four Google arcs, drawn as outlined strokes around a center.
    final center = rect.center;
    final radius = r - w * 0.06;

    final blueArc = Path()
      ..addArc(Rect.fromCircle(center: center, radius: radius), -1.6, 1.4);
    final greenArc = Path()
      ..addArc(Rect.fromCircle(center: center, radius: radius), -0.2, 1.4);
    final yellowArc = Path()
      ..addArc(Rect.fromCircle(center: center, radius: radius), 1.2, 1.4);
    final redArc = Path()
      ..addArc(Rect.fromCircle(center: center, radius: radius), 2.6, 1.4);

    canvas.drawPath(blueArc, stroke..color = blue);
    canvas.drawPath(greenArc, stroke..color = green);
    canvas.drawPath(yellowArc, stroke..color = yellow);
    canvas.drawPath(redArc, stroke..color = red);

    // The horizontal "bar" of the G.
    final barPaint = Paint()..color = blue;
    canvas.drawRect(
      Rect.fromLTWH(center.dx, center.dy - h * 0.06, r + w * 0.02, h * 0.12),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
