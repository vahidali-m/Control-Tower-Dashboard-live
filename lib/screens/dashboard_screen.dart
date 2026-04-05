import 'package:flutter/material.dart';
import 'package:dashboard1/screens/sheet_service.dart';
import 'dart:math' as math;

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with SingleTickerProviderStateMixin {
  List<Map<String, dynamic>> utData       = [];
  List<Map<String, dynamic>> reassignData = [];
  List<Map<String, dynamic>> cxData       = [];
  bool isLoading = true;
  late AnimationController _animController;
  late Animation<double> _anim;

  static const textPrimary   = Color(0xFF1A1A2E);
  static const textSecondary = Color(0xFF7A7A9A);
  static const primaryAccent = Color(0xFFE91E63);

  static const utColor       = Color(0xFF9C27B0);
  static const reassignColor = Color(0xFF00897B);
  static const cxColor       = Color(0xFFE91E63);

  final List<String> regions = [
    'Delhi', 'Mumbai', 'Thane', 'Bangalore',
    'Noida', 'Pune', 'Gurugram', 'Hyderabad', 'Navi Mumbai',
  ];

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _anim = CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic);
    _load();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => isLoading = true);
    _animController.reset();
    try {
      final results = await Future.wait([
        SheetService.fetchUT(),
        SheetService.fetchReassign(),
        SheetService.fetchCX(),
      ]);
      if (!mounted) return;
      setState(() {
        utData       = results[0];
        reassignData = results[1];
        cxData       = results[2];
        isLoading    = false;
      });
      _animController.forward();
    } catch (_) {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Map<String, int> _countByRegion(List<Map<String, dynamic>> data) {
    final map = <String, int>{};
    for (final r in regions) map[r] = 0;
    for (final r in data) {
      final region = r['region']?.toString() ?? '';
      if (map.containsKey(region)) map[region] = map[region]! + 1;
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: primaryAccent))
          : RefreshIndicator(
              onRefresh: _load,
              color: primaryAccent,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── HEADER ──
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Operations Dashboard',
                              style: TextStyle(
                                color: textPrimary,
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${utData.length + reassignData.length + cxData.length} total requests across all types',
                              style: const TextStyle(color: textSecondary, fontSize: 13),
                            ),
                          ],
                        ),
                        _refreshButton(),
                      ],
                    ),

                    const SizedBox(height: 28),

                    // ── CHARTS ──
                    _chartCard(
                      title: 'CX Requests',
                      subtitle: '${cxData.length} total',
                      color: cxColor,
                      icon: Icons.contact_support_rounded,
                      data: _countByRegion(cxData),
                    ),
                    const SizedBox(height: 16),
                    _chartCard(
                      title: 'UT Requests',
                      subtitle: '${utData.length} total',
                      color: utColor,
                      icon: Icons.access_time_rounded,
                      data: _countByRegion(utData),
                    ),
                    const SizedBox(height: 16),
                    _chartCard(
                      title: 'Reassign Requests',
                      subtitle: '${reassignData.length} total',
                      color: reassignColor,
                      icon: Icons.swap_horiz_rounded,
                      data: _countByRegion(reassignData),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _refreshButton() {
    return GestureDetector(
      onTap: _load,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: primaryAccent.withOpacity(0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: primaryAccent.withOpacity(0.2)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Icon(Icons.refresh_rounded, color: primaryAccent, size: 16),
            SizedBox(width: 6),
            Text(
              'Refresh',
              style: TextStyle(
                color: primaryAccent,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chartCard({
    required String title,
    required String subtitle,
    required Color color,
    required IconData icon,
    required Map<String, int> data,
  }) {
    final maxVal = data.values.fold(0, math.max);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Card header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 16),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: color,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: textSecondary,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 20),

          // Bar chart
          AnimatedBuilder(
            animation: _anim,
            builder: (context, _) {
              return Column(
                children: regions.map((region) {
                  final count = data[region] ?? 0;
                  final pct   = maxVal == 0 ? 0.0 : count / maxVal;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        // Region label
                        SizedBox(
                          width: 80,
                          child: Text(
                            region,
                            style: const TextStyle(
                              color: textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 10),

                        // Bar
                        Expanded(
                          child: Stack(
                            children: [
                              // Background track
                              Container(
                                height: 22,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF0F0F5),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                              // Filled bar
                              FractionallySizedBox(
                                widthFactor: pct * _anim.value,
                                child: Container(
                                  height: 22,
                                  decoration: BoxDecoration(
                                    color: color.withOpacity(0.85),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ),
                              ),
                              // Count label inside bar
                              if (count > 0)
                                Positioned.fill(
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: Padding(
                                      padding: const EdgeInsets.only(left: 8),
                                      child: Text(
                                        '$count',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}