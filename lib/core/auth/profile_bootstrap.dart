import 'package:supabase_flutter/supabase_flutter.dart';

/// Pastikan user Supabase Auth punya baris `profiles` (dibutuhkan FK like).
/// Best effort: kalau RLS menolak, biarkan; like akan memberi pesan error.
Future<void> ensureProfile(SupabaseClient client) async {
  final user = client.auth.currentUser;
  if (user == null) return;

  final email = user.email ?? '';
  final metadata = user.userMetadata ?? const {};
  final name = (metadata['name'] as String?)?.trim();
  final fallbackName = email.split('@').first;

  try {
    await client.from('profiles').insert({
      'id': user.id,
      'email': email,
      'name': name == null || name.isEmpty
          ? (fallbackName.isEmpty ? 'Pengguna AksesKu' : fallbackName)
          : name,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
  } on PostgrestException catch (error) {
    // 23505 = profil sudah ada (akun lama dari web).
    if (error.code != '23505') return;
  } catch (_) {
    // Jangan gagalkan login hanya karena profil belum bisa dibuat.
  }
}
