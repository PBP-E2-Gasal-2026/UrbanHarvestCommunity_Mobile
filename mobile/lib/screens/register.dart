import "package:material_ui/material_ui.dart";

import "../utils/api.dart";
import "../widgets/auth_layout.dart";
import "login.dart";

class Register extends StatefulWidget  {
  const Register({super.key});

  @override
  State<Register> createState() => _RegisterState();
}

class _RegisterState extends State<Register> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _passwordConfirmController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _passwordConfirmController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      await Api.post("/auth/api/register/", {
        "username": _usernameController.text.trim(),
        "email": _emailController.text.trim(),
        "password": _passwordController.text,
        "password_confirm": _passwordConfirmController.text,
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Akun berhasil dibuat. Silakan masuk.")),
      );
      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const Login()),
        );
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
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
          title: "Buat akun baru",
          subtitle: "Satu akun untuk aplikasi dan situs web.",
          fields: [
            TextFormField(
              controller: _usernameController,
              maxLength: 100,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newUsername],
              decoration: const InputDecoration(
                labelText: "Username",
                prefixIcon: Icon(Icons.person_outline_rounded),
                counterText: "",
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return "Username tidak boleh kosong.";
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(labelText: "Email", prefixIcon: Icon(Icons.mail_outline_rounded)),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return "Email tidak boleh kosong.";
                }
                if (!value.contains("@") || !value.contains(".")) {
                  return "Format email tidak valid.";
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            PasswordField(
              controller: _passwordController,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newPassword],
              helperText: "Minimal 8 karakter dengan satu simbol, misalnya ! @ # _",
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return "Password tidak boleh kosong.";
                }
                if (value.length < 8) {
                  return "Password minimal 8 karakter.";
                }
                if (!RegExp(r"[^A-Za-z0-9]").hasMatch(value)) {
                  return "Password harus mengandung minimal satu simbol.";
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            PasswordField(
              controller: _passwordConfirmController,
              label: "Konfirmasi password",
              onFieldSubmitted: (_) {
                if (!_isLoading) _register();
              },
              validator: (value) {
                if (value != _passwordController.text) {
                  return "Konfirmasi password tidak cocok.";
                }
                return null;
              },
            ),
            const SizedBox(height: 24),
            AuthSubmitButton(label: "Daftar", loading: _isLoading, onPressed: _register),
          ],
          footer: AuthSwitchLink(
            question: "Sudah punya akun?",
            action: "Masuk",
            onPressed: () {
              if (Navigator.canPop(context)) {
                Navigator.pop(context);
              } else {
                Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const Login()));
              }
            },
          ),
        ),
      ),
    );
  }
}
