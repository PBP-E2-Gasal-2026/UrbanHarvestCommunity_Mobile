import "package:material_ui/material_ui.dart";
import "../widgets/left_drawer.dart";

class Marketplace extends StatelessWidget {
  const Marketplace({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Marketplace"),
      ),
      drawer: const LeftDrawer(),
      body: const Center(
        child: Text("Welcome to the Marketplace!"),
      ),
    );
  }
}