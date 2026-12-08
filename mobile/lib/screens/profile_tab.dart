import "package:material_ui/material_ui.dart";

import "../utils/api.dart";
import "../widgets/market_theme.dart";
import "login.dart";
import "profile.dart";

/// Isi tab Profil: form masuk untuk tamu (dengan tautan ke daftar),
/// halaman profil untuk pengguna yang sudah masuk. Berganti otomatis
/// setiap kali pengguna masuk atau keluar.
class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  /// Null selama status login belum diketahui.
  bool? _loggedIn;

  @override
  void initState() {
    super.initState();
    _check();
    Api.authChanges.addListener(_check);
  }

  @override
  void dispose() {
    Api.authChanges.removeListener(_check);
    super.dispose();
  }

  Future<void> _check() async {
    final loggedIn = await Api.isLoggedIn();
    if (mounted) setState(() => _loggedIn = loggedIn);
  }

  @override
  Widget build(BuildContext context) {
    return switch (_loggedIn) {
      null => const MarketPage(
        child: Scaffold(body: Center(child: CircularProgressIndicator())),
      ),
      // Key berganti setiap login baru supaya profil akun lain tidak tersisa.
      true => ProfilePage(key: ValueKey(Api.authChanges.value)),
      false => const Login(),
    };
  }
}
