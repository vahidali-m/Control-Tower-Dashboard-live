import 'package:dashboard1/screens/sheet_service.dart';
import 'package:flutter/material.dart';

class ColDef {
  final String label;
  final String key;
  final bool bold;
  const ColDef(this.label, this.key, {this.bold = false});
}

/// Callback after a row is successfully updated.
/// rowIndex = the updated row, status/reply = new values
typedef OnRowUpdated = void Function(int rowIndex, String status, String reply);

class UTRequestTable extends StatelessWidget {
  final List<Map<String, dynamic>> requests;
  final Set<int> newRowIndexes;       // rows to blink (new arrivals)
  final List<String> statusOptions;
  final OnRowUpdated onRowUpdated;    // replaces onRefresh
  final List<ColDef> columns;

  const UTRequestTable({
    super.key,
    required this.requests,
    required this.newRowIndexes,
    required this.statusOptions,
    required this.onRowUpdated,
    required this.columns,
  });

  static const primaryAccent = Color(0xFFE91E63);
  static const textPrimary   = Color(0xFF1A1A2E);
  static const textSecondary = Color(0xFF7A7A9A);

  Color _statusColor(String s) {
    switch (s.toLowerCase()) {
      case 'resolved':
      case 'approved': return const Color(0xFF00C853);
      case 'rejected': return const Color(0xFFD50000);
      case 'pending':  return const Color(0xFFFF6D00);
      case 'updated':  return const Color(0xFF2979FF);
      default:         return const Color(0xFF9E9E9E);
    }
  }

  IconData _statusIcon(String s) {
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
    String selectedStatus = r['status'] ?? 'Pending';
    final replyController = TextEditingController(text: r['reply'] ?? '');

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _EditDialog(
        r: r,
        initialStatus: selectedStatus,
        replyController: replyController,
        statusOptions: statusOptions,
        statusColor: _statusColor,
        statusIcon: _statusIcon,
        onSave: (status, reply) async {
          await SheetService.updateRequest(
            type:     'update_ut',
            rowIndex: r['rowIndex'],
            status:   status,
            reply:    reply,
          );
          // Patch locally — no full reload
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
            Icon(Icons.inbox_rounded, size: 56, color: Colors.grey.shade200),
            const SizedBox(height: 12),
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
          headingRowColor: WidgetStateProperty.all(const Color(0xFFF8F8FC)),
          dataRowMinHeight: 48,
          dataRowMaxHeight: 56,
          border: TableBorder(
            horizontalInside: BorderSide(color: Colors.grey.shade100, width: 1),
          ),
          headingTextStyle: const TextStyle(
            color: textSecondary,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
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
            final rowIndex   = r['rowIndex'] as int;
            final isNew      = newRowIndexes.contains(rowIndex);
            final status     = r['status'] ?? 'Pending';
            final statusColor = _statusColor(status);
            final submittedAt = r['submittedAt'] as DateTime;
            final isClosed   = status.toLowerCase() != 'pending';
            final closedTime = r['closedTime'] ?? '';
            final reply      = r['reply'] ?? '';

            return DataRow(
              color: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.hovered)) {
                  return const Color(0xFFFCE4EC);
                }
                return Colors.white;
              }),
              cells: [
                // ── ACTION ──
                DataCell(
                  Tooltip(
                    message: 'Update request',
                    child: InkWell(
                      onTap: () => _showEditDialog(context, r),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: primaryAccent.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: primaryAccent.withOpacity(0.2)),
                        ),
                        child: const Icon(Icons.edit_rounded,
                            color: primaryAccent, size: 15),
                      ),
                    ),
                  ),
                ),

                // ── STATUS ──
                DataCell(
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(_statusIcon(status), color: statusColor, size: 12),
                        const SizedBox(width: 5),
                        Text(
                          status,
                          style: TextStyle(
                            color: statusColor,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // ── DYNAMIC COLUMNS ──
                ...columns.map((c) {
                  final cellWidget = Text(
                    r[c.key]?.toString() ?? '',
                    style: c.bold
                        ? const TextStyle(fontWeight: FontWeight.w700)
                        : null,
                  );
                  // Wrap first bold column with blink if new
                  if (c.bold && isNew) {
                    return DataCell(_BlinkingCell(child: cellWidget));
                  }
                  return DataCell(cellWidget);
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
                                size: 12, color: statusColor),
                            const SizedBox(width: 4),
                            Text(
                              'Closed in $closedTime',
                              style: TextStyle(
                                color: statusColor,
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

// ─────────────────────────────────────────────────────────────────────────────
// Blinking highlight widget for new rows
// ─────────────────────────────────────────────────────────────────────────────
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
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..repeat(reverse: true);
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
          color: Color.lerp(
            Colors.transparent,
            const Color(0xFFE91E63).withOpacity(0.12),
            _anim.value,
          ),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: Color.lerp(
                  Colors.transparent,
                  const Color(0xFFE91E63),
                  _anim.value,
                ),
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

// ─────────────────────────────────────────────────────────────────────────────
// Edit Dialog — self-contained with success animation overlay
// ─────────────────────────────────────────────────────────────────────────────
class _EditDialog extends StatefulWidget {
  final Map<String, dynamic> r;
  final String initialStatus;
  final TextEditingController replyController;
  final List<String> statusOptions;
  final Color Function(String) statusColor;
  final IconData Function(String) statusIcon;
  final Future<void> Function(String status, String reply) onSave;

  const _EditDialog({
    required this.r,
    required this.initialStatus,
    required this.replyController,
    required this.statusOptions,
    required this.statusColor,
    required this.statusIcon,
    required this.onSave,
  });

  @override
  State<_EditDialog> createState() => _EditDialogState();
}

class _EditDialogState extends State<_EditDialog>
    with SingleTickerProviderStateMixin {
  late String selectedStatus;
  bool saving  = false;
  bool success = false;

  late AnimationController _successCtrl;
  late Animation<double> _scaleAnim;
  late Animation<double> _fadeAnim;

  static const primaryAccent = Color(0xFFE91E63);
  static const textPrimary   = Color(0xFF1A1A2E);
  static const textSecondary = Color(0xFF7A7A9A);

  @override
  void initState() {
    super.initState();
    selectedStatus = widget.initialStatus;
    _successCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _scaleAnim = CurvedAnimation(parent: _successCtrl, curve: Curves.elasticOut);
    _fadeAnim  = CurvedAnimation(parent: _successCtrl, curve: Curves.easeIn);
  }

  @override
  void dispose() {
    _successCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    setState(() => saving = true);
    try {
      await widget.onSave(selectedStatus, widget.replyController.text.trim());
      // Show success animation
      setState(() { saving = false; success = true; });
      _successCtrl.forward();
      // Auto-close after animation
      await Future.delayed(const Duration(milliseconds: 1200));
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      setState(() => saving = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: const Color(0xFFD50000),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          ),
        );
      }
    }
  }

  Widget _chip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.r;

    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      contentPadding: EdgeInsets.zero,
      titlePadding: EdgeInsets.zero,
      content: Stack(
        children: [
          // ── FORM ──
          AnimatedOpacity(
            opacity: success ? 0.0 : 1.0,
            duration: const Duration(milliseconds: 200),
            child: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Dialog header
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                    decoration: const BoxDecoration(
                      border: Border(
                          bottom: BorderSide(color: Color(0xFFF0F0F5), width: 1)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: primaryAccent.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.edit_rounded,
                              color: primaryAccent, size: 16),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'Update Request',
                            style: TextStyle(
                              color: textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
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

                  // Dialog body
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Info chips
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            if ((r['expertId'] ?? '').isNotEmpty)
                              _chip('Expert: ${r['expertId']}', const Color(0xFF9C27B0)),
                            if ((r['region'] ?? '').isNotEmpty)
                              _chip(r['region'], const Color(0xFF00897B)),
                            if ((r['reason'] ?? '').isNotEmpty)
                              _chip(r['reason'], const Color(0xFF7A7A9A)),
                            if ((r['utHours'] ?? '').isNotEmpty)
                              _chip('UT: ${r['utHours']}h', const Color(0xFFFF6D00)),
                            if ((r['hasJob'] ?? '').isNotEmpty)
                              _chip('Has Job: ${r['hasJob']}', const Color(0xFF2979FF)),
                            if ((r['requestBy'] ?? '').isNotEmpty)
                              _chip('By: ${r['requestBy']}', const Color(0xFF546E7A)),
                          ],
                        ),

                        const SizedBox(height: 20),

                        // Status label
                        const Text('STATUS',
                            style: TextStyle(
                              color: textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                            )),
                        const SizedBox(height: 8),

                        // Status options as tap chips
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: widget.statusOptions.map((s) {
                            final isSelected = selectedStatus == s;
                            final color = widget.statusColor(s);
                            return GestureDetector(
                              onTap: () => setState(() => selectedStatus = s),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 8),
                                decoration: BoxDecoration(
                                  color: isSelected ? color : color.withOpacity(0.08),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: isSelected ? color : color.withOpacity(0.3),
                                    width: isSelected ? 1.5 : 1,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(widget.statusIcon(s),
                                        color: isSelected ? Colors.white : color,
                                        size: 13),
                                    const SizedBox(width: 6),
                                    Text(
                                      s,
                                      style: TextStyle(
                                        color: isSelected ? Colors.white : color,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),

                        const SizedBox(height: 20),

                        // Reply label
                        const Text('REPLY / NOTES',
                            style: TextStyle(
                              color: textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                            )),
                        const SizedBox(height: 8),

                        // Reply field
                        TextField(
                          controller: widget.replyController,
                          maxLines: 3,
                          style: const TextStyle(color: textPrimary, fontSize: 14),
                          decoration: InputDecoration(
                            hintText: 'Add a reply or note...',
                            hintStyle:
                                const TextStyle(color: textSecondary, fontSize: 13),
                            filled: true,
                            fillColor: const Color(0xFFF5F5F7),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide:
                                  const BorderSide(color: Color(0xFFE0E0EA)),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide:
                                  const BorderSide(color: Color(0xFFE0E0EA)),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(
                                  color: primaryAccent, width: 1.5),
                            ),
                          ),
                        ),

                        const SizedBox(height: 20),

                        // Save button
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primaryAccent,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: saving ? null : _handleSave,
                            child: saving
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                        color: Colors.white, strokeWidth: 2),
                                  )
                                : const Text('Save Changes',
                                    style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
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
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ScaleTransition(
                        scale: _scaleAnim,
                        child: Container(
                          width: 72,
                          height: 72,
                          decoration: const BoxDecoration(
                            color: Color(0xFF00C853),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.check_rounded,
                              color: Colors.white, size: 38),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Updated!',
                        style: TextStyle(
                          color: Color(0xFF00C853),
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Request has been saved',
                        style: TextStyle(color: Color(0xFF7A7A9A), fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}