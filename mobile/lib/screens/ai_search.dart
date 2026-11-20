import "package:material_ui/material_ui.dart";

class AiSearch extends StatelessWidget {
  const AiSearch({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("AI Search"),
      ),
      body: const Center(
        child: Text("Welcome to the AI Search!"),
      ),
    );
  }
}