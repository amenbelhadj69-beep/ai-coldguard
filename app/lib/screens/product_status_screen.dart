
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class ProductStatusScreen extends StatefulWidget {
  const ProductStatusScreen({super.key});

  @override
  State<ProductStatusScreen> createState() =>
      _ProductStatusScreenState();
}

class _ProductStatusScreenState extends State<ProductStatusScreen> {
  static const String baseUrl = 'http://192.168.1.150:8000';

  List<dynamic> products = [];
  Map<String, dynamic>? latestReading;

  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final responses = await Future.wait([
        http.get(Uri.parse('$baseUrl/products/')),
        http.get(Uri.parse('$baseUrl/sensors/readings?limit=1')),
      ]);

      if (responses[0].statusCode != 200 ||
          responses[1].statusCode != 200) {
        throw Exception('Unable to retrieve backend data.');
      }

      final productData = jsonDecode(responses[0].body);
      final sensorData = jsonDecode(responses[1].body);

      final readings = sensorData['readings'] as List<dynamic>;

      if (!mounted) return;

      setState(() {
        products = productData as List<dynamic>;
        latestReading =
            readings.isNotEmpty ? readings.first : null;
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

  bool isWithinRange(
    double value,
    dynamic minimum,
    dynamic maximum,
  ) {
    if (minimum == null || maximum == null) return false;

    return value >= (minimum as num).toDouble() &&
        value <= (maximum as num).toDouble();
  }

  Widget buildParameter(
    String label,
    double value,
    String unit,
    dynamic minimum,
    dynamic maximum,
  ) {
    final configured = minimum != null && maximum != null;

    final withinRange =
        configured && isWithinRange(value, minimum, maximum);

    final color = !configured
        ? Colors.grey
        : withinRange
            ? Colors.green
            : Colors.red;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 14),
            ),
          ),
          Text(
            '${value.toStringAsFixed(1)} $unit',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(width: 10),
          Icon(
            !configured
                ? Icons.help_outline
                : withinRange
                    ? Icons.check_circle
                    : Icons.warning,
            color: color,
            size: 19,
          ),
          const SizedBox(width: 5),
          Text(
            !configured
                ? 'No limits'
                : withinRange
                    ? 'Normal'
                    : 'Alert',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildProductCard(dynamic product) {
    final temperature =
        (latestReading!['temperature'] as num).toDouble();

    final humidity =
        (latestReading!['humidity'] as num).toDouble();

    final tempOk = isWithinRange(
      temperature,
      product['min_temperature'],
      product['max_temperature'],
    );

    final humidityOk = isWithinRange(
      humidity,
      product['min_humidity'],
      product['max_humidity'],
    );

    final allConfigured =
        product['min_temperature'] != null &&
        product['max_temperature'] != null &&
        product['min_humidity'] != null &&
        product['max_humidity'] != null;

    final allOk = allConfigured && tempOk && humidityOk;

    final statusColor = !allConfigured
        ? Colors.grey
        : allOk
            ? Colors.green
            : Colors.red;

    final statusText = !allConfigured
        ? 'Limits incomplete'
        : allOk
            ? 'Within range'
            : 'Out of range';

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.inventory_2,
                  color: Color(0xFF16869A),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    product['name'] ?? 'Unknown product',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF153F52),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    statusText,
                    style: TextStyle(
                      color: statusColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${product['brand'] ?? ''} • ${product['category'] ?? ''}',
              style: const TextStyle(color: Colors.black54),
            ),
            const Divider(height: 24),
            buildParameter(
              'Temperature',
              temperature,
              '°C',
              product['min_temperature'],
              product['max_temperature'],
            ),
            buildParameter(
              'Humidity',
              humidity,
              '%',
              product['min_humidity'],
              product['max_humidity'],
            ),
            const SizedBox(height: 8),
            Text(
              'Allowed temperature: '
              '${product['min_temperature']} to '
              '${product['max_temperature']} °C',
              style: const TextStyle(
                fontSize: 12,
                color: Colors.black54,
              ),
            ),
            Text(
              'Allowed humidity: '
              '${product['min_humidity']} to '
              '${product['max_humidity']} %',
              style: const TextStyle(
                fontSize: 12,
                color: Colors.black54,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F6F9),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 25, 20, 15),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Product Status',
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF153F52),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: isLoading ? null : loadData,
                  icon: const Icon(Icons.refresh),
                  tooltip: 'Refresh',
                ),
              ],
            ),
          ),
          Expanded(
            child: isLoading
                ? const Center(
                    child: CircularProgressIndicator(),
                  )
                : errorMessage != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text(
                            'Unable to load data:\n$errorMessage',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.red),
                          ),
                        ),
                      )
                    : latestReading == null
                        ? const Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.sensors_off,
                                  size: 55,
                                  color: Colors.grey,
                                ),
                                SizedBox(height: 12),
                                Text(
                                  'Waiting for sensor data',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                SizedBox(height: 6),
                                Text(
                                  'No readings have been received yet.',
                                  style: TextStyle(color: Colors.grey),
                                ),
                              ],
                            ),
                          )
                        : products.isEmpty
                            ? const Center(
                                child: Text('No registered products.'),
                              )
                            : ListView(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                ),
                                children: [
                                  if (latestReading!['recorded_at'] !=
                                      null)
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: 12,
                                      ),
                                      child: Text(
                                        'Latest sensor reading: '
                                        '${latestReading!['recorded_at']}',
                                        style: const TextStyle(
                                          color: Colors.black54,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ...products.map(buildProductCard),
                                ],
                              ),
          ),
        ],
      ),
    );
  }
}
