import 'package:flutter/material.dart';
import '../services/profile_photo.dart';
import '../theme/app_theme.dart';

/// The user's photo, or a circle with their first letter.
class UserAvatar extends StatelessWidget {
  final double size;
  final String name;

  /// Translucent white circle, for use on the green header.
  final bool glass;

  const UserAvatar({
    super.key,
    required this.size,
    required this.name,
    this.glass = false,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ProfilePhoto.instance,
      builder: (context, _) {
        final file = ProfilePhoto.instance.file;
        if (file != null) {
          return ClipOval(
            child: Image.file(
              file,
              key: ValueKey(file.path),
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stack) => _initial(),
            ),
          );
        }
        return _initial();
      },
    );
  }

  Widget _initial() {
    final letter = name.isEmpty ? '?' : name[0].toUpperCase();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: glass ? Colors.white.withValues(alpha: 0.2) : null,
        gradient: glass
            ? null
            : const LinearGradient(
          colors: [AppColors.primaryDark, AppColors.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Text(letter,
          style: TextStyle(
              color: Colors.white,
              fontSize: size * 0.42,
              fontWeight: FontWeight.w800)),
    );
  }
}
