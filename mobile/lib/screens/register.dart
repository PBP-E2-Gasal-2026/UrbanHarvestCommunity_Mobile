import "package:material_ui/material_ui.dart";

class Register extends StatelessWidget {
  const Register({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Register"),
      ),
      body: const Center(
        child: Text("Welcome to the Register Page!"),
      ),
    );
  }
}