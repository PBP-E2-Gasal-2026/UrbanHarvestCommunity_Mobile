import "package:material_ui/material_ui.dart";
import "../widgets/left_drawer.dart";

class Community extends StatelessWidget {
  const Community({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Community"),
      ),
      drawer: const LeftDrawer(),
      body: const Center(
        child: Text("Welcome to the Community!"),
      ),
    );
  }
}