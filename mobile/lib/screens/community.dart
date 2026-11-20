import "package:material_ui/material_ui.dart";

class Community extends StatelessWidget {
  const Community({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Community"),
      ),
      body: const Center(
        child: Text("Welcome to the Community!"),
      ),
    );
  }
}