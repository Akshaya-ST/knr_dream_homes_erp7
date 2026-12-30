import 'package:flutter/material.dart';
import '../../data/app_state.dart';
import '../../data/project_forecast_api.dart';

class ProjectCompletionForecastScreen extends StatefulWidget {
  const ProjectCompletionForecastScreen({super.key});

  @override
  State<ProjectCompletionForecastScreen> createState() =>
      _ProjectCompletionForecastScreenState();
}

class _ProjectCompletionForecastScreenState
    extends State<ProjectCompletionForecastScreen> {
  final _api = ProjectForecastApi();
  bool loading = false;
  String? error;
  List<Map<String, dynamic>> rows = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (loading) return;
    setState(() { loading = true; error = null; });
    try {
      await appState.refreshProjectsRemote();
      final projects = List<Map<String, dynamic>>.from(appState.remoteProjects);
      final results = <Map<String, dynamic>>[];
      final failures = <String>[];
      for (final project in projects) {
        final id = project['id']?.toString() ?? '';
        if (id.isEmpty) continue;
        try {
          results.add(await _api.getForecast(id));
        } catch (e) {
          failures.add('${project['name'] ?? id}: $e');
        }
        if (!mounted) return;
      }
      rows = results;
      if (failures.isNotEmpty) {
        error = '${failures.length} project forecast(s) could not be loaded. Check project-view permission and backend availability.';
      } else if (results.isEmpty && projects.isEmpty) {
        error = 'No projects are available for forecasting.';
      }
    } catch (e) {
      error = 'Unable to load completion forecasts: $e';
    } finally {
      if (mounted) setState(() { loading = false; });
    }
  }

  String _date(dynamic value) {
    if (value == null || value.toString().isEmpty) return 'Not available';
    final parsed = DateTime.tryParse(value.toString());
    return parsed == null ? value.toString() : '${parsed.day.toString().padLeft(2, '0')}-${parsed.month.toString().padLeft(2, '0')}-${parsed.year}';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Project Completion Forecast'),
      actions: [IconButton(onPressed: loading ? null : _load, icon: const Icon(Icons.refresh))]),
    body: RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: const EdgeInsets.all(16), children: [
        if (loading) const LinearProgressIndicator(),
        if (error != null) Card(child: ListTile(
          leading: const Icon(Icons.info_outline), title: Text(error!),
          trailing: IconButton(onPressed: loading ? null : _load, icon: const Icon(Icons.refresh)))),
        const Card(child: Padding(
          padding: EdgeInsets.all(12),
          child: Text('Forecasts are indicative planning estimates based on recorded stage or milestone progress. They are not guaranteed completion dates.'),
        )),
        if (rows.isEmpty && !loading && error == null)
          const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('No forecast data available.'))),
        ...rows.map((row) {
          final progress = (row['progressPercent'] as num?)?.toDouble() ?? 0;
          final delay = (row['projectedDelayDays'] as num?)?.toInt() ?? 0;
          final confidence = row['confidence']?.toString() ?? 'LOW';
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(row['projectName']?.toString() ?? row['projectId']?.toString() ?? 'Project',
                  style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 10),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text('Progress: ${progress.toStringAsFixed(1)}%'),
                  Text('Confidence: $confidence'),
                ]),
                const SizedBox(height: 6),
                LinearProgressIndicator(value: (progress / 100).clamp(0.0, 1.0)),
                const SizedBox(height: 12),
                _detail('Baseline finish', _date(row['baselineFinishDate'])),
                _detail('Forecast finish', _date(row['forecastFinishDate'])),
                _detail('Projected variance', delay > 0 ? '$delay days later' : delay < 0 ? '${delay.abs()} days earlier' : 'On baseline / unavailable'),
                _detail('Overdue milestones', '${row['overdueMilestones'] ?? 0}'),
                _detail('Completed milestones', '${row['completedMilestones'] ?? 0} / ${row['milestoneCount'] ?? 0}'),
                _detail('Forecast method', row['forecastMethod']?.toString() ?? 'Unavailable'),
                const Divider(height: 22),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text('Delay risk: ${row['delayRiskLevel'] ?? 'INSUFFICIENT_DATA'}',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text('Score: ${row['delayRiskScore'] ?? 0}/100'),
                ]),
                const SizedBox(height: 5),
                LinearProgressIndicator(
                  value: (((row['delayRiskScore'] as num?)?.toDouble() ?? 0) / 100).clamp(0.0, 1.0),
                  backgroundColor: Colors.grey.shade200,
                ),
                const SizedBox(height: 8),
                if ((row['delayRiskIndicators'] as List<dynamic>? ?? []).isEmpty)
                  const Text('No delay indicators were identified from the available project records.',
                    style: TextStyle(fontSize: 12)),
                ...((row['delayRiskIndicators'] as List<dynamic>? ?? []).map((item) {
                  final indicator = item is Map ? item : <String, dynamic>{};
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Icon(Icons.warning_amber_rounded, size: 18),
                      const SizedBox(width: 7),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(indicator['title']?.toString() ?? 'Risk indicator',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text(indicator['explanation']?.toString() ?? '',
                          style: Theme.of(context).textTheme.bodySmall),
                      ])),
                    ]),
                  );
                })),
                const SizedBox(height: 8),
                Text(row['caveat']?.toString() ?? '',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey[700])),
              ]),
            ),
          );
        }),
      ]),
    ),
  );

  Widget _detail(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(child: Text(label)),
      const SizedBox(width: 12),
      Flexible(child: Text(value, textAlign: TextAlign.end,
        style: const TextStyle(fontWeight: FontWeight.w600))),
    ]),
  );
}
