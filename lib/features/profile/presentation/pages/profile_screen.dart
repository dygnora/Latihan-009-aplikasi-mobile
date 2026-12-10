import 'package:flutter/material.dart';
import 'package:latihan_009_aplikasi_mobile/core/di/service_locator.dart';
import 'package:latihan_009_aplikasi_mobile/core/errors/api_exception.dart';
import 'package:latihan_009_aplikasi_mobile/core/widgets/responsive_body.dart';
import 'package:latihan_009_aplikasi_mobile/core/widgets/theme_toggle_button.dart';
import 'package:latihan_009_aplikasi_mobile/features/profile/domain/entities/user_profile.dart';

/// Halaman ubah profil (`PUT /api/me`).
/// Mengembalikan [UserProfile] terbaru lewat `Navigator.pop` jika berhasil.
class ProfileScreen extends StatefulWidget {
  final UserProfile profile;

  const ProfileScreen({super.key, required this.profile});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.profile.name);
  late final _nim = TextEditingController(text: widget.profile.nim);
  late final _prodi = TextEditingController(text: widget.profile.prodi);
  late final _angkatan = TextEditingController(
    text: widget.profile.angkatan?.toString(),
  );
  late final _phone = TextEditingController(text: widget.profile.phone);

  bool _saving = false;
  String? _error;
  Map<String, String> _serverErrors = {};

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _saving = true;
      _error = null;
      _serverErrors = {};
    });

    try {
      final updated = await ServiceLocator.instance.updateProfile(
        name: _name.text.trim(),
        nim: _nim.text.trim(),
        prodi: _prodi.text.trim(),
        angkatan: int.tryParse(_angkatan.text.trim()),
        phone: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil tersimpan')),
      );
      Navigator.pop(context, updated);
    } on ApiException catch (e) {
      setState(() {
        _error = e.message;
        _serverErrors = e.fieldErrors;
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _nim, _prodi, _angkatan, _phone]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _required(String? value) =>
      (value == null || value.trim().isEmpty) ? 'Wajib diisi' : null;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil Saya'),
        actions: const [ThemeToggleButton()],
      ),
      body: ResponsiveBody(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                widget.profile.email,
                style: TextStyle(color: colorScheme.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              if (_error != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.red.shade900.withAlpha(70)
                        : Colors.red.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isDark ? Colors.red.shade700 : Colors.red.shade200,
                    ),
                  ),
                  child: Text(
                    _error!,
                    style: TextStyle(
                      color:
                          isDark ? Colors.red.shade200 : Colors.red.shade800,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              TextFormField(
                controller: _name,
                decoration: InputDecoration(
                  labelText: 'Nama lengkap',
                  prefixIcon: const Icon(Icons.person_outline),
                  errorText: _serverErrors['name'],
                ),
                validator: _required,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nim,
                decoration: InputDecoration(
                  labelText: 'NIM',
                  prefixIcon: const Icon(Icons.badge_outlined),
                  errorText: _serverErrors['nim'],
                ),
                validator: _required,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _prodi,
                decoration: InputDecoration(
                  labelText: 'Program Studi',
                  prefixIcon: const Icon(Icons.school_outlined),
                  errorText: _serverErrors['prodi'],
                ),
                validator: _required,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _angkatan,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Angkatan (contoh: 2024)',
                  prefixIcon: const Icon(Icons.calendar_today_outlined),
                  errorText: _serverErrors['angkatan'],
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: 'No. HP',
                  prefixIcon: const Icon(Icons.phone_outlined),
                  errorText: _serverErrors['phone'],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save),
                  label: Text(_saving ? 'Menyimpan...' : 'Simpan'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
