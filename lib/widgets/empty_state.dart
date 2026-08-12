import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

/// Friendly placeholder shown when a list has no items
/// (e.g. no tasks yet, or no results match the current search/filter).
///
/// Bonus feature: Lottie Animation - pass [useLottie] true to show an
/// animated illustration instead of a static icon (falls back to the
/// icon automatically if the animation fails to load, e.g. offline).
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool useLottie;

  const EmptyState({
    super.key,
    this.icon = Icons.inbox_outlined,
    required this.title,
    required this.subtitle,
    this.useLottie = false,
  });

  static const String _lottieAsset = 'assets/lottie/empty_tasks.json';

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (useLottie)
              SizedBox(
                height: 160,
                width: 160,
                child: Lottie.asset(
                  _lottieAsset,
                  repeat: true,
                  errorBuilder: (context, error, stackTrace) =>
                      Icon(icon, size: 80, color: Colors.grey.shade400),
                ),
              )
            else
              Icon(icon, size: 80, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
