import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../models/medicine_order.dart';
import '../../../providers/medicine_order_alert_provider.dart';
import '../../../providers/medicine_order_provider.dart';
import '../../../themes/app_theme.dart';
import '../../../widgets/custom_dropdown.dart';
import '../../../widgets/responsive_split_pane.dart';
import 'medicine_order_prescription_helper.dart';

class MedicineOrderDetailsDialog extends ConsumerStatefulWidget {
  final MedicineOrder order;
  final String? currentAdminUserId;
  final bool embedded;
  final VoidCallback? onClose;

  const MedicineOrderDetailsDialog({
    super.key,
    required this.order,
    required this.currentAdminUserId,
    this.embedded = false,
    this.onClose,
  });

  @override
  ConsumerState<MedicineOrderDetailsDialog> createState() =>
      _MedicineOrderDetailsDialogState();
}

class _MedicineOrderDetailsDialogState
    extends ConsumerState<MedicineOrderDetailsDialog> {
  final _formKey = GlobalKey<FormState>();
  late MedicineOrder _order;
  late String _status;
  late final TextEditingController _amountController;
  late final TextEditingController _adminNotesController;

  bool _isAccepting = false;
  bool _isSaving = false;
  bool _isDeleting = false;
  bool _isViewingPrescription = false;

  static const _updateStatuses = [
    'CONFIRMED',
    'AGENT_ASSIGNED',
    'OUT_FOR_DELIVERY',
    'DELIVERED',
    'CANCELLED',
  ];

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController();
    _adminNotesController = TextEditingController();
    _loadOrder(widget.order);
  }

  @override
  void didUpdateWidget(covariant MedicineOrderDetailsDialog oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.order.id != widget.order.id) {
      _loadOrder(widget.order);
    }
  }

  void _loadOrder(MedicineOrder order) {
    _order = order;
    final current = _order.status.toUpperCase();
    _status = _updateStatuses.contains(current) ? current : 'CONFIRMED';
    _amountController.text =
        _order.totalAmount != null ? _order.totalAmount.toString() : '';
    _adminNotesController.text = _order.adminNotes ?? '';
  }

  void _closeForm() {
    if (widget.embedded) {
      widget.onClose?.call();
    } else if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _adminNotesController.dispose();
    super.dispose();
  }

  bool get _isCancelled => _order.status.toUpperCase() == 'CANCELLED';

  bool get _isUnclaimed => _order.adminId == null || _order.adminId!.isEmpty;

  bool get _isAcceptedByMe =>
      !_isUnclaimed &&
      widget.currentAdminUserId != null &&
      _order.adminId == widget.currentAdminUserId;

  bool get _isLockedByOther => !_isUnclaimed && !_isAcceptedByMe;

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppTheme.accentGreen, size: 18),
          const SizedBox(width: 10),
          Text(
            '$label: ',
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: AppTheme.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _acceptOrder() async {
    setState(() => _isAccepting = true);
    ref.read(medicineOrderAlertProvider.notifier).stopBell();
    ref.read(medicineOrderAlertProvider.notifier).clearUnread();
    try {
      final updated =
          await ref.read(medicineOrderProvider.notifier).acceptOrder(_order.id);
      if (mounted) {
        setState(() {
          _order = updated;
          _status = _updateStatuses.contains(updated.status.toUpperCase())
              ? updated.status.toUpperCase()
              : _status;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Order accepted by you.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isAccepting = false);
    }
  }

  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      final payload = <String, dynamic>{
        'status': _status,
        'admin_notes': _adminNotesController.text.trim(),
        if (_amountController.text.trim().isNotEmpty)
          'total_amount': double.tryParse(_amountController.text.trim()),
      };
      await ref
          .read(medicineOrderProvider.notifier)
          .updateOrder(_order.id, payload);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Order updated.')),
        );
        _closeForm();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _deleteOrder() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.backgroundColor,
        title: const Text('Delete Medicine Order?'),
        content: const Text('This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.pricePink,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    setState(() => _isDeleting = true);
    try {
      await ref.read(medicineOrderProvider.notifier).deleteOrder(_order.id);
      if (mounted) _closeForm();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceFirst('Exception: ', '')),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final formBody = Form(
      key: _formKey,
      child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Medicine Order Details',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: AppTheme.primaryGreen,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: _closeForm,
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Lock / Assignment Banner
              if (_isAcceptedByMe)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: AppTheme.accentGreen.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.verified, color: AppTheme.primaryGreen, size: 18),
                      SizedBox(width: 8),
                      Text(
                        'Accepted by You',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryGreen,
                        ),
                      ),
                    ],
                  ),
                )
              else if (_isLockedByOther)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: AppTheme.pricePink.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.lock, color: AppTheme.pricePink, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Accepted by ${_order.acceptedByName ?? 'Another Admin'}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.pricePink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              _infoRow(Icons.person, 'Patient', _order.displayPatientName),
              _infoRow(Icons.phone, 'Phone', _order.phone),
              if (_order.age != null || _order.gender != null)
                _infoRow(
                  Icons.cake,
                  'Age / Gender',
                  '${_order.age ?? 'N/A'} / ${_order.gender ?? 'N/A'}',
                ),
              if (_order.deliveryAddress != null &&
                  _order.deliveryAddress!.isNotEmpty)
                _infoRow(Icons.location_on, 'Address', _order.deliveryAddress!),
              if (_order.notes != null && _order.notes!.isNotEmpty)
                _infoRow(Icons.notes, 'Customer Notes', _order.notes!),
              _infoRow(
                Icons.currency_rupee,
                'Total Amount',
                _order.totalAmount != null
                    ? '₹${_order.totalAmount!.toStringAsFixed(2)}'
                    : 'Not set',
              ),
              _infoRow(
                Icons.access_time,
                'Created',
                DateFormat('MMM dd, yyyy • hh:mm a').format(_order.createdAt),
              ),
              if (_order.acceptedByName != null &&
                  _order.acceptedByName!.isNotEmpty)
                _infoRow(
                  Icons.admin_panel_settings,
                  'Accepted By',
                  _order.acceptedByName!,
                ),

              if (_order.medicines.isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryGreen.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppTheme.primaryGreen.withValues(alpha: 0.15),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.medication_outlined,
                            size: 16,
                            color: AppTheme.primaryGreen,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Medicines',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: AppTheme.primaryGreen,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ..._order.medicines.map(
                        (item) => Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                '• ',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.primaryGreen,
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  item.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                              ),
                              if (item.quantity != null) ...[
                                const SizedBox(width: 8),
                                Text(
                                  item.quantity!,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 12),
              if (_order.hasPrescription)
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.primaryGreen,
                      side: const BorderSide(color: AppTheme.primaryGreen),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _isViewingPrescription
                        ? null
                        : () async {
                            setState(() => _isViewingPrescription = true);
                            try {
                              await viewOrDownloadMedicinePrescription(
                                context: context,
                                ref: ref,
                                order: _order,
                              );
                            } finally {
                              if (mounted) {
                                setState(() => _isViewingPrescription = false);
                              }
                            }
                          },
                    icon: _isViewingPrescription
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.description),
                    label: const Text('View / Download Prescription'),
                  ),
                )
              else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.textSecondary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.description_outlined,
                        size: 16,
                        color: AppTheme.textSecondary.withValues(alpha: 0.8),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'No prescription uploaded',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppTheme.textSecondary.withValues(alpha: 0.9),
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ),
                ),

              if (_isUnclaimed) ...[
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryGreen,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.grey.shade300,
                      disabledForegroundColor: Colors.grey.shade600,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed:
                        (_isAccepting || _isCancelled) ? null : _acceptOrder,
                    icon: _isAccepting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Icon(
                            _isCancelled
                                ? Icons.cancel_outlined
                                : Icons.check_circle_outline,
                          ),
                    label: const Text('Accept Order'),
                  ),
                ),
              ],

              if (_isAcceptedByMe) ...[
                const Divider(height: 28),
                const Text(
                  'Manage Order',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryGreen,
                  ),
                ),
                const SizedBox(height: 10),
                CustomDropdown<String>(
                  value: _status,
                  hint: 'Status',
                  items: _updateStatuses
                      .map(
                        (s) => DropdownMenuItem(
                          value: s,
                          child: Text(MedicineOrder.formatStatus(s)),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _status = v);
                  },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _amountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Total Amount (₹)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  validator: (val) {
                    final t = val?.trim() ?? '';
                    if (t.isEmpty) return null;
                    final parsed = double.tryParse(t);
                    if (parsed == null || parsed < 0) {
                      return 'Enter a valid amount';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _adminNotesController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Admin Notes',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.pricePink,
                          side: const BorderSide(color: AppTheme.pricePink),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onPressed: _isDeleting ? null : _deleteOrder,
                        child: _isDeleting
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Delete'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryGreen,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onPressed: _isSaving ? null : _saveChanges,
                        child: _isSaving
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Save Changes'),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );

    if (widget.embedded) {
      return EmbeddedPanelContainer(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 84),
          child: formBody,
        ),
      );
    }

    return Dialog(
      backgroundColor: AppTheme.backgroundColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 480),
        padding: const EdgeInsets.all(24),
        child: SingleChildScrollView(child: formBody),
      ),
    );
  }
}
