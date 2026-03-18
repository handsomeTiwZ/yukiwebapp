import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class RevenueView extends StatefulWidget {
  final Map jobs;
  const RevenueView({super.key, required this.jobs});

  @override
  State<RevenueView> createState() => _RevenueViewState();
}

class _RevenueViewState extends State<RevenueView> {
  late int _selectedYear;
  late int _startMonth;
  late int _endMonth;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedYear = now.year;
    _startMonth = 1;
    _endMonth = now.month;
  }

  /// คำนวณรายได้ต่อเดือนจาก jobs ที่สถานะ "เสร็จสิ้น"
  Map<int, double> _calculateMonthlyRevenue() {
    Map<int, double> monthlyRevenue = {};
    // เตรียม map เดือนที่เลือกทั้งหมดเป็น 0
    for (int m = _startMonth; m <= _endMonth; m++) {
      monthlyRevenue[m] = 0;
    }

    widget.jobs.forEach((key, value) {
      if (value['status'] == 'เสร็จสิ้น' && value['completedAt'] != null) {
        try {
          DateTime date =
              DateTime.fromMillisecondsSinceEpoch(value['completedAt']);
          if (date.year == _selectedYear &&
              date.month >= _startMonth &&
              date.month <= _endMonth) {
            double price = double.tryParse(
                    value['quotationPrice']?.toString() ?? '0') ??
                0;
            monthlyRevenue[date.month] =
                (monthlyRevenue[date.month] ?? 0) + price;
          }
        } catch (e) {
          debugPrint('Error parsing date: $e');
        }
      }
    });

    return monthlyRevenue;
  }

  @override
  Widget build(BuildContext context) {
    final monthlyRevenue = _calculateMonthlyRevenue();
    final double totalRevenue =
        monthlyRevenue.values.fold(0, (sum, val) => sum + val);
    final int totalMonths = _endMonth - _startMonth + 1;
    final double avgPerMonth =
        totalMonths > 0 ? totalRevenue / totalMonths : 0;

    // หาค่าสูงสุดเพื่อปรับ scale กราฟ
    final double maxRevenue = monthlyRevenue.values.isNotEmpty
        ? monthlyRevenue.values.reduce((a, b) => a > b ? a : b)
        : 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // หัวข้อ + ตัวเลือกปี/เดือน
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('📊 กราฟสรุปรายได้',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              _buildYearSelector(),
            ],
          ),
          const SizedBox(height: 16),

          // ตัวเลือกช่วงเดือน
          _buildMonthRangeSelector(),
          const SizedBox(height: 24),

          // กราฟแท่ง
          SizedBox(
            height: 280,
            child: _buildBarChart(monthlyRevenue, maxRevenue),
          ),
          const SizedBox(height: 24),

          // สรุป
          _buildSummarySection(totalRevenue, avgPerMonth, monthlyRevenue),
        ],
      ),
    );
  }

  Widget _buildYearSelector() {
    final currentYear = DateTime.now().year;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(8),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: _selectedYear,
          isDense: true,
          items: List.generate(5, (i) => currentYear - i)
              .map((year) => DropdownMenuItem(
                    value: year,
                    child: Text('ปี $year (${year + 543})',
                        style: const TextStyle(fontSize: 14)),
                  ))
              .toList(),
          onChanged: (val) {
            if (val != null) setState(() => _selectedYear = val);
          },
        ),
      ),
    );
  }

  Widget _buildMonthRangeSelector() {
    final months = [
      'ม.ค.', 'ก.พ.', 'มี.ค.', 'เม.ย.', 'พ.ค.', 'มิ.ย.',
      'ก.ค.', 'ส.ค.', 'ก.ย.', 'ต.ค.', 'พ.ย.', 'ธ.ค.',
    ];

    return Row(
      children: [
        const Text('ช่วงเดือน: ', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(width: 8),
        // เดือนเริ่มต้น
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.teal[50],
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: Colors.teal[200]!),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<int>(
              value: _startMonth,
              isDense: true,
              items: List.generate(12, (i) => i + 1)
                  .map((m) => DropdownMenuItem(
                        value: m,
                        child: Text(months[m - 1],
                            style: const TextStyle(fontSize: 13)),
                      ))
                  .toList(),
              onChanged: (val) {
                if (val != null) {
                  setState(() {
                    _startMonth = val;
                    if (_endMonth < _startMonth) _endMonth = _startMonth;
                  });
                }
              },
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 8),
          child: Text('ถึง', style: TextStyle(color: Colors.grey)),
        ),
        // เดือนสุดท้าย
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.teal[50],
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: Colors.teal[200]!),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<int>(
              value: _endMonth,
              isDense: true,
              items: List.generate(12 - _startMonth + 1, (i) => _startMonth + i)
                  .map((m) => DropdownMenuItem(
                        value: m,
                        child: Text(months[m - 1],
                            style: const TextStyle(fontSize: 13)),
                      ))
                  .toList(),
              onChanged: (val) {
                if (val != null) setState(() => _endMonth = val);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBarChart(Map<int, double> monthlyRevenue, double maxRevenue) {
    final months = [
      'ม.ค.', 'ก.พ.', 'มี.ค.', 'เม.ย.', 'พ.ค.', 'มิ.ย.',
      'ก.ค.', 'ส.ค.', 'ก.ย.', 'ต.ค.', 'พ.ย.', 'ธ.ค.',
    ];

    final entries = monthlyRevenue.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    if (entries.isEmpty) {
      return const Center(
        child: Text('ไม่มีข้อมูลรายได้ในช่วงนี้',
            style: TextStyle(color: Colors.grey, fontSize: 16)),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final double barAreaHeight = 220;
        final double barWidth = (constraints.maxWidth / entries.length)
            .clamp(20, 60)
            .toDouble();

        return Column(
          children: [
            // กราฟ
            SizedBox(
              height: barAreaHeight,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: entries.map((entry) {
                  final double ratio =
                      maxRevenue > 0 ? entry.value / maxRevenue : 0;
                  final double barHeight =
                      (ratio * (barAreaHeight - 30)).clamp(4, barAreaHeight - 30);

                  return Tooltip(
                    message:
                        '${months[entry.key - 1]}: ${NumberFormat('#,##0').format(entry.value)} ฿',
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        // ตัวเลขด้านบน
                        if (entry.value > 0)
                          Text(
                            _formatShortNumber(entry.value),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.teal[700],
                            ),
                          ),
                        const SizedBox(height: 4),
                        // แท่งกราฟ
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 500),
                          curve: Curves.easeOutCubic,
                          width: barWidth - 8,
                          height: barHeight,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors: [
                                Colors.teal[400]!,
                                Colors.teal[200]!,
                              ],
                            ),
                            borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(6)),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.teal.withValues(alpha: 0.3),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 8),
            // Label เดือน
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: entries.map((entry) {
                return SizedBox(
                  width: barWidth,
                  child: Text(
                    months[entry.key - 1],
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey[600],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSummarySection(
      double totalRevenue, double avgPerMonth, Map<int, double> monthly) {
    // หาเดือนที่มีรายได้สูงสุด
    String bestMonth = '-';
    double bestValue = 0;
    final monthNames = [
      'มกราคม', 'กุมภาพันธ์', 'มีนาคม', 'เมษายน', 'พฤษภาคม', 'มิถุนายน',
      'กรกฎาคม', 'สิงหาคม', 'กันยายน', 'ตุลาคม', 'พฤศจิกายน', 'ธันวาคม',
    ];
    monthly.forEach((month, value) {
      if (value > bestValue) {
        bestValue = value;
        bestMonth = monthNames[month - 1];
      }
    });

    // นับจำนวนงานที่เสร็จ
    int completedJobs = 0;
    widget.jobs.forEach((key, value) {
      if (value['status'] == 'เสร็จสิ้น' && value['completedAt'] != null) {
        try {
          DateTime date =
              DateTime.fromMillisecondsSinceEpoch(value['completedAt']);
          if (date.year == _selectedYear &&
              date.month >= _startMonth &&
              date.month <= _endMonth) {
            completedJobs++;
          }
        } catch (_) {}
      }
    });

    return Column(
      children: [
        const Divider(),
        _summaryRow(
          Icons.account_balance_wallet,
          'รายได้รวมในช่วงนี้',
          '${NumberFormat('#,##0').format(totalRevenue)} ฿',
          Colors.teal,
        ),
        _summaryRow(
          Icons.calendar_month,
          'เฉลี่ยต่อเดือน',
          '${NumberFormat('#,##0').format(avgPerMonth)} ฿',
          Colors.blue,
        ),
        _summaryRow(
          Icons.emoji_events,
          'เดือนที่รายได้สูงสุด',
          bestValue > 0
              ? '$bestMonth (${NumberFormat('#,##0').format(bestValue)} ฿)'
              : '-',
          Colors.amber[700]!,
        ),
        _summaryRow(
          Icons.check_circle,
          'งานเสร็จสิ้นในช่วงนี้',
          '$completedJobs งาน',
          Colors.green,
        ),
      ],
    );
  }

  Widget _summaryRow(
      IconData icon, String title, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 12),
          Expanded(
            child:
                Text(title, style: const TextStyle(fontSize: 14)),
          ),
          Text(value,
              style:
                  const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        ],
      ),
    );
  }

  String _formatShortNumber(double value) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}M';
    } else if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(0)}K';
    }
    return value.toStringAsFixed(0);
  }
}
