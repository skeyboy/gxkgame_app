import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gxk_contracts/gxk_contracts.dart';
import '../state/admin_providers.dart';
import '../widgets/admin_scaffold.dart';
import '../widgets/admin_widgets.dart';
import 'package:gxk_ui/gxk_ui.dart';

/// `/admin/statistics` — 7 / 30 / 90 / 180 / 365 day overview and daily series.
@RoutePage()
class AdminStatisticsPage extends ConsumerStatefulWidget {
  const AdminStatisticsPage({super.key, this.days = 7});

  final int days;

  @override
  ConsumerState<AdminStatisticsPage> createState() => _AdminStatisticsPageState();
}

class _AdminStatisticsPageState extends ConsumerState<AdminStatisticsPage> {
  late int _days = widget.days;

  @override
  void didUpdateWidget(covariant AdminStatisticsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.days != widget.days) setState(() => _days = widget.days);
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<AdminStatistics> stats = ref.watch(adminStatisticsProvider(_days));
    return AdminPageFrame(
      title: '数据统计',
      child: ListView(
        children: <Widget>[
          AdminPageHeader(
            title: '数据统计',
            subtitle: '昨日概览与近 N 天打卡 / 抽奖 / 注册 / 下载趋势',
            actions: <Widget>[
              for (final int days in const <int>[7, 30, 90, 180, 365])
                FilterChip(
                  visualDensity: VisualDensity.compact,
                  label: Text('$days 天'),
                  selected: _days == days,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _days = days),
                ),
            ],
          ),
          stats.when(
            loading: () => const Padding(padding: EdgeInsets.all(32), child: GxkLoadingView()),
            error: (Object error, _) => Padding(
              padding: const EdgeInsets.all(24),
              child: GxkErrorView(message: adminFailureText(error)),
            ),
            data: (AdminStatistics value) => Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: <Widget>[
                      GxkStatChip(
                        label: '打卡人数',
                        value: '${value.checkinUsers}',
                        icon: Icons.event_available_outlined,
                      ),
                      GxkStatChip(
                        label: '抽奖次数',
                        value: '${value.lotteryCount}',
                        icon: Icons.casino_outlined,
                      ),
                      GxkStatChip(
                        label: '注册人数',
                        value: '${value.registerUsers}',
                        icon: Icons.person_add_outlined,
                      ),
                      GxkStatChip(
                        label: '下载次数',
                        value: '${value.downloadCount}',
                        icon: Icons.download_outlined,
                      ),
                    ],
                  ),
                ),
                AdminSectionCard(
                  title: '每日打卡 / 下载趋势（$_days 天）',
                  child: _DailySeriesChart(
                    checkins: value.dailyCheckins,
                    downloads: value.dailyDownloads,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Lightweight two-series bar chart without third-party chart dependencies.
class _DailySeriesChart extends StatelessWidget {
  const _DailySeriesChart({required this.checkins, required this.downloads});

  final List<int> checkins;
  final List<int> downloads;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    if (checkins.isEmpty && downloads.isEmpty) {
      return const GxkEmptyView(message: '暂无每日统计数据');
    }
    final int length = checkins.length > downloads.length ? checkins.length : downloads.length;
    final int maxValue = <int>[
      ...checkins,
      ...downloads,
      1,
    ].reduce((int a, int b) => a > b ? a : b);
    final double barWidth = length > 60 ? 3 : (length > 30 ? 6 : 12);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            _legend(context, theme.colorScheme.primary, '打卡'),
            const SizedBox(width: 12),
            _legend(context, theme.colorScheme.tertiary, '下载'),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 200,
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final double totalWidth = length * (barWidth * 2 + 4);
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: totalWidth < constraints.maxWidth ? constraints.maxWidth : totalWidth,
                  child: CustomPaint(
                    painter: _SeriesPainter(
                      checkins: checkins,
                      downloads: downloads,
                      maxValue: maxValue,
                      barWidth: barWidth,
                      checkinColor: theme.colorScheme.primary,
                      downloadColor: theme.colorScheme.tertiary,
                      baselineColor: theme.dividerColor,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _legend(BuildContext context, Color color, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      Container(width: 10, height: 10, color: color),
      const SizedBox(width: 4),
      Text(label, style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}

class _SeriesPainter extends CustomPainter {
  _SeriesPainter({
    required this.checkins,
    required this.downloads,
    required this.maxValue,
    required this.barWidth,
    required this.checkinColor,
    required this.downloadColor,
    required this.baselineColor,
  });

  final List<int> checkins;
  final List<int> downloads;
  final int maxValue;
  final double barWidth;
  final Color checkinColor;
  final Color downloadColor;
  final Color baselineColor;

  @override
  void paint(Canvas canvas, Size size) {
    final double baseline = size.height - 20;
    final Paint basePaint = Paint()..color = baselineColor;
    canvas.drawLine(Offset(0, baseline), Offset(size.width, baseline), basePaint);

    final Paint checkinPaint = Paint()..color = checkinColor;
    final Paint downloadPaint = Paint()..color = downloadColor;
    final int length = checkins.length > downloads.length ? checkins.length : downloads.length;
    for (int i = 0; i < length; i++) {
      final double x = i * (barWidth * 2 + 4);
      final double checkinH = (i < checkins.length ? checkins[i] : 0) / maxValue * (baseline - 12);
      final double downloadH =
          (i < downloads.length ? downloads[i] : 0) / maxValue * (baseline - 12);
      if (checkinH > 0) {
        canvas.drawRect(Rect.fromLTWH(x, baseline - checkinH, barWidth, checkinH), checkinPaint);
      }
      if (downloadH > 0) {
        canvas.drawRect(
          Rect.fromLTWH(x + barWidth + 1, baseline - downloadH, barWidth, downloadH),
          downloadPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SeriesPainter oldDelegate) =>
      oldDelegate.checkins != checkins ||
      oldDelegate.downloads != downloads ||
      oldDelegate.maxValue != maxValue;
}
