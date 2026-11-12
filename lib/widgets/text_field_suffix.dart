import 'package:flutter/material.dart';

import '../res/app_color.dart';

class TextFieldSuffix extends StatelessWidget {
  const TextFieldSuffix({super.key, required this.icon});

  final Widget icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: Container(
        height: 40,
        width: 40,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: darkBackgroundColor,
          boxShadow: [
            for (final offset in const [
              Offset(1, 0),
              Offset(0, 1),
              Offset(-1, 0),
              Offset(0, -1),
            ])
              BoxShadow(
                color: Colors.pinkAccent.withValues(alpha: .2),
                offset: offset,
              ),
          ],
        ),
        child: icon,
      ),
    );
  }
}
