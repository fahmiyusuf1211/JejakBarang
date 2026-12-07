/// Model data Pengguna (sesuai tabel `pengguna` di database)
class UserModel {
  final int id;
  final String nama;
  final String email;
  final String nomorTelepon;
  final String username;
  final String role; // 'Petugas' | 'Pemilik' | 'Penemu'

  const UserModel({
    required this.id,
    required this.nama,
    required this.email,
    required this.nomorTelepon,
    required this.username,
    required this.role,
  });

  bool get isPetugas => role == 'Petugas';

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id_pengguna'] as int,
      nama: json['nama'] as String,
      email: json['email'] as String,
      nomorTelepon: json['nomor_telepon'] as String,
      username: json['username'] as String,
      role: json['role'] as String,
    );
  }

  Map<String, dynamic> toJson() => {
        'id_pengguna': id,
        'nama': nama,
        'email': email,
        'nomor_telepon': nomorTelepon,
        'username': username,
        'role': role,
      };
}
