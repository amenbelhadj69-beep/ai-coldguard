
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'screens/reception_screen.dart';
import 'screens/products_screen.dart';
import 'screens/product_status_screen.dart';

void main() {
  runApp(const ColdGuardApp());
}

class ColdGuardApp extends StatelessWidget {
  const ColdGuardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'AI COLDGUARD',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF4F7FA),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF147D92),
          brightness: Brightness.light,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selectedIndex = 0;

  final List<Widget> pages = const [
    DashboardPage(),
    ProductsScreen(),
    ReceptionScreen(),
    ProductHistoryScreen(),
    ProductStatusScreen(),
  ];

  final List<String> titles = [
    'Dashboard',
    'Products',
    'Recognition',
    'Product History',
    'Product Status',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF123B50),
        foregroundColor: Colors.white,
        title: Text(
          'AI COLDGUARD - ${titles[selectedIndex]}',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
            fontSize: 17,
          ),
        ),
      ),
      body: IndexedStack(
        index: selectedIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            selectedIndex = index;
          });
        },
        backgroundColor: Colors.white,
        indicatorColor:
            const Color(0xFF147D92).withOpacity(0.15),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2),
            label: 'Products',
          ),
          NavigationDestination(
            icon: Icon(Icons.camera_alt_outlined),
            selectedIcon: Icon(Icons.camera_alt),
            label: 'Recognition',
          ),
          NavigationDestination(
            icon: Icon(Icons.history),
            selectedIcon: Icon(Icons.history),
            label: 'History',
          ),
          NavigationDestination(
            icon: Icon(Icons.thermostat_outlined),
            selectedIcon: Icon(Icons.thermostat),
            label: 'Status',
          ),
        ],
      ),
    );
  }
}

// ======================================================
// DASHBOARD

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  static const String baseUrl = 'http://192.168.1.150:8000';

  List<dynamic> readings = [];
  List<dynamic> incidents = [];

  String selectedSeverity = 'all';
  int selectedPoint = -1;

  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadDashboard();
  }

  Future<void> loadDashboard() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final responses = await Future.wait([
        http.get(Uri.parse('$baseUrl/sensors/readings?limit=20')),
        http.get(Uri.parse('$baseUrl/incidents/')),
      ]);

      if (responses[0].statusCode != 200 ||
          responses[1].statusCode != 200) {
        throw Exception('Unable to retrieve dashboard data.');
      }

      final sensorData = jsonDecode(responses[0].body);
      final incidentData = jsonDecode(responses[1].body);

      if (!mounted) return;

      setState(() {
        readings = List<dynamic>.from(sensorData['readings'] ?? []);
        incidents = List<dynamic>.from(incidentData);
        isLoading = false;
        selectedPoint = -1;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  double? get latestTemperature {
    if (readings.isEmpty) return null;
    return (readings.first['temperature'] as num?)?.toDouble();
  }

  double? get latestHumidity {
    if (readings.isEmpty) return null;
    return (readings.first['humidity'] as num?)?.toDouble();
  }

  int countSeverity(String severity) {
    return incidents.where((incident) =>
        incident['severity'] == severity).length;
  }

  List<dynamic> get filteredIncidents {
    if (selectedSeverity == 'all') return incidents;

    return incidents.where((incident) =>
        incident['severity'] == selectedSeverity).toList();
  }

  void openIncident(dynamic incident) {
    final severity = incident['severity'] ?? 'unknown';

    final color = severity == 'high'
        ? const Color(0xFFC44747)
        : severity == 'medium'
            ? const Color(0xFFD18B35)
            : const Color(0xFF27866A);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 30),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Incident details',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF173B4A),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.10),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        severity.toUpperCase(),
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Incident #${incident['id']}',
                      style: const TextStyle(color: Colors.black54),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _detailLine('Product',
                    incident['product_name'] ?? 'Unknown'),
                _detailLine('Lot',
                    incident['lot_number'] ?? 'Not assigned'),
                _detailLine('Temperature',
                    incident['temperature'] == null
                        ? 'Not recorded'
                        : '${incident['temperature']} °C'),
                _detailLine('Humidity',
                    incident['humidity'] == null
                        ? 'Not recorded'
                        : '${incident['humidity']} %'),
                _detailLine('Recorded at',
                    incident['recorded_at'] ?? 'Unknown'),
                const Divider(height: 28),
                const Text(
                  'Description',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 7),
                Text(incident['description'] ?? 'No description'),
                const SizedBox(height: 18),
                const Text(
                  'Recommended action',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  incident['recommendation'] ?? 'No recommendation',
                  style: const TextStyle(height: 1.5),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _detailLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 115,
            child: Text(
              label,
              style: const TextStyle(color: Colors.black54, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title, {String? subtitle}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Color(0xFF173B4A),
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 12,
                color: Colors.black54,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _metric(String label, double? value, String unit,
      IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: const Color(0xFFE2E8EB)),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: const Color(0xFF16869A), size: 20),
            const SizedBox(height: 14),
            Text(
              value == null ? '--' : '${value.toStringAsFixed(1)}$unit',
              style: const TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.w700,
                color: Color(0xFF173B4A),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                color: Colors.black54,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _incidentFilter(String label, String value) {
    final selected = selectedSeverity == value;

    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      onSelected: (_) {
        setState(() {
          selectedSeverity = value;
        });
      },
      selectedColor: const Color(0xFFDCEDEF),
      backgroundColor: Colors.white,
      side: BorderSide(
        color: selected
            ? const Color(0xFF16869A)
            : const Color(0xFFE2E8EB),
      ),
      labelStyle: TextStyle(
        color: selected
            ? const Color(0xFF126B7B)
            : const Color(0xFF53636A),
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Color _severityColor(String severity) {
    switch (severity) {
      case 'high':
        return const Color(0xFFC44747);
      case 'medium':
        return const Color(0xFFD18B35);
      default:
        return const Color(0xFF27866A);
    }
  }

  Widget _incidentRow(dynamic incident) {
    final severity = incident['severity'] ?? 'low';
    final color = _severityColor(severity);

    return InkWell(
      onTap: () => openIncident(incident),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: const BoxDecoration(
          border: Border(
            bottom: BorderSide(color: Color(0xFFE9EDEF)),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 3,
              height: 43,
              color: color,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    incident['product_name'] ?? 'Unknown product',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF173B4A),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    incident['description'] ?? 'No description',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.black54,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    incident['recorded_at'] ?? '',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Colors.black45,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right, color: color),
          ],
        ),
      ),
    );
  }

  Widget _chart() {
    // API returns newest first; reverse for chronological display.
    final points = readings.reversed.toList();

    if (points.length < 2) {
      return const SizedBox(
        height: 160,
        child: Center(
          child: Text(
            'Not enough readings to display a chart.',
            style: TextStyle(color: Colors.black54),
          ),
        ),
      );
    }

    final temperatures = points
        .map((r) => (r['temperature'] as num).toDouble())
        .toList();

    final selectedReading = selectedPoint >= 0 &&
            selectedPoint < points.length
        ? points[selectedPoint]
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (selectedReading != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              '${(selectedReading['temperature'] as num).toStringAsFixed(1)} °C'
              '   ·   ${selectedReading['recorded_at'] ?? ''}',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Color(0xFF16869A),
              ),
            ),
          )
        else
          const Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: Text(
              'Select a point to inspect its reading',
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
          ),
        SizedBox(
          height: 170,
          width: double.infinity,
          child: GestureDetector(
            onTapDown: (details) {
              final width = context.size?.width ?? 1;
              final x = details.localPosition.dx;
              final index = ((x / width) * (points.length - 1))
                  .round()
                  .clamp(0, points.length - 1);

              setState(() {
                selectedPoint = index;
              });
            },
            child: CustomPaint(
              painter: _TemperatureChartPainter(
                values: temperatures,
                selectedIndex: selectedPoint,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              points.first['recorded_at']?.toString() ?? '',
              style: const TextStyle(fontSize: 10, color: Colors.black45),
            ),
            Text(
              points.last['recorded_at']?.toString() ?? '',
              style: const TextStyle(fontSize: 10, color: Colors.black45),
            ),
          ],
        ),
      ],
    );
  }

  Widget _dashboardContent() {
    return RefreshIndicator(
      onRefresh: loadDashboard,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Overview',
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF173B4A),
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Cold storage monitoring',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: isLoading ? null : loadDashboard,
                icon: const Icon(Icons.refresh),
                tooltip: 'Refresh dashboard',
              ),
            ],
          ),
          const SizedBox(height: 22),

          Row(
            children: [
              _metric('Temperature', latestTemperature, ' °C',
                  Icons.thermostat),
              const SizedBox(width: 12),
              _metric('Humidity', latestHumidity, ' %',
                  Icons.water_drop_outlined),
            ],
          ),
          const SizedBox(height: 28),

          _sectionTitle(
            'Temperature history',
            subtitle: 'Latest ${readings.length} sensor readings',
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: const Color(0xFFE2E8EB)),
              borderRadius: BorderRadius.circular(10),
            ),
            child: _chart(),
          ),
          const SizedBox(height: 28),

          _sectionTitle(
            'Incidents',
            subtitle: '${incidents.length} recorded incidents',
          ),
          Row(
            children: [
              _severitySummary('High', countSeverity('high'),
                  const Color(0xFFC44747)),
              const SizedBox(width: 8),
              _severitySummary('Medium', countSeverity('medium'),
                  const Color(0xFFD18B35)),
              const SizedBox(width: 8),
              _severitySummary('Low', countSeverity('low'),
                  const Color(0xFF27866A)),
            ],
          ),
          const SizedBox(height: 16),

          Wrap(
            spacing: 7,
            children: [
              _incidentFilter('All', 'all'),
              _incidentFilter('High', 'high'),
              _incidentFilter('Medium', 'medium'),
              _incidentFilter('Low', 'low'),
            ],
          ),
          const SizedBox(height: 8),

          if (filteredIncidents.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 25),
              child: Center(
                child: Text(
                  'No incidents in this category.',
                  style: TextStyle(color: Colors.black54),
                ),
              ),
            )
          else
            ...filteredIncidents.take(10).map(_incidentRow),

          const SizedBox(height: 20),
          Text(
            'Showing up to 10 incidents. Pull down to refresh.',
            style: const TextStyle(
              fontSize: 11,
              color: Colors.black45,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _severitySummary(String label, int count, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: const Color(0xFFE2E8EB)),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              count.toString(),
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 3),
            Text(label, style: const TextStyle(fontSize: 11)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7F8),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.cloud_off,
                            size: 38, color: Colors.grey),
                        const SizedBox(height: 12),
                        const Text(
                          'Dashboard data unavailable',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          errorMessage!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 12, color: Colors.black54),
                        ),
                        const SizedBox(height: 14),
                        ElevatedButton(
                          onPressed: loadDashboard,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : _dashboardContent(),
    );
  }
}

class _TemperatureChartPainter extends CustomPainter {
  final List<double> values;
  final int selectedIndex;

  _TemperatureChartPainter({
    required this.values,
    required this.selectedIndex,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;

    const left = 8.0;
    const right = 8.0;
    const top = 15.0;
    const bottom = 15.0;

    final chartWidth = size.width - left - right;
    final chartHeight = size.height - top - bottom;

    final minValue = values.reduce(math.min) - 1;
    final maxValue = values.reduce(math.max) + 1;
    final range = math.max(maxValue - minValue, 1.0);

    double xAt(int index) =>
        left + (index / (values.length - 1)) * chartWidth;

    double yAt(double value) =>
        top + ((maxValue - value) / range) * chartHeight;

    final gridPaint = Paint()
      ..color = const Color(0xFFE8EEF0)
      ..strokeWidth = 1;

    for (int i = 0; i < 4; i++) {
      final y = top + (chartHeight / 3) * i;
      canvas.drawLine(Offset(left, y),
          Offset(size.width - right, y), gridPaint);
    }

    final path = Path();

    for (int i = 0; i < values.length; i++) {
      final point = Offset(xAt(i), yAt(values[i]));
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }

    final linePaint = Paint()
      ..color = const Color(0xFF16869A)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(path, linePaint);

    final fillPath = Path.from(path)
      ..lineTo(xAt(values.length - 1), size.height - bottom)
      ..lineTo(xAt(0), size.height - bottom)
      ..close();

    final fillPaint = Paint()
      ..shader = const LinearGradient(
        colors: [
          Color(0x3316869A),
          Color(0x0016869A),
        ],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Offset.zero & size);

    canvas.drawPath(fillPath, fillPaint);

    for (int i = 0; i < values.length; i++) {
      final point = Offset(xAt(i), yAt(values[i]));

      canvas.drawCircle(
        point,
        i == selectedIndex ? 6 : 2.5,
        Paint()..color = const Color(0xFF16869A),
      );

      if (i == selectedIndex) {
        canvas.drawCircle(
          point,
          9,
          Paint()
            ..color = const Color(0xFF16869A).withOpacity(0.18),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TemperatureChartPainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.selectedIndex != selectedIndex;
  }
}

// PRODUCT HISTORY
// ======================================================

class ProductHistoryScreen extends StatefulWidget {
  const ProductHistoryScreen({super.key});

  @override
  State<ProductHistoryScreen> createState() =>
      _ProductHistoryScreenState();
}

class _ProductHistoryScreenState extends State<ProductHistoryScreen> {
  static const String apiUrl =
      'http://192.168.1.150:8000/receptions/';

  List<dynamic> receptions = [];
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadHistory();
  }

  Future<void> loadHistory() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final response = await http.get(Uri.parse(apiUrl));

      if (response.statusCode != 200) {
        throw Exception('Server error: ${response.statusCode}');
      }

      final data = jsonDecode(response.body);

      if (!mounted) return;

      setState(() {
        receptions = data as List<dynamic>;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FA),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Reception History',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF123B50),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: isLoading ? null : loadHistory,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
          ),
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : errorMessage != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.error_outline,
                                color: Colors.red,
                                size: 45,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                errorMessage!,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 15),
                              ElevatedButton(
                                onPressed: loadHistory,
                                child: const Text('Try again'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : receptions.isEmpty
                        ? const Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.history,
                                  size: 55,
                                  color: Colors.grey,
                                ),
                                SizedBox(height: 12),
                                Text(
                                  'No reception history yet',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: loadHistory,
                            child: ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: receptions.length,
                              itemBuilder: (context, index) {
                                final reception = receptions[index];

                                final status =
                                    reception['identification_status'] ??
                                        'unknown';

                                final date =
                                    reception['received_at'] ??
                                        'Unknown date';

                                return Card(
                                  margin:
                                      const EdgeInsets.only(bottom: 12),
                                  child: ListTile(
                                    contentPadding:
                                        const EdgeInsets.all(14),
                                    leading: const CircleAvatar(
                                      backgroundColor:
                                          Color(0xFFE4F2F4),
                                      child: Icon(
                                        Icons.inventory_2,
                                        color: Color(0xFF147D92),
                                      ),
                                    ),
                                    title: Text(
                                      reception['product_name'] ??
                                          'Unknown product',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    subtitle: Padding(
                                      padding:
                                          const EdgeInsets.only(top: 7),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text('Date: $date'),
                                          Text(
                                            'Lot: ${reception['lot_number'] ?? 'Not assigned'}',
                                          ),
                                          Text(
                                            'Identification: $status',
                                          ),
                                        ],
                                      ),
                                    ),
                                    trailing: const Icon(
                                      Icons.check_circle_outline,
                                      color: Colors.green,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}
