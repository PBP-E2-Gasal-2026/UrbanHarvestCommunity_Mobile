import "package:material_ui/material_ui.dart";

class Landing extends StatelessWidget {
  const Landing({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Landing Page"),
      ),
      body: const Center(
        child: Text("Welcome to the Landing Page!"),
      ),
    );
  }
}