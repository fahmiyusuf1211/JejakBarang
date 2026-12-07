import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/services/auth_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _fields = List.generate(5, (_) => TextEditingController());
  bool _loading = false;
  String _role = 'Pemilik';

  @override
  void dispose() {
    for (final field in _fields) { field.dispose(); }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);
    final result = await AuthService.register({
      'nama': _fields[0].text.trim(),
      'email': _fields[1].text.trim(),
      'username': _fields[2].text.trim(),
      'nomor_telepon': _fields[3].text.trim(),
      'password': _fields[4].text,
      'role': _role,
    });
    if (!mounted) return;
    setState(() => _loading = false);
    if (result.success) {
      context.go('/beranda');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result.message ?? 'Pendaftaran gagal')));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Daftar Akun')),
    body: Form(key: _form, child: ListView(padding: const EdgeInsets.all(24), children: [
      const Text('Buat akun Jejak Barang', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
      const SizedBox(height: 16),
      for (var i = 0; i < 5; i++)
        Padding(padding: const EdgeInsets.only(bottom: 12), child: TextFormField(
          controller: _fields[i],
          keyboardType: i == 1 ? TextInputType.emailAddress : (i == 3 ? TextInputType.phone : TextInputType.text),
          obscureText: i == 4,
          decoration: InputDecoration(labelText: ['Nama lengkap', 'Email', 'Username', 'Nomor telepon', 'Password (min. 8 karakter)'][i]),
          validator: (value) {
            if (value == null || value.trim().isEmpty) return 'Wajib diisi';
            if (i == 1 && !value.contains('@')) return 'Email tidak valid';
            if (i == 4 && value.length < 8) return 'Password minimal 8 karakter';
            return null;
          },
        )),
      DropdownButtonFormField<String>(
        value: _role,
        decoration: const InputDecoration(labelText: 'Jenis akun'),
        items: const [
          DropdownMenuItem(value: 'Pemilik', child: Text('Pemilik barang hilang')),
          DropdownMenuItem(value: 'Penemu', child: Text('Penemu barang')),
        ],
        onChanged: _loading ? null : (value) { if (value != null) setState(() => _role = value); },
      ),
      const SizedBox(height: 12),
      FilledButton(onPressed: _loading ? null : _submit, child: Text(_loading ? 'Memproses...' : 'Daftar')),
      TextButton(onPressed: () => context.go('/login'), child: const Text('Sudah punya akun? Masuk')),
    ])),
  );
}
