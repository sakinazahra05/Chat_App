import 'package:flutter/material.dart';

/// Generates a consistent colored avatar with the user's initial —
/// avoids needing Firebase Storage for profile photos.
class UserAvatar extends StatelessWidget {
  final String name;
  final double radius;
  final bool showOnlineDot;
  final bool isOnline;

  const UserAvatar({
    super.key,
    required this.name,
    this.radius = 24,
    this.showOnlineDot = false,
    this.isOnline = false,
  });

  Color _colorFromName(String name) {
    final colors = [
      Colors.teal,
      Colors.indigo,
      Colors.deepOrange,
      Colors.purple,
      Colors.blueGrey,
      Colors.pink,
      Colors.brown,
    ];
    final code = name.isEmpty ? 0 : name.codeUnitAt(0);
    return colors[code % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';
    return Stack(
      children: [
        CircleAvatar(
          radius: radius,
          backgroundColor: _colorFromName(name),
          child: Text(
            initial,
            style: TextStyle(
              color: Colors.white,
              fontSize: radius * 0.8,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (showOnlineDot && isOnline)
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: radius * 0.4,
              height: radius * 0.4,
              decoration: BoxDecoration(
                color: Colors.green,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
            ),
          ),
      ],
    );
  }
}