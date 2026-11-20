import "package:material_ui/material_ui.dart";
import "../widgets/left_drawer.dart";

class Login extends StatelessWidget {
  const Login({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Login"),
      ),
      drawer: const LeftDrawer(),
      body: const Center(
        child: Text("Welcome to the Login Page!"),
      ),
    );
  }
}