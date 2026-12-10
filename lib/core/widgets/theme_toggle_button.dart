import 'package:flutter/material.dart';
import 'package:latihan_009_aplikasi_mobile/core/theme/theme_controller.dart';
import 'package:latihan_009_aplikasi_mobile/core/widgets/app_header_bar.dart';

/// Tombol AppBar aksesibel berbentuk pill untuk beralih antara Mode Siang dan Malam.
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
          child: AppBarActionButton(
            tooltip: label,
            onPressed: ThemeController.toggle,
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.72, end: 1.0).animate(animation),
                  child: child,
                ),
              ),
              child: Icon(
                isDark ? Icons.light_mode : Icons.dark_mode,
                key: ValueKey<bool>(isDark),
                size: 20,
              ),
            ),
          ),
        );
      },
    );
  }
}
