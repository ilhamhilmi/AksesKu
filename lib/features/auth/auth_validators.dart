/// Validator form autentikasi. Pesannya bahasa Indonesia karena dipakai
/// langsung oleh pengguna.
final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
final _usernamePattern = RegExp(r'^[a-z0-9_]+(\.[a-z0-9_]+)*$');

String? validateEmail(String? value) {
  final email = value?.trim() ?? '';
  if (email.isEmpty) return 'Masukkan email.';
  if (!_emailPattern.hasMatch(email)) return 'Format email tidak valid.';
  return null;
}

String? validatePassword(String? value) {
  if (value == null || value.isEmpty) return 'Masukkan kata sandi.';
  if (value.length < 8) return 'Kata sandi minimal 8 karakter.';
  return null;
}

String? validateName(String? value) {
  final name = value?.trim() ?? '';
  if (name.isEmpty) return 'Masukkan nama lengkap.';
  if (name.length < 2) return 'Nama lengkap minimal 2 karakter.';
  return null;
}

String? validateUsername(String? value) {
  final username = value?.trim() ?? '';
  if (username.isEmpty) return 'Masukkan username.';
  if (username.length < 3 ||
      username.length > 30 ||
      !_usernamePattern.hasMatch(username)) {
    return 'Gunakan 3–30 huruf kecil, angka, atau _. Titik hanya boleh di antara karakter tersebut.';
  }
  return null;
}
