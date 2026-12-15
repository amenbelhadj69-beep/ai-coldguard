
import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  static const String baseUrl = 'http://192.168.1.150:8000';
  static const Color primary = Color(0xFF123B50);
  static const Color accent = Color(0xFF147D92);

  List<dynamic> products = [];
  bool loading = false;
  bool saving = false;
  String? error;

  @override
  void initState() {
    super.initState();
    loadProducts();
  }

  void message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Future<void> loadProducts() async {
    setState(() {
      loading = true;
      error = null;
    });

    try {
      final response = await http
          .get(Uri.parse('$baseUrl/products/'))
          .timeout(const Duration(seconds: 20));

      if (response.statusCode != 200) {
        throw Exception('HTTP ${response.statusCode}: ${response.body}');
      }

      final data = jsonDecode(response.body);
      if (data is! List) throw Exception('Invalid products response');

      if (!mounted) return;
      setState(() => products = data);
    } catch (e) {
      if (!mounted) return;
      setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<PlatformFile?> pickPhoto() async {
    final result = await FilePicker.pickFiles(
      type: FileType.image,
      allowMultiple: false,
      withData: true,
    );

    if (result == null || result.files.isEmpty) return null;

    final file = result.files.first;
    if (file.bytes == null) {
      message('Cannot read selected image.');
      return null;
    }

    return file;
  }

  Widget numberField(
    TextEditingController controller,
    String label,
  ) {
    return TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(
        decimal: true,
        signed: true,
      ),
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      validator: (value) {
        if (value == null || double.tryParse(value) == null) {
          return 'Enter a valid number';
        }
        return null;
      },
    );
  }

  Future<bool> submitProduct({
    required String name,
    required String category,
    required String brand,
    required double minTemp,
    required double maxTemp,
    required double minHumidity,
    required double maxHumidity,
    required List<PlatformFile> photos,
  }) async {
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$baseUrl/products/'),
      );

      request.fields.addAll({
        'name': name,
        'category': category,
        'brand': brand,
        'min_temperature': minTemp.toString(),
        'max_temperature': maxTemp.toString(),
        'min_humidity': minHumidity.toString(),
        'max_humidity': maxHumidity.toString(),
      });

      for (int i = 0; i < 3; i++) {
        request.files.add(
          http.MultipartFile.fromBytes(
            'photo${i + 1}',
            photos[i].bytes!,
            filename: photos[i].name,
          ),
        );
      }

      final streamed = await request.send().timeout(
        const Duration(seconds: 60),
      );
      final response = await http.Response.fromStream(streamed);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return true;
      }

      final body = jsonDecode(response.body);
      final detail = body is Map
          ? body['detail']?.toString() ?? response.body
          : response.body;

      message('Registration failed: $detail');
      return false;
    } catch (e) {
      message('Connection error: $e');
      return false;
    }
  }

  Future<void> addProduct() async {
    final formKey = GlobalKey<FormState>();

    final name = TextEditingController();
    final brand = TextEditingController();
    final minTemp = TextEditingController();
    final maxTemp = TextEditingController();
    final minHumidity = TextEditingController();
    final maxHumidity = TextEditingController();

    String category = 'Refrigerated';
    final photos = List<PlatformFile?>.filled(3, null);

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, refresh) {
            return AlertDialog(
              title: const Text('Add New Product'),
              content: SizedBox(
                width: 460,
                child: SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextFormField(
                          controller: name,
                          decoration: const InputDecoration(
                            labelText: 'Product name *',
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) =>
                              v == null || v.trim().isEmpty
                                  ? 'Required'
                                  : null,
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          value: category,
                          decoration: const InputDecoration(
                            labelText: 'Category',
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'Refrigerated',
                              child: Text('Refrigerated'),
                            ),
                            DropdownMenuItem(
                              value: 'Fresh',
                              child: Text('Fresh'),
                            ),
                          ],
                          onChanged: (v) {
                            if (v != null) {
                              refresh(() => category = v);
                            }
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: brand,
                          decoration: const InputDecoration(
                            labelText: 'Brand',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 18),
                        const Text(
                          'Temperature limits (°C)',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: numberField(minTemp, 'Minimum'),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: numberField(maxTemp, 'Maximum'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        const Text(
                          'Humidity limits (%)',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: numberField(
                                minHumidity,
                                'Minimum',
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: numberField(
                                maxHumidity,
                                'Maximum',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        const Text(
                          'Three reference photos',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        for (int i = 0; i < 3; i++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: OutlinedButton.icon(
                              onPressed: saving
                                  ? null
                                  : () async {
                                      final photo = await pickPhoto();
                                      if (photo != null) {
                                        refresh(() => photos[i] = photo);
                                      }
                                    },
                              icon: Icon(
                                photos[i] == null
                                    ? Icons.add_a_photo
                                    : Icons.check_circle,
                              ),
                              label: Text(
                                photos[i]?.name ?? 'Select Photo ${i + 1}',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) return;

                          if (photos.any((p) => p == null)) {
                            message('Select all three photos.');
                            return;
                          }

                          final a = double.parse(minTemp.text);
                          final b = double.parse(maxTemp.text);
                          final c = double.parse(minHumidity.text);
                          final d = double.parse(maxHumidity.text);

                          if (a > b || c > d) {
                            message('Minimum cannot exceed maximum.');
                            return;
                          }

                          refresh(() => saving = true);

                          final success = await submitProduct(
                            name: name.text.trim(),
                            category: category,
                            brand: brand.text.trim(),
                            minTemp: a,
                            maxTemp: b,
                            minHumidity: c,
                            maxHumidity: d,
                            photos: photos.cast<PlatformFile>(),
                          );

                          if (!mounted) return;

                          if (success) {
                            Navigator.pop(dialogContext);
                            message('Product registered successfully!');
                            await loadProducts();
                          } else {
                            refresh(() => saving = false);
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: Colors.white,
                  ),
                  child: saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Save Product'),
                ),
              ],
            );
          },
        );
      },
    );

    name.dispose();
    brand.dispose();
    minTemp.dispose();
    maxTemp.dispose();
    minHumidity.dispose();
    maxHumidity.dispose();
  }

  Widget productCard(Map<String, dynamic> p) {
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.inventory_2, color: accent, size: 30),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    p['name']?.toString() ?? 'Unnamed product',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: primary,
                    ),
                  ),
                ),
                Text('#${p['id'] ?? '-'}'),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${p['brand'] ?? ''} • ${p['category'] ?? 'Unknown'}',
            ),
            const Divider(height: 22),
            Text(
              'Temperature: ${p['min_temperature']} to '
              '${p['max_temperature']} °C',
            ),
            Text(
              'Humidity: ${p['min_humidity']} to '
              '${p['max_humidity']} %',
            ),
            Text('Reference photos: ${p['photo_count'] ?? 0}/3'),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FA),
      body: RefreshIndicator(
        onRefresh: loadProducts,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Registered Products',
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                      color: primary,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: loading ? null : loadProducts,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            Text('${products.length} product(s) registered'),
            const SizedBox(height: 18),
            SizedBox(
              height: 48,
              child: ElevatedButton.icon(
                onPressed: saving ? null : addProduct,
                icon: const Icon(Icons.add),
                label: const Text('Add New Product'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 20),
            if (loading)
              const Center(child: CircularProgressIndicator()),
            if (error != null)
              Text(
                'Unable to load products: $error',
                style: const TextStyle(color: Colors.red),
              ),
            if (!loading && error == null && products.isEmpty)
              const Padding(
                padding: EdgeInsets.all(30),
                child: Center(child: Text('No products registered yet.')),
              ),
            for (final item in products)
              if (item is Map<String, dynamic>) productCard(item),
          ],
        ),
      ),
    );
  }
}
