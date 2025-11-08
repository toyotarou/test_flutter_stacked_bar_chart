import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '積み上げ棒（Map<int, Map<String,int>>／3〜5桁／0スキップ）',
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.indigo),
      home: const CategoryBarPage(),
    );
  }
}

class CategoryBarPage extends StatelessWidget {
  const CategoryBarPage({super.key});

  // ===== カテゴリ（編集OK／順序が積み上げ順になる） =====
  static const List<String> categories = <String>[
    '食費',
    '交通費',
    '遊興費',
    'クレジット',
    '交際費',
    '光熱費',
    '通信費',
    '医療費',
    '教育費',
    'その他',
  ];

  // カテゴリごとの色
  static const List<Color> palette = <Color>[
    Color(0xFF8E24AA),
    Color(0xFFFFA726),
    Color(0xFF66BB6A),
    Color(0xFF42A5F5),
    Color(0xFFEF5350),
    Color(0xFFEC407A),
    Color(0xFF26A69A),
    Color(0xFFFFEE58),
    Color(0xFFAB47BC),
    Color(0xFF9E9E9E),
  ];

  // =========================================================
  // 💡 データ本体： {1: {'食費': 12345, '交通費': 0, ...}, 2: {...}, ...}
  static final Map<int, Map<String, int>> monthlyData = _generateMonthlyData();

  /// 12ヶ月分のカテゴリデータを自動生成
  static Map<int, Map<String, int>> _generateMonthlyData() {
    final math.Random rnd = math.Random(42);
    final Map<int, Map<String, int>> map = <int, Map<String, int>>{};

    for (int month = 1; month <= 12; month++) {
      final Map<String, int> inner = <String, int>{};

      for (final String cat in categories) {
        final bool isZero = rnd.nextDouble() < 0.2; // 20%で0
        final int val = isZero ? 0 : (100 + rnd.nextInt(99900)); // 3〜5桁
        inner[cat] = val;
      }

      map[month] = inner;
    }

    return map;
  }

  // ignore: always_specify_types
  static final List<String> months = List.generate(12, (int i) => '${i + 1}月');

  /// グラフ用データ生成
  List<BarChartGroupData> _buildGroups() {
    final List<BarChartGroupData> groups = <BarChartGroupData>[];

    for (int month = 1; month <= 12; month++) {
      final Map<String, int> data = monthlyData[month]!;
      double cursor = 0;
      final List<BarChartRodStackItem> stack = <BarChartRodStackItem>[];

      for (int i = 0; i < categories.length; i++) {
        final String cat = categories[i];
        final double val = (data[cat] ?? 0).toDouble();
        if (val > 0) {
          stack.add(BarChartRodStackItem(cursor, cursor + val, palette[i]));
          cursor += val;
        }
      }

      groups.add(
        BarChartGroupData(
          x: month - 1,
          groupVertically: true,
          barRods: <BarChartRodData>[
            BarChartRodData(toY: cursor, rodStackItems: stack, borderRadius: BorderRadius.zero, width: 18),
          ],
        ),
      );
    }

    return groups;
  }

  double get _maxY {
    double maxVal = 0;
    for (final Map<String, int> m in monthlyData.values) {
      final int total = m.values.fold(0, (int p, int v) => p + v);
      if (total > maxVal) {
        maxVal = total.toDouble();
      }
    }
    return maxVal * 1.15; // 余白
  }

  // X軸（月）
  Widget _bottomTitles(double v, TitleMeta meta) {
    final int idx = v.toInt();
    if (idx < 0 || idx >= months.length) {
      return const SizedBox.shrink();
    }
    return SideTitleWidget(
      axisSide: meta.axisSide,
      space: 6,
      child: Text(months[idx], style: const TextStyle(fontSize: 11)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<BarChartGroupData> groups = _buildGroups();

    return Scaffold(
      appBar: AppBar(title: const Text('積み上げ棒（Map<int, Map<String,int>>／3〜5桁）')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            children: <Widget>[
              const _Legend.fixed(labels: categories, colors: palette),
              const SizedBox(height: 12),
              Expanded(
                child: Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 24, 12),
                    child: BarChart(
                      BarChartData(
                        maxY: _maxY,
                        barGroups: groups,
                        gridData: FlGridData(
                          drawVerticalLine: false,
                          getDrawingHorizontalLine: (double v) => FlLine(
                            color: Theme.of(context).colorScheme.outlineVariant.withOpacity(0.6),
                            strokeWidth: 1,
                          ),
                        ),
                        titlesData: FlTitlesData(
                          topTitles: const AxisTitles(),
                          rightTitles: const AxisTitles(),
                          leftTitles: const AxisTitles(),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 28,
                              interval: 1,
                              getTitlesWidget: _bottomTitles,
                            ),
                          ),
                        ),
                        barTouchData: BarTouchData(
                          enabled: true,
                          touchTooltipData: BarTouchTooltipData(
                            fitInsideHorizontally: true,
                            fitInsideVertically: true,
                            tooltipMargin: 8,
                            getTooltipItem:
                                (BarChartGroupData group, int groupIndex, BarChartRodData rod, int rodIndex) {
                                  final int month = groupIndex + 1;
                                  final Map<String, int> data = monthlyData[month]!;
                                  final List<MapEntry<String, int>> nonZero = data.entries
                                      .where((MapEntry<String, int> e) => e.value > 0)
                                      .toList();
                                  final int total = nonZero.fold(0, (int p, MapEntry<String, int> e) => p + e.value);
                                  final StringBuffer buf = StringBuffer()
                                    ..writeln(months[groupIndex])
                                    ..writeln('──────────────');
                                  for (final MapEntry<String, int> e in nonZero) {
                                    buf.writeln('${e.key}: ${e.value}');
                                  }
                                  buf.writeln('──────────────');
                                  buf.writeln('合計: $total');
                                  return BarTooltipItem(buf.toString(), const TextStyle(color: Colors.white));
                                },
                          ),
                        ),
                      ),
                      swapAnimationDuration: const Duration(milliseconds: 250),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 固定順凡例
class _Legend extends StatelessWidget {
  const _Legend.fixed({required this.labels, required this.colors});

  final List<String> labels;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 12,
      runSpacing: 8,
      // ignore: always_specify_types
      children: List.generate(labels.length, (int i) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(width: 14, height: 14, color: colors[i]),
            const SizedBox(width: 6),
            Text(labels[i]),
          ],
        );
      }),
    );
  }
}
