import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

void main() {
  runApp(const AranximetroApp());
}

class AranximetroApp extends StatelessWidget {
  const AranximetroApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Aranxímetro',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true).copyWith(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xFF0B0C15),
      ),
      home: const SpeedometerScreen(),
    );
  }
}

class SpeedometerScreen extends StatefulWidget {
  const SpeedometerScreen({super.key});

  @override
  State<SpeedometerScreen> createState() => _SpeedometerScreenState();
}

class _SpeedometerScreenState extends State<SpeedometerScreen> {
  static const double _maxSpeed = 240.0;

  double _speedKmh = 0.0;
  double _maxSpeedRecorded = 0.0;
  final List<double> _speeds = [];
  String _status = 'Iniciando...';
  Position? _position;
  StreamSubscription<Position>? _positionStream;
  bool _isTracking = true;

  @override
  void initState() {
    super.initState();
    _initLocation();
  }

  Future<void> _initLocation() async {
    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.deniedForever) {
      setState(() => _status = 'Permiso denegado permanentemente');
      return;
    }

    if (permission != LocationPermission.whileInUse &&
        permission != LocationPermission.always) {
      setState(() => _status = 'Permiso de ubicación denegado');
      return;
    }

    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      setState(() => _status = 'GPS desactivado');
      return;
    }

    _startStream();
  }

  void _startStream() {
    const locationSettings = LocationSettings(
      accuracy: LocationAccuracy.bestForNavigation,
      distanceFilter: 0,
    );

    setState(() {
      _status = 'Listo';
      _isTracking = true;
    });

    _positionStream?.cancel();
    _positionStream = Geolocator.getPositionStream(
      locationSettings: locationSettings,
    ).listen(
      _onPosition,
      onError: (error) => setState(() => _status = 'Error GPS: $error'),
    );
  }

  void _onPosition(Position position) {
    final speed = position.speed < 0 ? 0.0 : position.speed;
    final speedKmh = speed * 3.6;

    _speeds.add(speedKmh);
    if (_speeds.length > 50) _speeds.removeAt(0);

    final avg = _speeds.isEmpty
        ? 0.0
        : _speeds.reduce((a, b) => a + b) / _speeds.length;

    if (speedKmh > _maxSpeedRecorded) _maxSpeedRecorded = speedKmh;

    setState(() {
      _speedKmh = speedKmh;
      _position = position;
      _status = 'Listo';
    });
  }

  void _toggleTracking() {
    if (_isTracking) {
      _positionStream?.pause();
      setState(() {
        _isTracking = false;
        _status = 'Pausado';
      });
    } else {
      _positionStream?.resume();
      setState(() => _isTracking = true);
    }
  }

  @override
  void dispose() {
    _positionStream?.cancel();
    super.dispose();
  }

  Color _getColorForSpeed(double speed) {
    if (speed < 40) return const Color(0xFF4ADE80);
    if (speed < 80) return const Color(0xFFFACC15);
    if (speed < 120) return const Color(0xFFFB923C);
    return const Color(0xFFF87171);
  }

  double get _averageSpeed => _speeds.isEmpty
      ? 0.0
      : _speeds.reduce((a, b) => a + b) / _speeds.length;

  @override
  Widget build(BuildContext context) {
    final themeColor = _getColorForSpeed(_speedKmh);
    final size = MediaQuery.of(context).size;
    final dialSize = math.min(size.width, size.height * 0.55);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Aranxímetro',
          style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          children: [
            SizedBox(
              width: dialSize,
              height: dialSize,
              child: CustomPaint(
                painter: _SpeedometerPainter(
                  speed: _speedKmh,
                  maxSpeed: _maxSpeed,
                  color: themeColor,
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _speedKmh.toStringAsFixed(1),
                        style: const TextStyle(
                          fontSize: 64,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          height: 1,
                        ),
                      ),
                      Text(
                        'km/h',
                        style: TextStyle(
                          fontSize: 18,
                          color: themeColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: themeColor.withOpacity(0.15),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: themeColor.withOpacity(0.5)),
              ),
              child: Text(
                _status,
                style: TextStyle(
                  color: themeColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    _buildMetricsGrid(),
                    const SizedBox(height: 16),
                    _buildDetailCard(),
                    const SizedBox(height: 80),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _toggleTracking,
        icon: Icon(_isTracking ? Icons.pause : Icons.play_arrow),
        label: Text(_isTracking ? 'Pausar' : 'Reanudar'),
        backgroundColor: themeColor,
        foregroundColor: Colors.black,
      ),
    );
  }

  Widget _buildMetricsGrid() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth > 500 ? 4 : 2;
        return GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.4,
          children: [
            _MetricTile(
              label: 'Máx.',
              value: _maxSpeedRecorded.toStringAsFixed(1),
              unit: 'km/h',
            ),
            _MetricTile(
              label: 'Promedio',
              value: _averageSpeed.toStringAsFixed(1),
              unit: 'km/h',
            ),
            _MetricTile(
              label: 'Precisión',
              value: _position?.accuracy.toStringAsFixed(1) ?? '--',
              unit: 'm',
            ),
            _MetricTile(
              label: 'Altitud',
              value: _position?.altitude.toStringAsFixed(1) ?? '--',
              unit: 'm',
            ),
          ],
        );
      },
    );
  }

  Widget _buildDetailCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Coordenadas',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.white70,
            ),
          ),
          const SizedBox(height: 8),
          _DetailRow('Latitud', _position?.latitude.toStringAsFixed(6) ?? '--'),
          _DetailRow('Longitud', _position?.longitude.toStringAsFixed(6) ?? '--'),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;
  final String unit;

  const _MetricTile({
    required this.label,
    required this.value,
    required this.unit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: Colors.white54),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
          Text(
            unit,
            style: const TextStyle(fontSize: 11, color: Colors.white38),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.white54)),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _SpeedometerPainter extends CustomPainter {
  final double speed;
  final double maxSpeed;
  final Color color;

  _SpeedometerPainter({
    required this.speed,
    required this.maxSpeed,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 28;
    const startAngle = math.pi * 0.75;
    const sweepAngle = math.pi * 1.5;

    final backgroundPaint = Paint()
      ..color = Colors.white12
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * 0.12
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      backgroundPaint,
    );

    final clampedSpeed = speed.clamp(0, maxSpeed);
    final progress = clampedSpeed / maxSpeed;

    final progressPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * 0.12
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle * progress,
      false,
      progressPaint,
    );

    final tickPaint = Paint()
      ..color = Colors.white60
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final textPainter = TextPainter(textDirection: TextDirection.ltr);

    const tickCount = 40;
    for (int i = 0; i <= tickCount; i++) {
      final angle = startAngle + (sweepAngle * (i / tickCount));
      final isMajor = i % 5 == 0;
      final tickLength = isMajor ? radius * 0.08 : radius * 0.04;
      final innerRadius = radius + radius * 0.09;
      final outerRadius = innerRadius + tickLength;

      final inner = center + Offset(math.cos(angle), math.sin(angle)) * innerRadius;
      final outer = center + Offset(math.cos(angle), math.sin(angle)) * outerRadius;

      canvas.drawLine(inner, outer, tickPaint);

      if (isMajor) {
        final value = (maxSpeed * (i / tickCount)).round();
        final textRadius = outerRadius + radius * 0.14;
        final textOffset = center + Offset(math.cos(angle), math.sin(angle)) * textRadius;

        textPainter.text = TextSpan(
          text: '$value',
          style: TextStyle(
            color: Colors.white70,
            fontSize: radius * 0.1,
            fontWeight: FontWeight.w500,
          ),
        );
        textPainter.layout();
        textPainter.paint(
          canvas,
          textOffset - Offset(textPainter.width / 2, textPainter.height / 2),
        );
      }
    }

    final needleAngle = startAngle + (sweepAngle * (clampedSpeed / maxSpeed));
    final needleStart = center - Offset(math.cos(needleAngle), math.sin(needleAngle)) * (radius * 0.2);
    final needleEnd = center + Offset(math.cos(needleAngle), math.sin(needleAngle)) * (radius * 0.92);

    final needlePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(needleStart, needleEnd, needlePaint);
    canvas.drawCircle(center, radius * 0.05, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _SpeedometerPainter oldDelegate) {
    return oldDelegate.speed != speed || oldDelegate.color != color;
  }
}
