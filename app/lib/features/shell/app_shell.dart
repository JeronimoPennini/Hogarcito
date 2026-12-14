import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../card/card_screen.dart';
import '../expenses/expenses_screen.dart';
import '../finance/quick_add_sheet.dart';
import '../home/home_screen.dart';
import '../more/more_screen.dart';
import '../savings/savings_screen.dart';
import '../shopping/shopping_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.shoppingKey});

  final String shoppingKey;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final screens = <Widget>[
      HomeScreen(onSeeExpenses: () => setState(() => _index = 1)),
      const ExpensesScreen(),
      const CardScreen(),
      const SavingsScreen(),
      ShoppingScreen(
        key: ValueKey(widget.shoppingKey),
        storageKey: widget.shoppingKey,
      ),
      const MoreScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: screens),
      floatingActionButton: _index == 4
          ? null
          : FloatingActionButton(
              tooltip: 'Cargar movimiento',
              onPressed: () => showQuickAddSheet(context),
              backgroundColor: AppColors.charcoal,
              foregroundColor: Colors.white,
              elevation: 3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(Icons.add_rounded, size: 28),
            ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.warmWhite,
          border: Border(top: BorderSide(color: AppColors.hairline)),
        ),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (value) {
            FocusScope.of(context).unfocus();
            setState(() => _index = value);
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Inicio',
            ),
            NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long_rounded),
              label: 'Gastos',
            ),
            NavigationDestination(
              icon: Icon(Icons.credit_card_outlined),
              selectedIcon: Icon(Icons.credit_card_rounded),
              label: 'Tarjeta',
            ),
            NavigationDestination(
              icon: Icon(Icons.savings_outlined),
              selectedIcon: Icon(Icons.savings_rounded),
              label: 'Ahorros',
            ),
            NavigationDestination(
              icon: Icon(Icons.shopping_cart_outlined),
              selectedIcon: Icon(Icons.shopping_cart_rounded),
              label: 'Lista',
            ),
            NavigationDestination(
              icon: Icon(Icons.more_horiz_outlined),
              selectedIcon: Icon(Icons.more_horiz_rounded),
              label: 'Más',
            ),
          ],
        ),
      ),
    );
  }
}
