import 'package:flutter/material.dart';
import 'package:latihan_009_aplikasi_mobile/core/theme/theme_controller.dart';

/// Tombol AppBar aksesibel untuk beralih antara Mode Siang dan Malam.
class ThemeToggleButton extends StatelessWidget {
  const ThemeToggleButton({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController.mode,
      builder: (context, themeMode, _) {
        final isDark = themeMode == ThemeMode.dark;
        final label = isDark ? 'Mode Siang' : 'Mode Malam';
        return Semantics(
          label: 'Ubah ke $label',
          button: true,
          child: IconButton(
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              transitionBuilder: (child, animation) =>
                  RotationTransition(turns: animation, child: child),
              child: Icon(
                isDark ? Icons.light_mode : Icons.dark_mode,
                key: ValueKey(isDark),
              ),
            ),
            tooltip: label,
            onPressed: ThemeController.toggle,
          ),
        );
      },
    );
  }
}
