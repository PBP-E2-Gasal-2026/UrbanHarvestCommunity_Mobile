import "package:material_ui/material_ui.dart";

class Map extends StatelessWidget {
  const Map({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Map"),
      ),
      body: const Center(
        child: Text("Welcome to the Map!"),
      ),
    );
  }
}