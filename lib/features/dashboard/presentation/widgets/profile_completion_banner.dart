import 'package:flutter/material.dart';

/// Banner pengingat bernuansa amber jika NIM / Program Studi belum diisi.
class ProfileCompletionBanner extends StatelessWidget {
  final VoidCallback onTap;

  const ProfileCompletionBanner({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Card(
      color: isDark
          ? Colors.amber.shade900.withAlpha(80)
          : Colors.amber.shade50,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isDark ? Colors.amber.shade700 : Colors.amber.shade300,
        ),
      ),
      child: ListTile(
        leading: Icon(
          Icons.info_outline,
          color: isDark ? Colors.amber.shade300 : Colors.amber.shade800,
        ),
        title: const Text(
          'Lengkapi profil Anda',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: const Text('NIM dan Program Studi belum diisi'),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
