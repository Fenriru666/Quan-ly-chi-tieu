// lib/Widgets/reports_tab.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:dacn_app/l10n/app_localizations.dart';

import 'package:dacn_app/model/transaction.dart';
import 'package:dacn_app/model/category.dart';
import 'package:dacn_app/Screens/transaction_detail_screen.dart';

enum ReportType { week, month, year, custom }

class ReportsTab extends StatefulWidget {
  final List<Transaction> transactions;
  final Map<String, Category> categoryMap;
  final Category fallbackCategory;
  final Map<String, double> budgetMap;

  const ReportsTab({
    Key? key,
    this.transactions = const [],
    required this.categoryMap,
    required this.fallbackCategory,
    this.budgetMap = const {},
  }) : super(key: key);

  @override
  State<ReportsTab> createState() => _ReportsTabState();
}

class _ReportsTabState extends State<ReportsTab> {
  ReportType _reportType = ReportType.month;
  DateTime _selectedDate =
      DateTime.now(); // Anchor date (Start of Week/Month/Year)
  DateTimeRange? _customRange;

  late List<Transaction> _filtered;
  bool _isExporting = false;

  @override
  void initState() {
    super.initState();
    _updateAnchorDate(DateTime.now()); // Initialize anchor
    _filter();
  }

  @override
  void didUpdateWidget(covariant ReportsTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    _filter();
  }

  void _updateAnchorDate(DateTime date) {
    setState(() {
      if (_reportType == ReportType.week) {
        // Find Monday of this week
        _selectedDate = date.subtract(Duration(days: date.weekday - 1));
        _selectedDate = DateTime(
          _selectedDate.year,
          _selectedDate.month,
          _selectedDate.day,
        );
      } else if (_reportType == ReportType.month) {
        _selectedDate = DateTime(date.year, date.month, 1);
      } else if (_reportType == ReportType.year) {
        _selectedDate = DateTime(date.year, 1, 1);
      } else {
        _selectedDate = date;
      }
    });
  }

  void _filter() {
    DateTime start, end;

    switch (_reportType) {
      case ReportType.week:
        start = _selectedDate;
        end = _selectedDate
            .add(const Duration(days: 7))
            .subtract(const Duration(milliseconds: 1));
        break;
      case ReportType.month:
        start = DateTime(_selectedDate.year, _selectedDate.month, 1);
        end = DateTime(
          _selectedDate.year,
          _selectedDate.month + 1,
          1,
        ).subtract(const Duration(milliseconds: 1));
        break;
      case ReportType.year:
        start = DateTime(_selectedDate.year, 1, 1);
        end = DateTime(
          _selectedDate.year + 1,
          1,
          1,
        ).subtract(const Duration(milliseconds: 1));
        break;
      case ReportType.custom:
        if (_customRange != null) {
          start = _customRange!.start;
          end = _customRange!.end;
        } else {
          start = DateTime.now();
          end = DateTime.now();
        }
        break;
    }

    _filtered = widget.transactions.where((t) {
      return !t.date.isBefore(start) && !t.date.isAfter(end);
    }).toList();
  }

  // --- Logic Dữ liệu Biểu đồ Cột ---
  List<Map<String, dynamic>> _getBarChartData() {
    List<Map<String, dynamic>> data = [];

    if (_reportType == ReportType.week) {
      // 7 ngày trong tuần
      for (int i = 0; i < 7; i++) {
        DateTime day = _selectedDate.add(Duration(days: i));
        DateTime endDay = day
            .add(const Duration(days: 1))
            .subtract(const Duration(milliseconds: 1));

        double income = 0, expense = 0;
        for (var tx in widget.transactions) {
          if (!tx.date.isBefore(day) && !tx.date.isAfter(endDay)) {
            if (tx.type == TransactionType.income)
              income += tx.amount;
            else
              expense += tx.amount;
          }
        }
        data.add({
          'label': DateFormat(
            'E',
            Localizations.localeOf(context).toString(),
          ).format(day), // T2, T3... localized
          'income': income,
          'expense': expense,
          'date': day,
        });
      }
    } else if (_reportType == ReportType.year) {
      // 12 tháng trong năm
      for (int i = 1; i <= 12; i++) {
        DateTime month = DateTime(_selectedDate.year, i, 1);
        DateTime endMonth = DateTime(_selectedDate.year, i + 1, 0);

        double income = 0, expense = 0;
        for (var tx in widget.transactions) {
          if (!tx.date.isBefore(month) && !tx.date.isAfter(endMonth)) {
            if (tx.type == TransactionType.income)
              income += tx.amount;
            else
              expense += tx.amount;
          }
        }
        data.add({
          'label':
              'T$i', // Có thể cần localize T -> M nếu muốn, nhưng T1-T12 khá phổ biến ở VN. Với EN có thể dùng Jan, Feb.
          // Để đơn giản và chuẩn quốc tế, dùng DateFormat('MMM')
          // 'label': DateFormat('MMM', Localizations.localeOf(context).toString()).format(month),
          'income': income,
          'expense': expense,
          'date': month,
        });
      }
    } else {
      // Mặc định (Tháng): 6 tháng gần nhất (Trends)
      DateTime anchor = _selectedDate;

      for (int i = 5; i >= 0; i--) {
        DateTime month = DateTime(anchor.year, anchor.month - i, 1);
        DateTime endMonth = DateTime(anchor.year, anchor.month - i + 1, 0);

        double income = 0, expense = 0;
        for (var tx in widget.transactions) {
          if (!tx.date.isBefore(month) && !tx.date.isAfter(endMonth)) {
            if (tx.type == TransactionType.income)
              income += tx.amount;
            else
              expense += tx.amount;
          }
        }
        data.add({
          'label': DateFormat('MM').format(month),
          'income': income,
          'expense': expense,
          'date': month,
        });
      }
    }
    return data;
  }

  Future<void> _exportToCSV() async {
    final localizations = AppLocalizations.of(context)!;
    if (_filtered.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(localizations.noDataExport)));
      return;
    }

    setState(() => _isExporting = true);
    try {
      List<List<dynamic>> rows = [
        [
          localizations.csvDate,
          localizations.csvTitle,
          localizations.csvCategory,
          localizations.csvType,
          localizations.csvAmount,
          localizations.csvNote,
        ],
      ];

      for (var tx in _filtered) {
        final cat =
            widget.categoryMap[tx.categoryId] ?? widget.fallbackCategory;
        rows.add([
          DateFormat('yyyy-MM-dd HH:mm').format(tx.date),
          tx.title,
          cat.title,
          tx.type == TransactionType.income
              ? localizations.income
              : localizations.expense,
          tx.amount,
          tx.note ?? '',
        ]);
      }
      String csvData = const ListToCsvConverter().convert(rows);
      String bom = '\uFEFF';
      String finalCsv = bom + csvData;
      final directory = await getTemporaryDirectory();
      String filename =
          "chi_tieu_${DateFormat('yyyyMMdd').format(_selectedDate)}.csv";
      final path = "${directory.path}/$filename";
      final file = File(path);
      await file.writeAsString(finalCsv);
      if (mounted) {
        await Share.shareXFiles([XFile(path)], text: localizations.exportCSV);
      }
    } catch (e) {
      debugPrint('Lỗi xuất CSV: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(localizations.exportError(e.toString()))),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Map<String, double> _calcCategoryTotals() {
    final Map<String, double> totals = {};
    for (final t in _filtered) {
      if (t.type == TransactionType.expense) {
        totals[t.categoryId] = (totals[t.categoryId] ?? 0) + t.amount;
      }
    }
    return totals;
  }

  double _sumByType(TransactionType type) {
    double s = 0;
    for (final t in _filtered) {
      if (t.type == type) s += t.amount;
    }
    return s;
  }

  void _prevPeriod() {
    setState(() {
      if (_reportType == ReportType.week) {
        _selectedDate = _selectedDate.subtract(const Duration(days: 7));
      } else if (_reportType == ReportType.month) {
        _selectedDate = DateTime(
          _selectedDate.year,
          _selectedDate.month - 1,
          1,
        );
      } else if (_reportType == ReportType.year) {
        _selectedDate = DateTime(_selectedDate.year - 1, 1, 1);
      }
      _filter();
    });
  }

  void _nextPeriod() {
    setState(() {
      if (_reportType == ReportType.week) {
        _selectedDate = _selectedDate.add(const Duration(days: 7));
      } else if (_reportType == ReportType.month) {
        _selectedDate = DateTime(
          _selectedDate.year,
          _selectedDate.month + 1,
          1,
        );
      } else if (_reportType == ReportType.year) {
        _selectedDate = DateTime(_selectedDate.year + 1, 1, 1);
      }
      _filter();
    });
  }

  Future<void> _selectCustomRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      initialDateRange: _customRange,
    );
    if (picked != null) {
      setState(() {
        _reportType = ReportType.custom;
        _customRange = picked;
        _filter();
      });
    }
  }

  Widget _buildBarChart() {
    if (_reportType == ReportType.custom) return const SizedBox.shrink();

    final localizations = AppLocalizations.of(context)!;
    final data = _getBarChartData();
    double maxY = 0;
    for (var item in data) {
      if (item['income'] > maxY) maxY = item['income'];
      if (item['expense'] > maxY) maxY = item['expense'];
    }
    maxY = maxY * 1.2;
    if (maxY == 0) maxY = 100;

    String title = '';
    if (_reportType == ReportType.week)
      title = localizations.spendingWeek;
    else if (_reportType == ReportType.year)
      title = localizations.spendingYear(_selectedDate.year.toString());
    else
      title = localizations.spendingTrends;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 200,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: maxY,
                  barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipColor: (_) => Colors.blueGrey,
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        String type = rodIndex == 0
                            ? localizations.income
                            : localizations.expense;
                        return BarTooltipItem(
                          '$type: ${NumberFormat.compact().format(rod.toY)}',
                          const TextStyle(color: Colors.white),
                        );
                      },
                    ),
                    touchCallback: (FlTouchEvent event, barTouchResponse) {
                      if (!event.isInterestedForInteractions ||
                          barTouchResponse == null ||
                          barTouchResponse.spot == null) {
                        return;
                      }
                      if (event is FlTapUpEvent) {
                        final index =
                            barTouchResponse.spot!.touchedBarGroupIndex;
                        final item = data[index];
                        final date = item['date'] as DateTime;

                        if (_reportType == ReportType.year) {
                          // Drill-down: Năm -> Tháng
                          setState(() {
                            _reportType = ReportType.month;
                            _selectedDate = date;
                            _filter();
                          });
                        } else if (_reportType == ReportType.month) {
                          // Sync: Chọn tháng
                          setState(() {
                            _selectedDate = date;
                            _filter();
                          });
                        }
                      }
                    },
                  ),
                  titlesData: FlTitlesData(
                    show: true,
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (double value, TitleMeta meta) {
                          int index = value.toInt();
                          if (index >= 0 && index < data.length) {
                            final item = data[index];
                            final date = item['date'] as DateTime;
                            bool isSelected = false;

                            if (_reportType == ReportType.month) {
                              isSelected =
                                  date.year == _selectedDate.year &&
                                  date.month == _selectedDate.month;
                            }

                            return Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: Text(
                                item['label'],
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                  color: isSelected
                                      ? Theme.of(context).primaryColor
                                      : Theme.of(
                                          context,
                                        ).textTheme.bodySmall?.color,
                                ),
                              ),
                            );
                          }
                          return const Text('');
                        },
                      ),
                    ),
                    leftTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                  ),
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  barGroups: data.asMap().entries.map((e) {
                    int index = e.key;
                    Map item = e.value;
                    return BarChartGroupData(
                      x: index,
                      barRods: [
                        BarChartRodData(
                          toY: (item['income'] as double),
                          color: Colors.green,
                          width: (_reportType == ReportType.year) ? 6 : 8,
                          borderRadius: BorderRadius.circular(2),
                        ),
                        BarChartRodData(
                          toY: (item['expense'] as double),
                          color: Colors.red,
                          width: (_reportType == ReportType.year) ? 6 : 8,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(width: 12, height: 12, color: Colors.green),
                const SizedBox(width: 4),
                Text(localizations.income),
                const SizedBox(width: 16),
                Container(width: 12, height: 12, color: Colors.red),
                const SizedBox(width: 4),
                Text(localizations.expense),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBudgetProgress(String categoryId, double spent, double budget) {
    final localizations = AppLocalizations.of(context)!;
    final cat = widget.categoryMap[categoryId] ?? widget.fallbackCategory;
    double percentage = (spent / budget).clamp(0.0, 1.0);
    bool isOverBudget = spent > budget;
    Color progressColor;
    if (isOverBudget) {
      progressColor = Colors.red;
    } else if (percentage > 0.8) {
      progressColor = Colors.orange;
    } else {
      progressColor = Colors.green;
    }

    return InkWell(
      onTap: () => _showTransactionDetail(cat.title, categoryId),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(cat.icon, size: 16, color: cat.color),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    cat.title,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                Text(
                  '${NumberFormat.compact().format(spent)} / ${NumberFormat.compact().format(budget)}',
                  style: TextStyle(
                    color: isOverBudget
                        ? Colors.red
                        : Theme.of(context).textTheme.bodyMedium?.color,
                    fontWeight: isOverBudget
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: isOverBudget ? 1.0 : percentage,
              backgroundColor: Colors.grey[200],
              color: progressColor,
              minHeight: 8,
              borderRadius: BorderRadius.circular(4),
            ),
            if (isOverBudget)
              Padding(
                padding: const EdgeInsets.only(top: 4.0),
                child: Text(
                  localizations.overBudget(
                    NumberFormat.currency(
                      locale: Localizations.localeOf(context).toString(),
                      symbol: '',
                    ).format(spent - budget),
                  ),
                  style: const TextStyle(
                    color: Colors.red,
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showTransactionDetail(String title, String categoryId) {
    final localizations = AppLocalizations.of(context)!;
    final details = _filtered.where((t) => t.categoryId == categoryId).toList();
    String period = '';
    final locale = Localizations.localeOf(context).toString();

    if (_reportType == ReportType.week)
      period =
          '${localizations.week} ${DateFormat('dd/MM').format(_selectedDate)}';
    else if (_reportType == ReportType.month)
      period = DateFormat.yMMMM(locale).format(_selectedDate);
    else if (_reportType == ReportType.year)
      period = '${localizations.year} ${_selectedDate.year}';

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TransactionDetailScreen(
          title: '$title - $period',
          transactions: details,
          categoryMap: widget.categoryMap,
          fallbackCategory: widget.fallbackCategory,
        ),
      ),
    );
  }

  String _getPeriodLabel() {
    final localizations = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).toString();

    if (_reportType == ReportType.week) {
      final end = _selectedDate.add(const Duration(days: 6));
      return '${DateFormat('dd/MM').format(_selectedDate)} - ${DateFormat('dd/MM').format(end)}';
    } else if (_reportType == ReportType.month) {
      return DateFormat.yMMMM(locale).format(_selectedDate);
    } else if (_reportType == ReportType.year) {
      return '${localizations.year} ${_selectedDate.year}';
    } else {
      if (_customRange != null) {
        return '${DateFormat('dd/MM').format(_customRange!.start)} - ${DateFormat('dd/MM').format(_customRange!.end)}';
      }
      return localizations.custom;
    }
  }

  @override
  Widget build(BuildContext context) {
    _filter();
    final localizations = AppLocalizations.of(context)!;
    final totals = _calcCategoryTotals();
    final totalExpense = totals.values.fold(0.0, (a, b) => a + b);
    final income = _sumByType(TransactionType.income);
    final expense = _sumByType(TransactionType.expense);

    final categoriesWithBudget = totals.keys
        .where(
          (id) => widget.budgetMap.containsKey(id) && widget.budgetMap[id]! > 0,
        )
        .toList();

    categoriesWithBudget.sort((a, b) {
      final spentA = totals[a]!;
      final budgetA = widget.budgetMap[a]!;
      final ratioA = spentA / budgetA;
      final spentB = totals[b]!;
      final budgetB = widget.budgetMap[b]!;
      final ratioB = spentB / budgetB;
      return ratioB.compareTo(ratioA);
    });

    final topBudgets = categoriesWithBudget.take(3).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          // --- Time Filter Selector ---
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ChoiceChip(
                  label: Text(localizations.week),
                  selected: _reportType == ReportType.week,
                  onSelected: (val) => setState(() {
                    _reportType = ReportType.week;
                    _updateAnchorDate(DateTime.now());
                  }),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: Text(localizations.month),
                  selected: _reportType == ReportType.month,
                  onSelected: (val) => setState(() {
                    _reportType = ReportType.month;
                    _updateAnchorDate(DateTime.now());
                  }),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: Text(localizations.year),
                  selected: _reportType == ReportType.year,
                  onSelected: (val) => setState(() {
                    _reportType = ReportType.year;
                    _updateAnchorDate(DateTime.now());
                  }),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: Text(localizations.custom),
                  selected: _reportType == ReportType.custom,
                  onSelected: (val) => _selectCustomRange(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // --- Bar Chart ---
          _buildBarChart(),
          const SizedBox(height: 16),

          // --- Period Navigator ---
          if (_reportType != ReportType.custom)
            Row(
              children: [
                IconButton(
                  onPressed: _prevPeriod,
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      _getPeriodLabel(),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _nextPeriod,
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          const SizedBox(height: 12),

          // --- Summary ---
          Card(
            margin: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Row(
                children: [
                  Expanded(
                    child: _smallStat(
                      localizations.income,
                      income,
                      Colors.green,
                    ),
                  ),
                  const VerticalDivider(),
                  Expanded(
                    child: _smallStat(
                      localizations.expense,
                      expense,
                      Colors.red,
                    ),
                  ),
                  const VerticalDivider(),
                  Expanded(
                    child: _smallStat(
                      localizations.balance,
                      income - expense,
                      Colors.blue,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // --- Budgets ---
          if (categoriesWithBudget.isNotEmpty) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  localizations.budgetStatus,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (categoriesWithBudget.length > 3)
                  TextButton(
                    onPressed: () {
                      showModalBottomSheet(
                        context: context,
                        builder: (ctx) => Container(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                localizations.allBudgets,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Expanded(
                                child: ListView(
                                  children: categoriesWithBudget.map((catId) {
                                    return _buildBudgetProgress(
                                      catId,
                                      totals[catId]!,
                                      widget.budgetMap[catId]!,
                                    );
                                  }).toList(),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                    child: Text(localizations.viewAll),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: topBudgets.map((catId) {
                    return _buildBudgetProgress(
                      catId,
                      totals[catId]!,
                      widget.budgetMap[catId]!,
                    );
                  }).toList(),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],

          // --- Pie Chart ---
          SizedBox(
            height: 220,
            child: totalExpense == 0
                ? Center(
                    child: Text(
                      localizations.noSpending,
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  )
                : Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: PieChart(
                          PieChartData(
                            pieTouchData: PieTouchData(
                              touchCallback:
                                  (FlTouchEvent event, pieTouchResponse) {
                                    if (!event.isInterestedForInteractions ||
                                        pieTouchResponse == null ||
                                        pieTouchResponse.touchedSection ==
                                            null) {
                                      return;
                                    }
                                    if (event is FlTapUpEvent) {
                                      final index = pieTouchResponse
                                          .touchedSection!
                                          .touchedSectionIndex;
                                      if (index >= 0 && index < totals.length) {
                                        final entry = totals.entries
                                            .toList()[index];
                                        final cat =
                                            widget.categoryMap[entry.key] ??
                                            widget.fallbackCategory;
                                        _showTransactionDetail(
                                          cat.title,
                                          entry.key,
                                        );
                                      }
                                    }
                                  },
                            ),
                            sections: totals.entries.map((e) {
                              final cat =
                                  widget.categoryMap[e.key] ??
                                  widget.fallbackCategory;
                              return PieChartSectionData(
                                value: e.value,
                                color: cat.color,
                                title:
                                    '${(e.value / totalExpense * 100).toStringAsFixed(0)}%',
                                radius: 50,
                                titleStyle: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              );
                            }).toList(),
                            sectionsSpace: 2,
                            centerSpaceRadius: 30,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 3,
                        child: ListView(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          children:
                              (totals.entries.toList()..sort(
                                    (a, b) => b.value.compareTo(a.value),
                                  ))
                                  .map((e) {
                                    final cat =
                                        widget.categoryMap[e.key] ??
                                        widget.fallbackCategory;
                                    return InkWell(
                                      onTap: () => _showTransactionDetail(
                                        cat.title,
                                        e.key,
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 4.0,
                                        ),
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 12,
                                              height: 12,
                                              decoration: BoxDecoration(
                                                color: cat.color,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                cat.title,
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              NumberFormat.compact().format(
                                                e.value,
                                              ),
                                              style: const TextStyle(
                                                fontSize: 13,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  })
                                  .toList(),
                        ),
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              OutlinedButton.icon(
                onPressed: _isExporting ? null : _exportToCSV,
                icon: _isExporting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.download_outlined),
                label: Text(
                  _isExporting
                      ? localizations.exporting
                      : localizations.exportCSV,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _smallStat(String label, double value, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: Theme.of(context).textTheme.bodySmall?.color,
          ),
        ),
        const SizedBox(height: 6),
        FittedBox(
          child: Text(
            NumberFormat.compact().format(value),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}
