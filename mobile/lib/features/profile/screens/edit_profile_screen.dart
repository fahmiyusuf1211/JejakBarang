import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/services/auth_service.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _form = GlobalKey<FormState>();
  late final List<TextEditingController> _fields;
  final _password = TextEditingController();
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    final user = AuthService.user!;
    _fields = [user.nama, user.email, user.username, user.nomorTelepon].map((value) => TextEditingController(text: value)).toList();
  }

  @override
  void dispose() {
    for (final field in _fields) { field.dispose(); }
    _password.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);
    final values = <String, String>{
      'nama': _fields[0].text.trim(), 'email': _fields[1].text.trim(),
      'username': _fields[2].text.trim(), 'nomor_telepon': _fields[3].text.trim(),
      if (_password.text.isNotEmpty) 'password': _password.text,
    };
    final result = await AuthService.updateProfile(values);
    if (!mounted) return;
    setState(() => _loading = false);
    if (result.success) {
      context.pop(true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result.message ?? 'Gagal menyimpan')));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Edit Profil')),
    body: Form(key: _form, child: ListView(padding: const EdgeInsets.all(20), children: [
      for (var i = 0; i < 4; i++) Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(controller: _fields[i], decoration: InputDecoration(labelText: ['Nama', 'Email', 'Username', 'Nomor telepon'][i]),
          validator: (value) => value == null || value.trim().isEmpty ? 'Wajib diisi' : (i == 1 && !value.contains('@') ? 'Email tidak valid' : null)),
      ),
      TextFormField(controller: _password, obscureText: true, decoration: const InputDecoration(labelText: 'Password baru (opsional)'),
        validator: (value) => value != null && value.isNotEmpty && value.length < 8 ? 'Minimal 8 karakter' : null),
      const SizedBox(height: 16),
      FilledButton(onPressed: _loading ? null : _save, child: Text(_loading ? 'Menyimpan...' : 'Simpan Perubahan')),
    ])),
  );
}
