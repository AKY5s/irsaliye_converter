import 'package:flutter/material.dart';

class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.child,
    required this.title,
    required this.subtitle,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final Widget child;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 980;
    final destinations = const [
      NavigationRailDestination(
        icon: Icon(Icons.folder_copy_outlined),
        selectedIcon: Icon(Icons.folder_copy),
        label: Text('Home'),
      ),
      NavigationRailDestination(
        icon: Icon(Icons.sync_outlined),
        selectedIcon: Icon(Icons.sync),
        label: Text('Processing'),
      ),
      NavigationRailDestination(
        icon: Icon(Icons.task_alt_outlined),
        selectedIcon: Icon(Icons.task_alt),
        label: Text('Results'),
      ),
      NavigationRailDestination(
        icon: Icon(Icons.tune_outlined),
        selectedIcon: Icon(Icons.tune),
        label: Text('Settings'),
      ),
    ];

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFF0E4D1), Color(0xFFF8F6F1), Color(0xFFE7EFEA)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: isWide
              ? Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: NavigationRail(
                        selectedIndex: selectedIndex,
                        onDestinationSelected: onDestinationSelected,
                        labelType: NavigationRailLabelType.all,
                        backgroundColor: Colors.white.withOpacity(0.82),
                        leading: const _BrandPanel(),
                        destinations: destinations,
                      ),
                    ),
                    Expanded(child: _ContentFrame(title: title, subtitle: subtitle, child: child)),
                  ],
                )
              : _MobileShell(
                  selectedIndex: selectedIndex,
                  onDestinationSelected: onDestinationSelected,
                  title: title,
                  subtitle: subtitle,
                  child: child,
                ),
        ),
      ),
    );
  }
}

class _MobileShell extends StatelessWidget {
  const _MobileShell({
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(child: _ContentFrame(title: title, subtitle: subtitle, child: child)),
        NavigationBar(
          selectedIndex: selectedIndex,
          onDestinationSelected: onDestinationSelected,
          destinations: const [
            NavigationDestination(icon: Icon(Icons.folder_copy_outlined), label: 'Home'),
            NavigationDestination(icon: Icon(Icons.sync_outlined), label: 'Processing'),
            NavigationDestination(icon: Icon(Icons.task_alt_outlined), label: 'Results'),
            NavigationDestination(icon: Icon(Icons.tune_outlined), label: 'Settings'),
          ],
        ),
      ],
    );
  }
}

class _ContentFrame extends StatelessWidget {
  const _ContentFrame({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1180),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: const Color(0xFF163A35),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD4E9DE),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'Local-first batch extraction',
                        style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF163A35)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        height: 1.05,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      subtitle,
                      style: const TextStyle(color: Color(0xFFDCE8E4), height: 1.5, fontSize: 15),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    );
  }
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 24),
      child: Column(
        children: const [
          CircleAvatar(
            radius: 28,
            backgroundColor: Color(0xFF163A35),
            child: Icon(Icons.description_outlined, color: Colors.white),
          ),
          SizedBox(height: 12),
          Text(
            'Irsaliye\nConverter',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}
