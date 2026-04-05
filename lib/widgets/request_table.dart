// lib/widgets/request_table_widget.dart
//
// Shared table + edit dialog used by UT, Reassign, and CX screens.
// Drop this file in your widgets/ folder.

import 'package:dashboard1/screens/sheet_service.dart';
import 'package:flutter/material.dart';

// ─── ColDef ──────────────────────────────────────────────────────────────────

class ColDef {
  final String label;
  final String key;
  final bool bold;
  const ColDef(this.label, this.key, {this.bold = false});
}

// ─── Callback typedef ────────────────────────────────────────────────────────

typedef OnRowUpdated = void Function(int rowIndex, String status, String reply);

// ─── SharedRequestTable ──────────────────────────────────────────────────────

class SharedRequestTable extends StatelessWidget {
  final List<Map<String, dynamic>> requests;
  final Set<int> newRowIndexes;
  final List<String> statusOptions;
  final OnRowUpdated onRowUpdated;
  final List<ColDef> columns;
  final String updateType; // 'update_ut' | 'update_reassign' | 'update_cx'

  const SharedRequestTable({
    super.key,
    required this.requests,
    required this.newRowIndexes,
    required this.statusOptions,
    required this.onRowUpdated,
    required this.columns,
    required this.updateType,
  });

  static const primaryAccent = Color(0xFFE91E63);
  static const textPrimary   = Color(0xFF1A1A2E);
  static const textSecondary = Color(0xFF7A7A9A);

  static Color statusColor(String s) {
    switch (s.toLowerCase()) {
      case 'resolved':
      case 'approved': return const Color(0xFF00C853);
      case 'rejected': return const Color(0xFFD50000);
      case 'pending':  return const Color(0xFFFF6D00);
      case 'updated':  return const Color(0xFF2979FF);
      default:         return const Color(0xFF9E9E9E);
    }
  }

  static IconData statusIcon(String s) {
    switch (s.toLowerCase()) {
      case 'resolved':
      case 'approved': return Icons.check_circle_rounded;
      case 'rejected': return Icons.cancel_rounded;
      case 'pending':  return Icons.hourglass_top_rounded;
      case 'updated':  return Icons.update_rounded;
      default:         return Icons.circle_outlined;
    }
  }

  String _elapsed(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1)  return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24)   return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  void _showEditDialog(BuildContext context, Map<String, dynamic> r) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => SharedEditDialog(
        r: r,
        statusOptions: statusOptions,
        onSave: (status, reply) async {
          await SheetService.updateRequest(
            type:     updateType,
            rowIndex: r['rowIndex'],
            status:   status,
            reply:    reply,
          );
          onRowUpdated(r['rowIndex'] as int, status, reply);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (requests.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inbox_rounded, size: 60, color: Colors.grey.shade200),
            const SizedBox(height: 14),
            const Text('No requests found',
                style: TextStyle(color: Color(0xFF7A7A9A), fontSize: 15)),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.vertical,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(const Color(0xFFF4F4F8)),
          dataRowMinHeight: 50,
          dataRowMaxHeight: 58,
          columnSpacing: 20,
          border: TableBorder(
            horizontalInside: BorderSide(color: Colors.grey.shade100, width: 1),
          ),
          headingTextStyle: const TextStyle(
            color: textSecondary,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.9,
          ),
          dataTextStyle: const TextStyle(color: textPrimary, fontSize: 13),
          columns: [
            const DataColumn(label: Text('ACTION')),
            const DataColumn(label: Text('STATUS')),
            ...columns.map((c) => DataColumn(label: Text(c.label.toUpperCase()))),
            const DataColumn(label: Text('REPLY')),
            const DataColumn(label: Text('TIME')),
          ],
          rows: requests.map((r) {
            final rowIndex    = r['rowIndex'] as int;
            final isNew       = newRowIndexes.contains(rowIndex);
            final status      = r['status'] ?? 'Pending';
            final sColor      = statusColor(status);
            final submittedAt = r['submittedAt'] as DateTime;
            final isClosed    = status.toLowerCase() != 'pending';
            final closedTime  = r['closedTime'] ?? '';
            final reply       = r['reply'] ?? '';

            return DataRow(
              color: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.hovered)) {
                  return const Color(0xFFFCE4EC);
                }
                return Colors.white;
              }),
              cells: [
                // ── ACTION — dark pink button with pencil + "Edit" text ──
                DataCell(
                  GestureDetector(
                    onTap: () => _showEditDialog(context, r),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: const Color(0xFFC2185B), // dark pink
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.edit_rounded, color: Colors.white, size: 13),
                          SizedBox(width: 5),
                          Text(
                            'Edit',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // ── STATUS pill ──
                DataCell(
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: sColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(statusIcon(status), color: sColor, size: 12),
                        const SizedBox(width: 5),
                        Text(
                          status,
                          style: TextStyle(
                            color: sColor,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // ── Dynamic columns (with blink on first bold one if new) ──
                ...columns.map((c) {
                  final val = Text(
                    r[c.key]?.toString() ?? '',
                    style: c.bold
                        ? const TextStyle(fontWeight: FontWeight.w700)
                        : null,
                  );
                  if (c.bold && isNew) return DataCell(_BlinkingCell(child: val));
                  return DataCell(val);
                }),

                // ── REPLY ──
                DataCell(
                  reply.isEmpty
                      ? Text('—', style: TextStyle(color: Colors.grey.shade400))
                      : Tooltip(
                          message: reply,
                          child: SizedBox(
                            width: 160,
                            child: Text(
                              reply,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                ),

                // ── TIME ──
                DataCell(
                  isClosed && closedTime.isNotEmpty
                      ? Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.check_circle_outline_rounded,
                                size: 12, color: sColor),
                            const SizedBox(width: 4),
                            Text(
                              'Closed in $closedTime',
                              style: TextStyle(
                                color: sColor,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.timer_outlined,
                                size: 12, color: Color(0xFFFF6D00)),
                            const SizedBox(width: 4),
                            Text(
                              _elapsed(submittedAt),
                              style: const TextStyle(
                                color: Color(0xFFFF6D00),
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }
}

// ─── Blinking new-row cell ────────────────────────────────────────────────────

class _BlinkingCell extends StatefulWidget {
  final Widget child;
  const _BlinkingCell({required this.child});
  @override
  State<_BlinkingCell> createState() => _BlinkingCellState();
}

class _BlinkingCellState extends State<_BlinkingCell>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700))
      ..repeat(reverse: true);
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, child) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Color.lerp(Colors.transparent,
              const Color(0xFFE91E63).withOpacity(0.12), _anim.value),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: Color.lerp(Colors.transparent,
                    const Color(0xFFE91E63), _anim.value),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            child!,
          ],
        ),
      ),
      child: widget.child,
    );
  }
}

// ─── Shared Edit Dialog ───────────────────────────────────────────────────────

class SharedEditDialog extends StatefulWidget {
  final Map<String, dynamic> r;
  final List<String> statusOptions;
  final Future<void> Function(String status, String reply) onSave;

  const SharedEditDialog({
    super.key,
    required this.r,
    required this.statusOptions,
    required this.onSave,
  });

  @override
  State<SharedEditDialog> createState() => _SharedEditDialogState();
}

class _SharedEditDialogState extends State<SharedEditDialog>
    with SingleTickerProviderStateMixin {
  late String selectedStatus;
  late TextEditingController replyController;
  bool saving  = false;
  bool success = false;

  late AnimationController _successCtrl;
  late Animation<double> _scaleAnim;
  late Animation<double> _fadeAnim;

  static const primaryAccent = Color(0xFFE91E63);
  static const darkPink      = Color(0xFFC2185B);
  static const textPrimary   = Color(0xFF1A1A2E);
  static const textSecondary = Color(0xFF7A7A9A);

  @override
  void initState() {
    super.initState();
    selectedStatus  = widget.r['status'] ?? 'Pending';
    replyController = TextEditingController(text: widget.r['reply'] ?? '');
    _successCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500));
    _scaleAnim = CurvedAnimation(parent: _successCtrl, curve: Curves.elasticOut);
    _fadeAnim  = CurvedAnimation(parent: _successCtrl, curve: Curves.easeIn);
  }

  @override
  void dispose() {
    _successCtrl.dispose();
    replyController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    setState(() => saving = true);
    try {
      await widget.onSave(selectedStatus, replyController.text.trim());
      setState(() { saving = false; success = true; });
      _successCtrl.forward();
      await Future.delayed(const Duration(milliseconds: 1300));
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      setState(() => saving = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: const Color(0xFFD50000),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          ),
        );
      }
    }
  }

  Widget _infoChip(String label, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(label,
            style: TextStyle(
                color: color, fontSize: 11, fontWeight: FontWeight.w600)),
      );

  @override
  Widget build(BuildContext context) {
    final r = widget.r;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(24),
      child: Container(
        width: 440,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.12),
                blurRadius: 30,
                offset: const Offset(0, 10)),
          ],
        ),
        child: Stack(
          children: [
            // ── FORM (hidden when success) ──
            AnimatedOpacity(
              opacity: success ? 0 : 1,
              duration: const Duration(milliseconds: 200),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // ── Header ──
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 18, 16, 16),
                    decoration: const BoxDecoration(
                      border: Border(
                          bottom: BorderSide(color: Color(0xFFF0F0F5))),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: darkPink.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: const Icon(Icons.edit_rounded,
                              color: darkPink, size: 16),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text('Update Request',
                              style: TextStyle(
                                  color: textPrimary,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800)),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded,
                              color: textSecondary, size: 18),
                          onPressed: () => Navigator.pop(context),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                      ],
                    ),
                  ),

                  // ── Body ──
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Info chips
                        Wrap(
                          spacing: 7,
                          runSpacing: 6,
                          children: [
                            if ((r['jobId'] ?? '').isNotEmpty)
                              _infoChip('Job: ${r['jobId']}', const Color(0xFF2979FF)),
                            if ((r['expertId'] ?? '').isNotEmpty)
                              _infoChip('Expert: ${r['expertId']}', const Color(0xFF9C27B0)),
                            if ((r['freeExpertId'] ?? '').isNotEmpty)
                              _infoChip('Free Ex: ${r['freeExpertId']}', const Color(0xFF7B1FA2)),
                            if ((r['region'] ?? '').isNotEmpty)
                              _infoChip(r['region'], const Color(0xFF00897B)),
                            if ((r['reason'] ?? '').isNotEmpty)
                              _infoChip(r['reason'], const Color(0xFF7A7A9A)),
                            if ((r['utHours'] ?? '').isNotEmpty)
                              _infoChip('UT: ${r['utHours']}h', const Color(0xFFFF6D00)),
                            if ((r['hasJob'] ?? '').isNotEmpty)
                              _infoChip('Has Job: ${r['hasJob']}', const Color(0xFF2979FF)),
                            if ((r['requestBy'] ?? '').isNotEmpty)
                              _infoChip('By: ${r['requestBy']}', const Color(0xFF546E7A)),
                          ],
                        ),

                        const SizedBox(height: 20),

                        const Text('STATUS',
                            style: TextStyle(
                                color: textSecondary,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.8)),
                        const SizedBox(height: 10),

                        // Status chips (tap-to-select)
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: widget.statusOptions.map((s) {
                            final isSelected = selectedStatus == s;
                            final color = SharedRequestTable.statusColor(s);
                            return GestureDetector(
                              onTap: () =>
                                  setState(() => selectedStatus = s),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 8),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? color
                                      : color.withOpacity(0.08),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: isSelected
                                        ? color
                                        : color.withOpacity(0.3),
                                    width: isSelected ? 1.5 : 1,
                                  ),
                                  boxShadow: isSelected
                                      ? [
                                          BoxShadow(
                                              color:
                                                  color.withOpacity(0.3),
                                              blurRadius: 8,
                                              offset: const Offset(0, 2))
                                        ]
                                      : [],
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                        SharedRequestTable.statusIcon(s),
                                        color: isSelected
                                            ? Colors.white
                                            : color,
                                        size: 13),
                                    const SizedBox(width: 6),
                                    Text(s,
                                        style: TextStyle(
                                            color: isSelected
                                                ? Colors.white
                                                : color,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13)),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),

                        const SizedBox(height: 20),

                        const Text('REPLY / NOTES',
                            style: TextStyle(
                                color: textSecondary,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.8)),
                        const SizedBox(height: 8),

                        TextField(
                          controller: replyController,
                          maxLines: 3,
                          style: const TextStyle(
                              color: textPrimary, fontSize: 14),
                          decoration: InputDecoration(
                            hintText: 'Add a reply or note...',
                            hintStyle: const TextStyle(
                                color: textSecondary, fontSize: 13),
                            filled: true,
                            fillColor: const Color(0xFFF5F5F7),
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                    color: Color(0xFFE0E0EA))),
                            enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                    color: Color(0xFFE0E0EA))),
                            focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                    color: darkPink, width: 1.5)),
                          ),
                        ),

                        const SizedBox(height: 20),

                        // Save button
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: darkPink,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding:
                                  const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: saving ? null : _handleSave,
                            child: saving
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2),
                                  )
                                : const Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.save_rounded,
                                          size: 16, color: Colors.white),
                                      SizedBox(width: 8),
                                      Text('Save Changes',
                                          style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 14)),
                                    ],
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ── SUCCESS OVERLAY ──
            if (success)
              Positioned.fill(
                child: FadeTransition(
                  opacity: _fadeAnim,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ScaleTransition(
                          scale: _scaleAnim,
                          child: Container(
                            width: 76,
                            height: 76,
                            decoration: const BoxDecoration(
                              color: Color(0xFF00C853),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.check_rounded,
                                color: Colors.white, size: 40),
                          ),
                        ),
                        const SizedBox(height: 18),
                        const Text('Updated!',
                            style: TextStyle(
                                color: Color(0xFF00C853),
                                fontSize: 20,
                                fontWeight: FontWeight.w800)),
                        const SizedBox(height: 6),
                        const Text('Request saved successfully',
                            style: TextStyle(
                                color: Color(0xFF7A7A9A), fontSize: 13)),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}