import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'screens/dashboard_screen.dart';
import 'screens/ut_screen.dart';
import 'screens/reassign_screen.dart';
import 'screens/cx_screen.dart';

void main() {
  runApp(const ControlTowerApp());
}

class ControlTowerApp extends StatelessWidget {
  const ControlTowerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Control Tower',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFE91E63)),
        textTheme: GoogleFonts.interTextTheme(),
        useMaterial3: true,
      ),
      home: const MainShell(),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  final List<_NavItem> _navItems = const [
    _NavItem(icon: Icons.dashboard_rounded,       label: 'Dashboard'),
    _NavItem(icon: Icons.access_time_rounded,     label: 'UT Requests'),
    _NavItem(icon: Icons.swap_horiz_rounded,      label: 'Reassign'),
    _NavItem(icon: Icons.contact_support_rounded, label: 'CX Requests'),
  ];

  final List<Widget> _screens = const [
    DashboardScreen(),
    UTScreen(),
    ReassignScreen(),
    CXScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width > 700;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      body: Row(
        children: [
          // ── SIDEBAR (wide screens) ──
          if (isWide)
            Container(
              width: 220,
              color: const Color(0xFF1A1A2E),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Logo
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 40, 20, 30),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFAD1457), Color(0xFFE91E63)],
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.bolt_rounded,
                              color: Colors.white, size: 22),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Control Tower',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const Text(
                          'Operations Dashboard',
                          style: TextStyle(
                            color: Color(0xFF7A7A9A),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Nav items
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      itemCount: _navItems.length,
                      itemBuilder: (context, i) {
                        final selected = _selectedIndex == i;
                        return GestureDetector(
                          onTap: () => setState(() => _selectedIndex = i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            margin: const EdgeInsets.only(bottom: 4),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              color: selected
                                  ? const Color(0xFFE91E63).withOpacity(0.15)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                              border: selected
                                  ? Border.all(
                                      color: const Color(0xFFE91E63)
                                          .withOpacity(0.3))
                                  : null,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  _navItems[i].icon,
                                  color: selected
                                      ? const Color(0xFFE91E63)
                                      : const Color(0xFF7A7A9A),
                                  size: 18,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  _navItems[i].label,
                                  style: TextStyle(
                                    color: selected
                                        ? Colors.white
                                        : const Color(0xFF7A7A9A),
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  // Footer
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      'Live Ops v1.0',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.2),
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // ── MAIN CONTENT ──
          Expanded(child: _screens[_selectedIndex]),
        ],
      ),

      // Mobile bottom nav
      bottomNavigationBar: isWide
          ? null
          : NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (i) =>
                  setState(() => _selectedIndex = i),
              backgroundColor: const Color(0xFF1A1A2E),
              indicatorColor: const Color(0xFFE91E63).withOpacity(0.2),
              destinations: _navItems
                  .map((n) => NavigationDestination(
                        icon: Icon(n.icon, color: const Color(0xFF7A7A9A)),
                        selectedIcon:
                            Icon(n.icon, color: const Color(0xFFE91E63)),
                        label: n.label,
                      ))
                  .toList(),
            ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  const _NavItem({required this.icon, required this.label});
}