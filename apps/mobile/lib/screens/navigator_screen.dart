import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../controllers/mode_controller.dart';
import '../core/theme.dart';

class _CampusNode {
  const _CampusNode({
    required this.name,
    required this.moduleId,
    required this.angleDeg,
    required this.radiusFactor,
    required this.tag,
  });

  final String name;
  final String moduleId;
  final double angleDeg;
  final double radiusFactor;
  final String tag;
}

class NavigatorScreen extends ConsumerStatefulWidget {
  const NavigatorScreen({super.key});

  @override
  ConsumerState<NavigatorScreen> createState() => _NavigatorScreenState();
}

class _NavigatorScreenState extends ConsumerState<NavigatorScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _sweepCtrl;
  _CampusNode? _selected;

  static const _dayNodes = [
    _CampusNode(name: 'North 24x7 Pharmacy', moduleId: 'medical_shops', angleDeg: 35, radiusFactor: 0.62, tag: '350m'),
    _CampusNode(name: 'Main Gate Cab Stand', moduleId: 'cab_share', angleDeg: 135, radiusFactor: 0.78, tag: 'Gate 1'),
    _CampusNode(name: 'Backgate Chai & Eats', moduleId: 'places_to_eat', angleDeg: 225, radiusFactor: 0.56, tag: '400m'),
    _CampusNode(name: 'Central Library & PYQs', moduleId: 'pyqs_notes', angleDeg: 310, radiusFactor: 0.36, tag: 'Core'),
    _CampusNode(name: 'Security SOS Desk', moduleId: 'important_contacts', angleDeg: 90, radiusFactor: 0.42, tag: '24x7'),
  ];

  static const _nightNodes = [
    _CampusNode(name: 'Skyview Terrace Afterhours', moduleId: 'house_parties', angleDeg: 48, radiusFactor: 0.72, tag: 'RSVP'),
    _CampusNode(name: 'Prism Underground Guestlist', moduleId: 'clubbing_guestlist', angleDeg: 195, radiusFactor: 0.80, tag: 'Pulse'),
    _CampusNode(name: 'Night Canteen & Maggi', moduleId: 'places_to_eat', angleDeg: 280, radiusFactor: 0.48, tag: '3:30 AM'),
    _CampusNode(name: '24x7 Gate Security Escort', moduleId: 'important_contacts', angleDeg: 115, radiusFactor: 0.35, tag: 'SOS'),
  ];

  @override
  void initState() {
    super.initState();
    _sweepCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    )..repeat();
  }

  @override
  void dispose() {
    _sweepCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isNight = ref.watch(modeControllerProvider).isNightMode;
    final nodes = isNight ? _nightNodes : _dayNodes;
    final activeNode = nodes.contains(_selected) ? _selected! : nodes.first;
    final accent = isNight ? AppTheme.neonPink : AppTheme.dayPrimary;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isNight ? 'Night Radar' : 'Campus Navigator',
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isNight
                ? 'Live afterhours hotspots & safety pins in Obsidian Night Mode.'
                : 'Tap any beacon on the radar to jump directly to verified campus spots.',
            style: TextStyle(
              fontSize: 12.5,
              color: isNight ? const Color(0xFFA1A1AA) : AppTheme.dayMuted,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: LayoutBuilder(
                  builder: (ctx, constraints) {
                    final size = math.min(constraints.maxWidth, constraints.maxHeight);
                    final radius = size / 2;
                    final center = Offset(constraints.maxWidth / 2, constraints.maxHeight / 2);

                    return Stack(
                      children: [
                        Center(
                          child: AnimatedBuilder(
                            animation: _sweepCtrl,
                            builder: (_, __) => CustomPaint(
                              size: Size(size, size),
                              painter: _RadarPainter(
                                sweepRadians: _sweepCtrl.value * 2 * math.pi,
                                isNight: isNight,
                              ),
                            ),
                          ),
                        ),
                        ...nodes.map((node) {
                          final rad = node.angleDeg * math.pi / 180;
                          final dx = center.dx + math.cos(rad) * radius * 0.82 * node.radiusFactor;
                          final dy = center.dy + math.sin(rad) * radius * 0.82 * node.radiusFactor;
                          final isSelected = activeNode.name == node.name;

                          return Positioned(
                            left: dx - 28,
                            top: dy - 16,
                            child: GestureDetector(
                              onTap: () => setState(() => _selected = node),
                              child: Container(
                                width: 56,
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(999),
                                  color: isSelected
                                      ? accent
                                      : (isNight ? AppTheme.obsidianElevated : Colors.white),
                                  border: Border.all(color: accent, width: 1.5),
                                  boxShadow: [
                                    BoxShadow(
                                      color: accent.withValues(alpha: isNight ? 0.35 : 0.14),
                                      blurRadius: 10,
                                    ),
                                  ],
                                ),
                                child: Text(
                                  node.tag,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                    color: isSelected
                                        ? Colors.white
                                        : (isNight ? Colors.white : AppTheme.dayInk),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          activeNode.name,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Range: ${activeNode.tag}',
                          style: TextStyle(
                            fontSize: 12,
                            color: isNight ? const Color(0xFFA1A1AA) : AppTheme.dayMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  FilledButton(
                    onPressed: () => context.push('/module/${activeNode.moduleId}'),
                    style: FilledButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                    ),
                    child: const Text('Open'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  _RadarPainter({required this.sweepRadians, required this.isNight});

  final double sweepRadians;
  final bool isNight;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = (math.min(size.width, size.height) / 2) * 0.9;

    final baseColor = isNight ? AppTheme.neonPink : AppTheme.dayPrimary;
    final bgPaint = Paint()
      ..color = isNight ? const Color(0xFF0E0E14) : const Color(0xFFF1F6FE);
    canvas.drawCircle(center, maxR, bgPaint);

    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = baseColor.withValues(alpha: isNight ? 0.24 : 0.18);

    for (final factor in [0.33, 0.66, 1.0]) {
      canvas.drawCircle(center, maxR * factor, ringPaint);
    }

    canvas.drawLine(
      Offset(center.dx - maxR, center.dy),
      Offset(center.dx + maxR, center.dy),
      ringPaint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - maxR),
      Offset(center.dx, center.dy + maxR),
      ringPaint,
    );

    final sweepPaint = Paint()
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: math.pi / 2.4,
        colors: [
          baseColor.withValues(alpha: 0.0),
          baseColor.withValues(alpha: isNight ? 0.30 : 0.18),
        ],
        transform: GradientRotation(sweepRadians),
      ).createShader(Rect.fromCircle(center: center, radius: maxR));

    canvas.drawCircle(center, maxR, sweepPaint);

    final centerDot = Paint()..color = baseColor;
    canvas.drawCircle(center, 5, centerDot);
  }

  @override
  bool shouldRepaint(covariant _RadarPainter oldDelegate) =>
      oldDelegate.sweepRadians != sweepRadians || oldDelegate.isNight != isNight;
}
