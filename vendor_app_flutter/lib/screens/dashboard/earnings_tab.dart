import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants.dart';
import '../../core/auth_service.dart';
import '../../core/vendor_service.dart';
import '../../models/vendor_model.dart';

class EarningsTab extends StatefulWidget {
  final List<Map<String, dynamic>> bookings;
  final VendorModel? vendor;
  final VoidCallback onRefresh;

  const EarningsTab({super.key, required this.bookings, this.vendor, required this.onRefresh});

  @override
  State<EarningsTab> createState() => _EarningsTabState();
}

class _EarningsTabState extends State<EarningsTab> {
  String _selectedFilter = 'All';
  List<Map<String, dynamic>> _payouts = [];
  bool _payoutsLoading = true;

  // Month selector — defaults to current month
  late DateTime _selectedMonth;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedMonth = DateTime(now.year, now.month);
    _loadPayouts();
  }

  Future<void> _loadPayouts() async {
    try {
      final user = await AuthService().getCurrentUser();
      if (user == null) return;
      final vendorId = user['vendorId']?.toString();
      if (vendorId == null) return;
      final data = await VendorService().getPayoutHistory(vendorId);
      if (mounted) {
        setState(() {
          _payouts = data.cast<Map<String, dynamic>>();
          _payoutsLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _payoutsLoading = false);
    }
  }

  /// Returns true if a booking falls within _selectedMonth
  bool _bookingInMonth(Map<String, dynamic> b) {
    final dateStr = (b['start_date'] ?? b['date'])?.toString() ?? '';
    try {
      final d = DateTime.parse(dateStr);
      return d.year == _selectedMonth.year && d.month == _selectedMonth.month;
    } catch (_) {
      return false;
    }
  }

  /// Returns true if a payout falls within _selectedMonth
  bool _payoutInMonth(Map<String, dynamic> p) {
    final createdAt = p['created_at']?.toString() ?? '';
    try {
      final d = DateTime.parse(createdAt).toLocal();
      return d.year == _selectedMonth.year && d.month == _selectedMonth.month;
    } catch (_) {
      return false;
    }
  }

  /// Open a bottom sheet to pick month & year
  Future<void> _showMonthPicker() async {
    final now = DateTime.now();
    // Build a list of the last 24 months (current month first)
    final months = List.generate(24, (i) {
      return DateTime(now.year, now.month - i);
    });

    await showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40, height: 4,
              decoration: BoxDecoration(color: const Color(0xFFE5E7EB), borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(height: 16),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Select Month', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: kTextPrimary)),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 300,
              child: ListView.builder(
                itemCount: months.length,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemBuilder: (_, i) {
                  final m = months[i];
                  final isSelected = m.year == _selectedMonth.year && m.month == _selectedMonth.month;
                  return GestureDetector(
                    onTap: () {
                      setState(() => _selectedMonth = m);
                      Navigator.pop(ctx);
                    },
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFF7E22CE) : const Color(0xFFF9FAFB),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected ? const Color(0xFF7E22CE) : const Color(0xFFE5E7EB),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            DateFormat('MMMM yyyy').format(m),
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: isSelected ? Colors.white : kTextPrimary,
                            ),
                          ),
                          if (isSelected)
                            const Icon(Icons.check_circle, color: Colors.white, size: 18),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();

    // ── Filter all bookings to the selected month & credited only ────────────
    final allMonthBookings = widget.bookings.where(_bookingInMonth).toList();

    final creditedBookings = allMonthBookings.where((b) {
      final depositAmt = double.tryParse(b['deposit_amount']?.toString() ?? '0') ?? 0;
      final depositStatus = b['deposit_status']?.toString() ?? '';
      return depositStatus == 'released_to_vendor' && depositAmt > 0;
    }).toList();

    // ── Apply category filter ─────────────────────────────────────────────────
    final filteredBookings = _selectedFilter == 'All'
        ? creditedBookings
        : creditedBookings.where((b) {
            final cat = b['listing_category']?.toString().toLowerCase() ?? '';
            return cat == _selectedFilter.toLowerCase();
          }).toList();

    // ── Totals ────────────────────────────────────────────────────────────────
    double totalEarnings = 0;
    double studiosRev = 0; int studiosCount = 0;
    double equipmentRev = 0; int equipmentCount = 0;
    double manpowerRev = 0; int manpowerCount = 0;

    for (var b in filteredBookings) {
      final depositAmt = double.tryParse(b['deposit_amount']?.toString() ?? '0') ?? 0;
      final category = b['listing_category']?.toString().toLowerCase() ?? 'studio';
      totalEarnings += depositAmt;
      if (category == 'studio') { studiosRev += depositAmt; studiosCount++; }
      else if (category == 'equipment') { equipmentRev += depositAmt; equipmentCount++; }
      else { manpowerRev += depositAmt; manpowerCount++; }
    }

    // ── Chart: show days of selected month ───────────────────────────────────
    final daysInMonth = DateUtils.getDaysInMonth(_selectedMonth.year, _selectedMonth.month);
    final isCurrentMonth = _selectedMonth.year == now.year && _selectedMonth.month == now.month;

    // Show 7 bars: if current month, show last 7 days. Else show 4 weekly bars.
    List<Map<String, dynamic>> chartBars = [];
    if (isCurrentMonth) {
      for (int i = 6; i >= 0; i--) {
        final d = now.subtract(Duration(days: i));
        chartBars.add({'date': d, 'label': DateFormat('E').format(d).substring(0, 2), 'earnings': 0.0});
      }
    } else {
      // 4 weekly buckets for past months
      for (int week = 0; week < 4; week++) {
        final startDay = week * 7 + 1;
        final endDay = (week + 1) * 7 > daysInMonth ? daysInMonth : (week + 1) * 7;
        chartBars.add({
          'date': DateTime(_selectedMonth.year, _selectedMonth.month, startDay),
          'label': 'W${week + 1}',
          'earnings': 0.0,
          'startDay': startDay,
          'endDay': endDay,
        });
      }
    }

    // Fill chart bars with earnings
    for (var b in filteredBookings) {
      final amt = double.tryParse(b['deposit_amount']?.toString() ?? '0') ?? 0;
      final dateStr = (b['start_date'] ?? b['date'])?.toString() ?? '';
      DateTime? bDate;
      try { bDate = DateTime.parse(dateStr); } catch (_) {}
      if (bDate == null) continue;

      if (isCurrentMonth) {
        for (var bar in chartBars) {
          final DateTime d = bar['date'];
          if (bDate.year == d.year && bDate.month == d.month && bDate.day == d.day) {
            bar['earnings'] = (bar['earnings'] as double) + amt;
            break;
          }
        }
      } else {
        for (var bar in chartBars) {
          final startDay = bar['startDay'] as int;
          final endDay = bar['endDay'] as int;
          if (bDate.month == _selectedMonth.month && bDate.year == _selectedMonth.year &&
              bDate.day >= startDay && bDate.day <= endDay) {
            bar['earnings'] = (bar['earnings'] as double) + amt;
            break;
          }
        }
      }
    }

    double maxBar = chartBars.map((e) => e['earnings'] as double).fold(0.0, (a, b) => a > b ? a : b);
    if (maxBar == 0) maxBar = 1;

    // Payout history filtered by month
    final monthPayouts = _payouts.where(_payoutInMonth).toList();

    return RefreshIndicator(
      onRefresh: () async => widget.onRefresh(),
      color: kPrimaryColor,
      child: SafeArea(
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ────────────────────────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Earnings', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: kTextPrimary)),
                  GestureDetector(
                    onTap: _showMonthPicker,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAF5FF),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFF7E22CE).withOpacity(0.3)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.calendar_month_outlined, size: 14, color: Color(0xFF7E22CE)),
                          const SizedBox(width: 6),
                          Text(
                            DateFormat('MMM yyyy').format(_selectedMonth),
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF7E22CE)),
                          ),
                          const SizedBox(width: 4),
                          const Icon(Icons.keyboard_arrow_down, size: 16, color: Color(0xFF7E22CE)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // ── Total Earnings Card (Purple) ──────────────────────────────
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: const Color(0xFF7E22CE),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(color: const Color(0xFF7E22CE).withOpacity(0.25), blurRadius: 15, offset: const Offset(0, 8)),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TOTAL EARNINGS · ${DateFormat('MMM yyyy').format(_selectedMonth).toUpperCase()}',
                      style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '₹${totalEarnings.toStringAsFixed(0)}',
                      style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${filteredBookings.length} completed booking${filteredBookings.length == 1 ? '' : 's'}',
                      style: const TextStyle(color: Colors.white60, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ── Available Balance Card ─────────────────────────────────────
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFF3F4F6), width: 1.5),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4)),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('AVAILABLE BALANCE', style: TextStyle(color: kTextSecondary, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                          const SizedBox(height: 8),
                          Text('₹${totalEarnings.toStringAsFixed(0)}', style: const TextStyle(color: kTextPrimary, fontSize: 24, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          const Text('Directly settled to your bank account', style: TextStyle(color: Color(0xFF059669), fontSize: 11, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: const BoxDecoration(color: Color(0xFFFAF5FF), shape: BoxShape.circle),
                      child: const Icon(Icons.account_balance_wallet_outlined, color: Color(0xFF7E22CE), size: 24),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // ── Category Filter Chips ─────────────────────────────────────
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: ['All', 'Studios', 'Equipment', 'Manpower'].map((filter) {
                    final isSelected = _selectedFilter == filter;
                    return GestureDetector(
                      onTap: () => setState(() => _selectedFilter = filter),
                      child: Container(
                        margin: const EdgeInsets.only(right: 12),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: isSelected ? const Color(0xFF7E22CE) : Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: isSelected ? const Color(0xFF7E22CE) : const Color(0xFFF3F4F6), width: 1.5),
                        ),
                        child: Text(
                          filter,
                          style: TextStyle(color: isSelected ? Colors.white : kTextSecondary, fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 32),

              // ── Chart ─────────────────────────────────────────────────────
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFF3F4F6), width: 1.5),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          isCurrentMonth ? 'Last 7 Days' : 'Weekly Breakdown',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: kTextPrimary),
                        ),
                        Text(
                          DateFormat('MMMM yyyy').format(_selectedMonth),
                          style: const TextStyle(fontSize: 12, color: kTextSecondary),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: chartBars.map((bar) {
                        final label = bar['label'] as String;
                        final earning = bar['earnings'] as double;
                        final h = (earning / maxBar) * 80.0;
                        bool highlight;
                        if (isCurrentMonth) {
                          final DateTime d = bar['date'];
                          highlight = d.year == now.year && d.month == now.month && d.day == now.day;
                        } else {
                          highlight = false;
                        }
                        return _buildBar(label, earning == 0 ? 4 : h.clamp(4.0, 80.0), isHighlighted: highlight, amount: earning);
                      }).toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // ── Payout History (filtered by month) ───────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Payout History', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: kTextPrimary)),
                  Text(
                    DateFormat('MMM yyyy').format(_selectedMonth),
                    style: const TextStyle(fontSize: 12, color: kTextSecondary),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (_payoutsLoading)
                const Center(child: CircularProgressIndicator(color: kPrimaryColor, strokeWidth: 2))
              else if (monthPayouts.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFF3F4F6)),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.account_balance_outlined, size: 32, color: Color(0xFFD1D5DB)),
                      const SizedBox(height: 12),
                      Text(
                        'No payouts in ${DateFormat('MMMM yyyy').format(_selectedMonth)}',
                        style: const TextStyle(fontWeight: FontWeight.w700, color: kTextPrimary),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Select another month or complete more bookings.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: kTextSecondary, height: 1.4),
                      ),
                    ],
                  ),
                )
              else
                ...monthPayouts.take(10).map((payout) {
                  final amt = double.tryParse(payout['amount']?.toString() ?? '0') ?? 0;
                  final status = payout['status']?.toString() ?? 'pending';
                  final type = payout['type']?.toString() ?? 'deposit';
                  final itemName = payout['item_name']?.toString() ?? 'Booking';
                  final createdAt = payout['created_at']?.toString() ?? '';
                  String dateLabel = '';
                  try {
                    final d = DateTime.parse(createdAt).toLocal();
                    dateLabel = DateFormat('MMM d, yyyy · h:mm a').format(d);
                  } catch (_) {
                    dateLabel = payout['booking_date']?.toString() ?? '';
                  }

                  Color statusBg; Color statusFg; String statusLabel;
                  if (status == 'paid') { statusBg = const Color(0xFFD1FAE5); statusFg = const Color(0xFF059669); statusLabel = 'Paid'; }
                  else if (status == 'paid_offline') { statusBg = const Color(0xFFE0E7FF); statusFg = const Color(0xFF4338CA); statusLabel = 'Offline'; }
                  else if (status == 'failed') { statusBg = const Color(0xFFFEE2E2); statusFg = const Color(0xFFDC2626); statusLabel = 'Failed'; }
                  else { statusBg = const Color(0xFFFEF3C7); statusFg = const Color(0xFFD97706); statusLabel = 'Processing'; }

                  return _buildTransactionCard(
                    type == 'deposit' ? Icons.lock_open_outlined : Icons.calendar_today_outlined,
                    itemName,
                    '${type == 'deposit' ? 'Security Deposit' : 'Booking Amount'} · $dateLabel',
                    '+₹${amt.toStringAsFixed(0)}',
                    statusLabel, statusBg, statusFg,
                    const Color(0xFFFAF5FF), kPrimaryColor,
                  );
                }),
              const SizedBox(height: 32),

              // ── Revenue by Category ───────────────────────────────────────
              const Text('Revenue by Category', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: kTextPrimary)),
              const SizedBox(height: 16),
              _buildCategoryRevenueCard(Icons.web_asset, 'Studios', '$studiosCount booking${studiosCount == 1 ? '' : 's'}', '₹${studiosRev.toStringAsFixed(0)}', const Color(0xFFFAF5FF), const Color(0xFF7E22CE)),
              _buildCategoryRevenueCard(Icons.camera_alt_outlined, 'Equipment', '$equipmentCount booking${equipmentCount == 1 ? '' : 's'}', '₹${equipmentRev.toStringAsFixed(0)}', const Color(0xFFEFF6FF), const Color(0xFF3B82F6)),
              _buildCategoryRevenueCard(Icons.groups_outlined, 'Manpower', '$manpowerCount booking${manpowerCount == 1 ? '' : 's'}', '₹${manpowerRev.toStringAsFixed(0)}', const Color(0xFFECFDF5), const Color(0xFF10B981)),
              const SizedBox(height: 32),

              // ── Recent Transactions (filtered by month) ───────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Recent Transactions', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: kTextPrimary)),
                  Text(
                    DateFormat('MMM yyyy').format(_selectedMonth),
                    style: const TextStyle(fontSize: 12, color: kTextSecondary),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ...() {
                if (filteredBookings.isEmpty) {
                  return [const Padding(padding: EdgeInsets.only(top: 8, bottom: 8), child: Text('No transactions this month.', style: TextStyle(color: kTextSecondary)))];
                }
                return filteredBookings.take(5).map((b) {
                  final title = b['item_name'] ?? b['listing_title'] ?? 'Transaction';
                  final dateStr = b['date'] ?? (b['start_date'] != null ? b['start_date'].toString().split('T')[0] : '');
                  final depositAmt = double.tryParse(b['deposit_amount']?.toString() ?? '0') ?? 0;
                  return _buildTransactionCard(
                    Icons.lock_open_outlined,
                    title.toString(),
                    dateStr.toString(),
                    '+₹${depositAmt.toStringAsFixed(0)}',
                    'Successful',
                    const Color(0xFFD1FAE5), const Color(0xFF059669),
                    const Color(0xFFFAF5FF), const Color(0xFF7E22CE),
                  );
                }).toList();
              }(),
              const SizedBox(height: 32),

              // ── How Earnings Work ─────────────────────────────────────────
              const Text('How Earnings Work', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: kTextPrimary)),
              const SizedBox(height: 16),
              _buildHowItWorksItem('Payout schedule', 'Earnings are settled every 7 days to your registered bank account.'),
              _buildHowItWorksItem('Platform fee', 'A 5% platform fee is deducted from each confirmed booking amount.'),
              _buildHowItWorksItem('Refund adjustments', 'Refunds are deducted from your next payout cycle automatically.'),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBar(String day, double height, {bool isHighlighted = false, double amount = 0}) {
    return Tooltip(
      message: amount > 0 ? '₹${amount.toStringAsFixed(0)}' : '',
      child: Column(
        children: [
          Container(
            width: 36,
            height: height,
            decoration: BoxDecoration(
              color: isHighlighted ? const Color(0xFF7E22CE) : const Color(0xFFE9D5FF),
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          const SizedBox(height: 8),
          Text(day, style: TextStyle(
            fontSize: 10,
            color: isHighlighted ? const Color(0xFF7E22CE) : kTextSecondary,
            fontWeight: isHighlighted ? FontWeight.bold : FontWeight.normal,
          )),
        ],
      ),
    );
  }

  Widget _buildCategoryRevenueCard(IconData icon, String title, String subtitle, String amount, Color iconBg, Color iconColor) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF3F4F6), width: 1.5),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: kTextPrimary)),
                const SizedBox(height: 2),
                Text(subtitle, style: const TextStyle(fontSize: 11, color: kTextSecondary)),
              ],
            ),
          ),
          Text(amount, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: iconColor)),
        ],
      ),
    );
  }

  Widget _buildTransactionCard(IconData icon, String title, String subtitle, String amount, String status, Color statusBg, Color statusFg, Color iconBg, Color iconColor) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF3F4F6), width: 1.5),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: kTextPrimary), maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Text(subtitle, style: const TextStyle(fontSize: 11, color: kTextSecondary), maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(amount, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF059669))),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: statusBg, borderRadius: BorderRadius.circular(8)),
                child: Text(status, style: TextStyle(color: statusFg, fontSize: 9, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHowItWorksItem(String title, String text) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF5FF),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 6),
            width: 6, height: 6,
            decoration: const BoxDecoration(color: Color(0xFF7E22CE), shape: BoxShape.circle),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: kTextPrimary)),
                const SizedBox(height: 4),
                Text(text, style: const TextStyle(fontSize: 12, color: kTextSecondary, height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
