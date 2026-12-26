import 'package:easyweather_v2/data/model/weather_alert.dart';
import 'package:flutter/material.dart';

class AlertBanner extends StatelessWidget {
  const AlertBanner({super.key, required this.alerts});

  final List<WeatherAlert> alerts;

  @override
  Widget build(BuildContext context) {
    if (alerts.isEmpty) return const SizedBox.shrink();
    return Column(
      children: [
        for (final alert in alerts.take(3))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _AlertCard(alert: alert),
          ),
      ],
    );
  }
}

class _AlertCard extends StatelessWidget {
  const _AlertCard({required this.alert});

  final WeatherAlert alert;

  @override
  Widget build(BuildContext context) {
    final color = _parseColor(alert.colorHex);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _showDetails(context),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: color.withOpacity(0.9)),
            color: color.withOpacity(0.18),
          ),
          child: Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: color, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Aviso INMET: ${alert.title}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      '${alert.severity} · ${alert.startLabel} até ${alert.endLabel}',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.white70),
            ],
          ),
        ),
      ),
    );
  }

  void _showDetails(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF1B1233),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  alert.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  alert.severity,
                  style: TextStyle(color: _parseColor(alert.colorHex)),
                ),
                const SizedBox(height: 12),
                Text(
                  'Vigência: ${alert.startLabel} até ${alert.endLabel}',
                  style: const TextStyle(color: Colors.white70),
                ),
                if (alert.states.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Área: ${alert.states}',
                    style: const TextStyle(color: Colors.white70),
                  ),
                ],
                if ((alert.risks ?? '').isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'Riscos',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(alert.risks!, style: const TextStyle(color: Colors.white70)),
                ],
                if ((alert.instructions ?? '').isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'Instruções',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    alert.instructions!,
                    style: const TextStyle(color: Colors.white70),
                  ),
                ],
                const SizedBox(height: 12),
                const Text(
                  'Fonte: INMET — Aviso Meteorológico',
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Color _parseColor(String hex) {
    final cleaned = hex.replaceAll('#', '');
    if (cleaned.length == 6) {
      return Color(int.parse('FF$cleaned', radix: 16));
    }
    return Colors.amber;
  }
}
