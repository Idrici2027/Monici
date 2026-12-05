import 'package:flutter/material.dart';

import '../data/finance_store.dart';
import 'add_transaction_sheet.dart';
import 'categories_page.dart';
import 'home_page.dart';
import 'theme.dart';
import 'transactions_page.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final store = FinanceStore.instance;
  int tab = 0;

  @override
  void initState() {
    super.initState();
    store.load().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: kBg,
        appBar: AppBar(
          backgroundColor: kBg,
          title: const Text(
            'Monici',
            style: TextStyle(fontWeight: FontWeight.bold, color: kBrand),
          ),
          actions: [
            IconButton(
              tooltip: 'الفئات',
              icon: const Icon(Icons.category_outlined),
              onPressed: store.loaded
                  ? () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const CategoriesPage()),
                      )
                  : null,
            ),
          ],
        ),
        body: !store.loaded
            ? const Center(child: CircularProgressIndicator(color: kBrand))
            : IndexedStack(
                index: tab,
                children: [
                  HomePage(onShowAll: () => setState(() => tab = 1)),
                  const TransactionsPage(),
                ],
              ),
        floatingActionButton: store.loaded
            ? FloatingActionButton(
                backgroundColor: kBrand,
                foregroundColor: Colors.white,
                onPressed: () => showAddTransactionSheet(context),
                child: const Icon(Icons.add, size: 30),
              )
            : null,
        bottomNavigationBar: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (i) => setState(() => tab = i),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard),
              label: 'الرئيسية',
            ),
            NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long),
              label: 'العمليات',
            ),
          ],
        ),
      ),
    );
  }
}
