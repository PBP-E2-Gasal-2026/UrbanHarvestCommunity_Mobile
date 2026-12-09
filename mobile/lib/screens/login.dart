import "package:material_ui/material_ui.dart";

import "../utils/api.dart";
import "../widgets/auth_layout.dart";
import "register.dart";

class Login extends StatefulWidget {
  const Login({super.key});

  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    // Cek form
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      final response = await Api.post("/auth/api/login/", {
        "username": _usernameController.text.trim(),
        "password": _passwordController.text,
      });

      await Api.saveToken(response["token"]);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Selamat datang, ${_usernameController.text.trim()}!"),
        ),
      );

      // Dibuka dari halaman lain: kembali ke sana. Di tab Profil, tab
      // otomatis berganti ke halaman profil lewat Api.authChanges.
      if (Navigator.canPop(context)) Navigator.pop(context, true);
    } on ApiException catch (e) {
      final message = e.status == 400
          ? "Username atau password tidak valid."
          : e.message;
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Tidak dapat terhubung ke server.")),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: AutofillGroup(
        child: AuthLayout(
          title: "Masuk ke Urban Harvest",
          subtitle: "Gunakan akun yang sama dengan situs web.",
          fields: [
            TextFormField(
              controller: _usernameController,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.username],
              decoration: const InputDecoration(labelText: "Username", prefixIcon: Icon(Icons.person_outline_rounded)),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return "Username tidak boleh kosong.";
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            PasswordField(
              controller: _passwordController,
              autofillHints: const [AutofillHints.password],
              onFieldSubmitted: (_) {
                if (!_isLoading) _login();
              },
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return "Password tidak boleh kosong.";
                }
                return null;
              },
            ),
            const SizedBox(height: 24),
            AuthSubmitButton(label: "Masuk", loading: _isLoading, onPressed: _login),
          ],
          footer: AuthSwitchLink(
            question: "Belum punya akun?",
            action: "Daftar",
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const Register())),
          ),
        ),
      ),
    );
  }
}
