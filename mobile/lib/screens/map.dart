import "package:material_ui/material_ui.dart";
import "../widgets/left_drawer.dart";

class MapPage extends StatelessWidget {
  const MapPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Map"),
      ),
      drawer: const LeftDrawer(),
      body: const Center(
        child: Text("Welcome to the Map!"),
      ),
    );
  }
}