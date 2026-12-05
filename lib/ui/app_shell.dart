import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/finance_store.dart';
import '../utils/fr.dart';
import 'add_transaction_sheet.dart';
import 'categories_page.dart';
import 'home_page.dart';
import 'months_summary_page.dart';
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

  void _openCategories() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CategoriesPage()),
    );
  }

  Widget _fab(double s) {
    final size = 54 * s;
    return Semantics(
      button: true,
      label: 'Ajouter',
      child: SizedBox(
        width: size,
        height: size,
        child: Material(
          color: kBrand,
          elevation: 5,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => showAddTransactionSheet(context),
            child: Icon(Icons.add, size: 28 * s, color: Colors.white),
          ),
        ),
      ),
    );
  }

  Drawer _drawer() {
    Widget item(IconData icon, String label, VoidCallback onTap) {
      return ListTile(
        leading: Icon(icon, color: kBrand),
        title: Text(ltr(label)),
        onTap: () {
          Navigator.pop(context); // يغلق القائمة الجانبية
          onTap();
        },
      );
    }

    return Drawer(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              color: kSky,
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
              child: const Text(
                'Monici',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            item(Icons.dashboard_outlined, "Vue d'ensemble",
                () => setState(() => tab = 0)),
            item(Icons.receipt_long_outlined, 'Transactions',
                () => setState(() => tab = 1)),
            item(Icons.category_outlined, 'Catégories', _openCategories),
            item(Icons.donut_large_outlined, 'Résumé des mois',
                () => openMonthsSummary(context)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = uiScale(context);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        decoration: const BoxDecoration(gradient: kBackgroundGradient),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          drawer: store.loaded ? _drawer() : null,
          appBar: AppBar(
            backgroundColor: kSky,
            foregroundColor: Colors.white,
            elevation: 0,
            scrolledUnderElevation: 0,
            toolbarHeight: 52,
            systemOverlayStyle: SystemUiOverlayStyle.light,
            title: Text(
              ltr(tab == 0 ? "Vue d'ensemble" : 'Transactions'),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 19,
                color: Colors.white,
              ),
            ),
            actions: [
              IconButton(
                tooltip: 'Rechercher',
                icon: const Icon(Icons.search),
                onPressed: store.loaded ? () => setState(() => tab = 1) : null,
              ),
              PopupMenuButton<String>(
                tooltip: 'Plus',
                enabled: store.loaded,
                icon: const Icon(Icons.more_vert),
                onSelected: (v) {
                  if (v == 'cats') {
                    _openCategories();
                  } else if (v == 'months') {
                    openMonthsSummary(context);
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem<String>(
                    value: 'cats',
                    child: Text(ltr('Catégories')),
                  ),
                  PopupMenuItem<String>(
                    value: 'months',
                    child: Text(ltr('Résumé des mois')),
                  ),
                ],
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
          floatingActionButton: store.loaded ? _fab(s) : null,
          bottomNavigationBar: NavigationBar(
            height: (66 * s).clamp(56.0, 66.0).toDouble(),
            backgroundColor: Colors.white,
            indicatorColor: kBrand.withAlpha(40),
            selectedIndex: tab,
            onDestinationSelected: (i) => setState(() => tab = i),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.dashboard_outlined),
                selectedIcon: Icon(Icons.dashboard, color: kBrand),
                label: 'الرئيسية',
              ),
              NavigationDestination(
                icon: Icon(Icons.receipt_long_outlined),
                selectedIcon: Icon(Icons.receipt_long, color: kBrand),
                label: 'العمليات',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
