// lib/screens/ut_screen.dart

import 'dart:async';
import 'package:dashboard1/screens/sheet_service.dart';
import 'package:dashboard1/widgets/request_table.dart' show ColDef, SharedRequestTable;
import 'package:flutter/material.dart';

class UTScreen extends StatefulWidget {
  const UTScreen({super.key});
  @override
  State<UTScreen> createState() => _UTScreenState();
}

class _UTScreenState extends State<UTScreen> {
  List<Map<String, dynamic>> all      = [];
  List<Map<String, dynamic>> filtered = [];
  Set<int> newRowIndexes = {};

  bool    isLoading   = true;
  String  searchQuery = '';
  String? filterRegion;
  String? filterStatus;
  Timer?  _refreshTimer;

  static const primaryAccent = Color(0xFFE91E63);
  static const darkPink      = Color(0xFFC2185B);
  static const textPrimary   = Color(0xFF1A1A2E);
  static const textSecondary = Color(0xFF7A7A9A);

  final regions = [
    'All Regions', 'Delhi', 'Mumbai', 'Thane', 'Bangalore',
    'Noida', 'Pune', 'Gurugram', 'Hyderabad',
  ];
  final statuses = ['Pending', 'Resolved', 'Rejected', 'Updated'];

  @override
  void initState() {
    super.initState();
    _load();
    _refreshTimer =
        Timer.periodic(const Duration(minutes: 2), (_) => _silentRefresh());
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  // ── Full load (spinner shown) ─────────────────────────────────────────────

  Future<void> _load() async {
    setState(() => isLoading = true);
    try {
      final data = await SheetService.fetchUT();
      if (!mounted) return;
      setState(() {
        all           = data;
        isLoading     = false;
        newRowIndexes = {};
        _applyFilters();
      });
    } catch (_) {
      if (mounted) setState(() => isLoading = false);
    }
  }

  // ── Silent background refresh (no spinner, detects new rows) ──────────────

  Future<void> _silentRefresh() async {
    try {
      final data = await SheetService.fetchUT();
      if (!mounted) return;
      final oldIds   = all.map((r) => r['rowIndex'] as int).toSet();
      final incoming = data
          .map((r) => r['rowIndex'] as int)
          .where((idx) => !oldIds.contains(idx))
          .toSet();
      setState(() {
        all = data;
        if (incoming.isNotEmpty) newRowIndexes = incoming;
        _applyFilters();
      });
      if (incoming.isNotEmpty) {
        Future.delayed(
            const Duration(seconds: 5),
            () { if (mounted) setState(() => newRowIndexes = {}); });
      }
    } catch (_) {}
  }

  // ── Patch row locally after edit (no full reload) ─────────────────────────

  void _patchRow(int rowIndex, String status, String reply) {
    setState(() {
      final idx = all.indexWhere((r) => r['rowIndex'] == rowIndex);
      if (idx != -1) {
        all[idx] = Map<String, dynamic>.from(all[idx])
          ..['status'] = status
          ..['reply']  = reply;
      }
      _applyFilters();
    });
  }

  // ── Filtering ─────────────────────────────────────────────────────────────

  void _applyFilters() {
    filtered = all.where((r) {
      final q           = searchQuery.toLowerCase();
      final matchSearch = q.isEmpty ||
          (r['expertId']  ?? '').toLowerCase().contains(q) ||
          (r['requestBy'] ?? '').toLowerCase().contains(q) ||
          (r['reason']    ?? '').toLowerCase().contains(q);
      final matchRegion = filterRegion == null ||
          filterRegion == 'All Regions' ||
          r['region'] == filterRegion;
      final matchStatus = filterStatus == null ||
          r['status'] == filterStatus;
      return matchSearch && matchRegion && matchStatus;
    }).toList();
  }

  // ── Count helpers (respect region filter, ignore status filter) ───────────

  /// Source list — all rows matching region (and search), ignoring status filter
  List<Map<String, dynamic>> get _regionFiltered => all.where((r) {
        final q           = searchQuery.toLowerCase();
        final matchSearch = q.isEmpty ||
            (r['expertId']  ?? '').toLowerCase().contains(q) ||
            (r['requestBy'] ?? '').toLowerCase().contains(q) ||
            (r['reason']    ?? '').toLowerCase().contains(q);
        final matchRegion = filterRegion == null ||
            filterRegion == 'All Regions' ||
            r['region'] == filterRegion;
        return matchSearch && matchRegion;
      }).toList();

  int _countStatus(String status) =>
      _regionFiltered.where((r) => r['status'] == status).length;

  // ─────────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final rf       = _regionFiltered;
    final total    = rf.length;
    final pending  = _countStatus('Pending');
    final resolved = rf.where((r) =>
            r['status'] == 'Resolved' || r['status'] == 'Approved').length;
    final rejected = _countStatus('Rejected');
    final updated  = _countStatus('Updated');

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── HEADER ──────────────────────────────────────────────────────
          Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                    color: Color(0x0A000000),
                    blurRadius: 8,
                    offset: Offset(0, 2))
              ],
            ),
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF9C27B0).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.access_time_rounded,
                            color: Color(0xFF9C27B0), size: 18),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('UT Requests',
                              style: TextStyle(
                                  color: textPrimary,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800)),
                          Text(
                            filterRegion != null &&
                                    filterRegion != 'All Regions'
                                ? '$total entries in $filterRegion'
                                : '${all.length} total entries',
                            style: const TextStyle(
                                color: textSecondary, fontSize: 12),
                          ),
                        ],
                      ),
                    ]),
                    _refreshButton(),
                  ],
                ),

                const SizedBox(height: 16),

                // ── STATUS PILLS (filter-aware, clickable) ───────────────
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(children: [
                    _pill('All', total, const Color(0xFF2979FF),
                        Icons.list_alt_rounded, null),
                    const SizedBox(width: 8),
                    _pill('Pending', pending, const Color(0xFFFF6D00),
                        Icons.hourglass_top_rounded, 'Pending'),
                    const SizedBox(width: 8),
                    _pill('Resolved', resolved, const Color(0xFF00C853),
                        Icons.check_circle_rounded, 'Resolved'),
                    const SizedBox(width: 8),
                    _pill('Rejected', rejected, const Color(0xFFD50000),
                        Icons.cancel_rounded, 'Rejected'),
                    if (updated > 0) ...[
                      const SizedBox(width: 8),
                      _pill('Updated', updated, const Color(0xFF2979FF),
                          Icons.update_rounded, 'Updated'),
                    ],
                  ]),
                ),

                const SizedBox(height: 14),

                // ── SEARCH + DROPDOWNS ───────────────────────────────────
                Row(children: [
                  Expanded(
                    flex: 3,
                    child: _searchField(
                        'Search Expert ID, Requested By, reason...'),
                  ),
                  const SizedBox(width: 10),
                  _dropdownFilter(
                    regions,
                    filterRegion ?? 'All Regions',
                    Icons.location_on_outlined,
                    (v) => setState(() {
                      filterRegion = v;
                      _applyFilters();
                    }),
                  ),
                  const SizedBox(width: 10),
                  // Clear status filter button (shown when a status pill is active)
                  if (filterStatus != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 0),
                      child: GestureDetector(
                        onTap: () =>
                            setState(() { filterStatus = null; _applyFilters(); }),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 9),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF5F5F7),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFE0E0EA)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.filter_alt_off_rounded,
                                  size: 14, color: textSecondary),
                              const SizedBox(width: 4),
                              Text(filterStatus!,
                                  style: const TextStyle(
                                      color: textSecondary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600)),
                              const SizedBox(width: 4),
                              const Icon(Icons.close_rounded,
                                  size: 12, color: textSecondary),
                            ],
                          ),
                        ),
                      ),
                    ),
                ]),
              ],
            ),
          ),

          // ── TABLE ────────────────────────────────────────────────────────
          Expanded(
            child: isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: primaryAccent))
                : Container(
                    margin: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 4)),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: SharedRequestTable(
                      requests:      filtered,
                      newRowIndexes: newRowIndexes,
                      statusOptions: const [
                        'Pending', 'Resolved', 'Rejected', 'Updated'
                      ],
                      onRowUpdated: _patchRow,
                      updateType:   'update_ut',
                      columns: const [
                        ColDef('Expert ID',    'expertId',  bold: true),
                        ColDef('Region',       'region'),
                        ColDef('UT Hours',     'utHours'),
                        ColDef('Reason',       'reason'),
                        ColDef('Has Job',      'hasJob'),
                        ColDef('Requested By', 'requestBy'),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  // ── Widgets ──────────────────────────────────────────────────────────────

  Widget _refreshButton() => GestureDetector(
        onTap: _load,
        child: Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: primaryAccent.withOpacity(0.08),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: primaryAccent.withOpacity(0.2)),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.refresh_rounded, color: primaryAccent, size: 16),
              SizedBox(width: 6),
              Text('Refresh',
                  style: TextStyle(
                      color: primaryAccent,
                      fontSize: 13,
                      fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      );

  /// Clickable status pill — tapping it sets/clears the status filter
  Widget _pill(String label, int count, Color color, IconData icon,
      String? statusValue) {
    final isActive = filterStatus == statusValue ||
        (statusValue == null && filterStatus == null);
    return GestureDetector(
      onTap: () => setState(() {
        filterStatus = isActive ? null : statusValue;
        _applyFilters();
      }),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isActive ? color : color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: isActive ? color : color.withOpacity(0.25),
              width: isActive ? 1.5 : 1),
          boxShadow: isActive
              ? [
                  BoxShadow(
                      color: color.withOpacity(0.25),
                      blurRadius: 8,
                      offset: const Offset(0, 2))
                ]
              : [],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon,
                color: isActive ? Colors.white : color, size: 12),
            const SizedBox(width: 5),
            Text('$label  $count',
                style: TextStyle(
                    color: isActive ? Colors.white : color,
                    fontSize: 12,
                    fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }

  Widget _searchField(String hint) => TextField(
        onChanged: (v) =>
            setState(() { searchQuery = v; _applyFilters(); }),
        style: const TextStyle(color: textPrimary, fontSize: 14),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle:
              const TextStyle(color: textSecondary, fontSize: 13),
          prefixIcon: const Icon(Icons.search_rounded,
              color: textSecondary, size: 18),
          filled: true,
          fillColor: const Color(0xFFF5F5F7),
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide:
                  const BorderSide(color: Color(0xFFE0E0EA))),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide:
                  const BorderSide(color: Color(0xFFE0E0EA))),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide:
                  const BorderSide(color: primaryAccent, width: 1.5)),
        ),
      );

  Widget _dropdownFilter(List<String> items, String value,
      IconData icon, Function(String?) onChanged) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFF5F5F7),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFE0E0EA)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: textSecondary),
            const SizedBox(width: 4),
            DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: value,
                dropdownColor: Colors.white,
                style:
                    const TextStyle(color: textPrimary, fontSize: 13),
                onChanged: onChanged,
                items: items
                    .map((e) =>
                        DropdownMenuItem(value: e, child: Text(e)))
                    .toList(),
              ),
            ),
          ],
        ),
      );
}