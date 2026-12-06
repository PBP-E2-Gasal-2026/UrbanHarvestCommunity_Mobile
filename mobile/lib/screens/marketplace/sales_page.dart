import "package:material_ui/material_ui.dart";

import "orders_page.dart";

class SalesPage extends StatelessWidget {
  const SalesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const OrdersPage(sales: true);
  }
}
