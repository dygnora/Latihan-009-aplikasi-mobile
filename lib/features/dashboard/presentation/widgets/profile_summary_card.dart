import 'package:flutter/material.dart';
import 'package:latihan_009_aplikasi_mobile/features/profile/domain/entities/user_profile.dart';

/// Kartu ringkasan informasi akademik mahasiswa dengan aksi ubah profil.
class ProfileSummaryCard extends StatelessWidget {
  final UserProfile profile;
  final VoidCallback onEditProfile;

  const ProfileSummaryCard({
    super.key,
    required this.profile,
    required this.onEditProfile,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          _ProfileInfoRow(
            icon: Icons.badge_rounded,
            label: 'NIM',
            value: profile.nim,
          ),
          _ProfileInfoRow(
            icon: Icons.school_rounded,
            label: 'Program Studi',
            value: profile.prodi,
          ),
          _ProfileInfoRow(
            icon: Icons.calendar_today_rounded,
            label: 'Angkatan',
            value: profile.angkatan?.toString(),
          ),
          _ProfileInfoRow(
            icon: Icons.phone_rounded,
            label: 'No. HP',
            value: profile.phone,
          ),
          _ProfileInfoRow(
            icon: Icons.verified_user_rounded,
            label: 'Role',
            value: profile.role,
          ),
          const Divider(height: 1),
          ListTile(
            leading: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.amber.shade900.withAlpha(90)
                    : Colors.amber.shade100,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.edit_rounded, color: colorScheme.primary, size: 18),
            ),
            title: const Text(
              'Ubah profil',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: onEditProfile,
          ),
        ],
      ),
    );
  }
}

class _ProfileInfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? value;

  const _ProfileInfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return ListTile(
      dense: true,
      leading: Icon(icon, size: 18, color: colorScheme.primary),
      title: Text(
        label,
        style: TextStyle(color: colorScheme.onSurfaceVariant),
      ),
      trailing: Text(
        (value != null && value!.isNotEmpty) ? value! : '-',
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
      ),
    );
  }
}
