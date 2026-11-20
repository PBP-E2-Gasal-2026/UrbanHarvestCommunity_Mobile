import "package:material_ui/material_ui.dart";
import "../widgets/left_drawer.dart";

class AiSearch extends StatelessWidget {
  const AiSearch({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("AI Search"),
      ),
      drawer: const LeftDrawer(),
      body: const Center(
        child: Text("Welcome to the AI Search!"),
      ),
    );
  }
}