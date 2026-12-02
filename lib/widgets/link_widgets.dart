import 'package:flutter/material.dart';

import '../theme/screenlink_theme.dart';

class LinkButton extends StatelessWidget {
  const LinkButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.icon = Icons.arrow_forward_rounded,
  });
  final String label;
  final VoidCallback? onPressed;
  final IconData icon;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: onPressed == null ? null : LinkColors.gradient,
      borderRadius: BorderRadius.circular(20),
      boxShadow: onPressed == null
          ? null
          : [
              BoxShadow(
                color: LinkColors.blue.withValues(alpha: .2),
                blurRadius: 24,
              ),
            ],
    ),
    child: FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: Colors.transparent,
        disabledBackgroundColor: LinkColors.surface,
        foregroundColor: Colors.white,
      ),
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(label),
    ),
  );
}

class LinkCard extends StatelessWidget {
  const LinkCard({
    super.key,
    required this.child,
    this.color = LinkColors.blue,
  });
  final Widget child;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: LinkColors.surface,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: color.withValues(alpha: .35)),
    ),
    child: child,
  );
}

class LinkLogo extends StatelessWidget {
  const LinkLogo({super.key});
  @override
  Widget build(BuildContext context) => const Column(
    children: [
      Icon(Icons.connected_tv_rounded, color: Colors.cyanAccent, size: 76),
      SizedBox(height: 16),
      Text(
        'SCREENLINK',
        style: TextStyle(
          fontSize: 34,
          fontWeight: FontWeight.w900,
          letterSpacing: 2,
        ),
      ),
      Text(
        'Tu pantalla, sin límites',
        style: TextStyle(color: LinkColors.secondary, fontSize: 17),
      ),
    ],
  );
}
