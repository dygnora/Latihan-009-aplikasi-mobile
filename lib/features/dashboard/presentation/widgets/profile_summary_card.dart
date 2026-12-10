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
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          _ProfileInfoRow(label: 'NIM', value: profile.nim),
          _ProfileInfoRow(label: 'Program Studi', value: profile.prodi),
          _ProfileInfoRow(
            label: 'Angkatan',
            value: profile.angkatan?.toString(),
          ),
          _ProfileInfoRow(label: 'No. HP', value: profile.phone),
          _ProfileInfoRow(label: 'Role', value: profile.role),
          const Divider(height: 1),
          ListTile(
            leading: Icon(Icons.edit_outlined, color: colorScheme.primary),
            title: const Text('Ubah profil'),
            trailing: const Icon(Icons.chevron_right),
            onTap: onEditProfile,
          ),
        ],
      ),
    );
  }
}

class _ProfileInfoRow extends StatelessWidget {
  final String label;
  final String? value;

  const _ProfileInfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return ListTile(
      dense: true,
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
