import "package:material_ui/material_ui.dart";
import "../screens/landing.dart";
import "../screens/marketplace.dart";
import "../screens/map.dart";
import "../screens/community.dart";
import "../screens/ai_search.dart";
import "../screens/login.dart";
import "../screens/register.dart";

class LeftDrawer extends StatelessWidget {
  const LeftDrawer({super.key});

  void _pindah(BuildContext context, Widget page) {
    Navigator.pop(context);
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => page),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          const DrawerHeader(
            decoration: BoxDecoration(
              color: Color(0xFF059669),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  "Urban Harvest",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  "Community",
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.home_outlined),
            title: const Text("Beranda"),
            onTap: () => _pindah(context, const Landing()),
          ),
          ListTile(
            leading: const Icon(Icons.storefront_outlined),
            title: const Text("Marketplace"),
            onTap: () => _pindah(context, const Marketplace()),
          ),
          ListTile(
            leading: const Icon(Icons.map_outlined),
            title: const Text("Peta Kebun"),
            onTap: () => _pindah(context, const MapPage()),
          ),
          ListTile(
            leading: const Icon(Icons.forum_outlined),
            title: const Text("Forum Komunitas"),
            onTap: () => _pindah(context, const Community()),
          ),
          ListTile(
            leading: const Icon(Icons.auto_awesome_outlined),
            title: const Text("AI Search"),
            onTap: () => _pindah(context, const AiSearch()),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.login),
            title: const Text("Masuk"),
            onTap: () => _pindah(context, const Login()),
          ),
          ListTile(
            leading: const Icon(Icons.person_add_outlined),
            title: const Text("Daftar"),
            onTap: () => _pindah(context, const Register()),
          ),
        ],
      ),
    );
  }
}
