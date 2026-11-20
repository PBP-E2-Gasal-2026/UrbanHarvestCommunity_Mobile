import "package:material_ui/material_ui.dart";
import "../widgets/left_drawer.dart";

class Landing extends StatelessWidget {
  const Landing({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Landing Page"),
      ),
      drawer: const LeftDrawer(),
      body: const Center(
        child: Text("Welcome to the Landing Page!"),
      ),
    );
  }
}