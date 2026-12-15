
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class ReceptionScreen extends StatefulWidget {
  const ReceptionScreen({super.key});

  @override
  State<ReceptionScreen> createState() => _ReceptionScreenState();
}

class _ReceptionScreenState extends State<ReceptionScreen> {
  bool isLoading = false;
  bool isSubmittingDecision = false;
  bool decisionMade = false;

  Map<String, dynamic>? recognitionResult;
  String? errorMessage; 
  String? decisionMessage;
  Map<String, dynamic>? selectedCandidate;

  static const String apiUrl =
      'http://192.168.1.150:8000/webcam/identify';

  static const Color primaryColor = Color(0xFF153B50);
  static const Color accentColor = Color(0xFF168397);

  // --------------------------------------------------
  // WEBCAM + AI IDENTIFICATION
  // --------------------------------------------------

  Future<void> identifyProduct() async {
    if (isLoading) return;

    debugPrint('======================================');
    debugPrint('[COLDGUARD] WEBCAM IDENTIFICATION STARTED');
    debugPrint('[COLDGUARD] API: $apiUrl');
    debugPrint('[COLDGUARD] Requesting capture from Raspberry Pi webcam...');
    debugPrint('======================================');

    setState(() {
      isLoading = true;
      recognitionResult = null;
      errorMessage = null;
      decisionMessage = null;
      decisionMade = false;
      selectedCandidate = null;
    });

    try {
      final response = await http.post(
        Uri.parse(apiUrl),
      ).timeout(const Duration(seconds: 90));

      debugPrint('[COLDGUARD] HTTP status: ${response.statusCode}');
      debugPrint('[COLDGUARD] Response body: ${response.body}');

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decodedResponse = jsonDecode(response.body);

        if (decodedResponse is! Map<String, dynamic>) {
          throw Exception('Invalid response format received from server.');
        }

        debugPrint('[COLDGUARD] Recognition result received.');

        if (!mounted) return;

        setState(() {
          recognitionResult = decodedResponse;
        });

        // A result that passes the AI threshold is recorded automatically.
        if (decodedResponse['status']?.toString() == 'match') {
          final bestMatch = decodedResponse['best_match'];
          if (bestMatch is Map && bestMatch['product_id'] != null) {
            await recordReception(
              bestMatch['product_id'],
              identificationStatus: 'confirmed',
              automatic: true,
            );
          }
        }
      } else {
        throw Exception(
          'Server returned ${response.statusCode}\n${response.body}',
        );
      }
    } catch (e) {
      debugPrint('[COLDGUARD] Identification error: $e');

      if (!mounted) return;

      setState(() {
        errorMessage =
            'Unable to capture or identify the product.\n\n$e';
      });
    } finally {
      debugPrint('[COLDGUARD] Identification process finished.');

      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  // --------------------------------------------------
  // OPERATOR DECISION
  // --------------------------------------------------

  Future<void> recordReception(
    dynamic productId, {
    required String identificationStatus,
    bool automatic = false,
  }) async {
    if (isSubmittingDecision || decisionMade) return;

    setState(() {
      isSubmittingDecision = true;
      decisionMessage = null;
    });

    try {
      final response = await http.post(
        Uri.parse('http://192.168.1.150:8000/receptions/'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'product_id': productId,
          'identification_status': identificationStatus,
        }),
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception('Server returned ${response.statusCode}: ${response.body}');
      }

      if (!mounted) return;
      setState(() {
        decisionMade = true;
        decisionMessage = automatic
            ? 'High-confidence match confirmed automatically. Reception recorded.'
            : 'Selected product confirmed. Reception recorded successfully.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        decisionMessage = 'Unable to record reception: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          isSubmittingDecision = false;
        });
      }
    }
  }

  Future<void> confirmSelectedProduct() async {
    if (selectedCandidate == null) return;
    final productId = selectedCandidate!['product_id'];
    if (productId == null) {
      setState(() {
        decisionMessage = 'Cannot confirm: selected product ID is missing.';
      });
      return;
    }

    await recordReception(
      productId,
      identificationStatus: 'manual',
    );
  }

  void selectCandidate(Map<String, dynamic> candidate) {
    if (decisionMade || isSubmittingDecision) return;
    setState(() {
      selectedCandidate = candidate;
      decisionMessage = null;
    });
  }

  // --------------------------------------------------
  // RESULT DISPLAY
  // --------------------------------------------------

  Widget buildRecognitionResult() {
    if (recognitionResult == null) {
      return const SizedBox.shrink();
    }

    final status = recognitionResult!['status']?.toString() ?? 'unknown';

    final bestMatch = recognitionResult!['best_match'];

    final matches = recognitionResult!['matches'] is List
        ? recognitionResult!['matches'] as List
        : <dynamic>[];

    final isMatch = status == 'match';
    final hasPotentialMatch = !isMatch && matches.isNotEmpty;
    final resultMessage = recognitionResult!['message']?.toString();

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isMatch ? Colors.green.shade50 : Colors.orange.shade50,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isMatch ? Colors.green.shade300 : Colors.orange.shade300,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isMatch ? Icons.check_circle : (hasPotentialMatch ? Icons.search : Icons.help_outline),
                color: isMatch ? Colors.green : Colors.orange,
                size: 28,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isMatch
                      ? 'Product Recognized'
                      : (hasPotentialMatch ? 'Potential Match' : 'Product Not Recognized'),
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: isMatch
                        ? Colors.green.shade800
                        : Colors.orange.shade900,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 15),

          if (resultMessage != null && resultMessage.isNotEmpty) ...[
            Text(
              resultMessage,
              style: TextStyle(color: Colors.grey.shade800),
            ),
            const SizedBox(height: 12),
          ],

          if (hasPotentialMatch) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.orange.shade200),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, color: Colors.orange.shade800),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'A possible product was detected, but its similarity is below the recognition threshold. Please verify it manually. No reception has been confirmed.',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          if (bestMatch != null) ...[
            Text(
              bestMatch['name']?.toString() ?? 'Unknown product',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: primaryColor,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              'Category: ${bestMatch['category'] ?? 'Not specified'}',
            ),

            if (bestMatch['similarity_percent'] != null)
              Text(
                'Similarity: ${bestMatch['similarity_percent']}%',
              ),
          ],

          if (!isMatch && matches.isNotEmpty) ...[
            const SizedBox(height: 15),
            const Text(
              'Choose the correct product',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'The AI is uncertain. Select the product that matches the item in front of the camera.',
              style: TextStyle(color: Colors.black54),
            ),
            const SizedBox(height: 10),
            ...matches.map((candidate) {
              if (candidate is! Map) return const SizedBox.shrink();
              final item = Map<String, dynamic>.from(candidate);
              final isSelected = selectedCandidate?['product_id'] == item['product_id'];
              final name = item['name'] ?? 'Unknown product';
              final category = item['category'] ?? 'Unknown category';
              final similarity = item['similarity_percent'] ?? 0;

              return InkWell(
                onTap: decisionMade || isSubmittingDecision
                    ? null
                    : () => selectCandidate(item),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isSelected ? Colors.teal.shade50 : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected ? accentColor : Colors.grey.shade300,
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
                        color: isSelected ? accentColor : Colors.grey,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(name.toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
                            Text(category.toString(), style: TextStyle(color: Colors.grey.shade600)),
                          ],
                        ),
                      ),
                      Text(
                        '$similarity%',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: primaryColor),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],

          if (!isMatch && matches.isEmpty) ...[
            const SizedBox(height: 10),

            const Text(
              'No sufficiently similar product was found. '
              'Please verify the product manually.',
            ),
          ],

          if (decisionMessage != null) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: decisionMade ? Colors.green.shade50 : Colors.red.shade50,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(decisionMessage!),
            ),
          ],

          if (!isMatch && matches.isNotEmpty && !decisionMade) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: selectedCandidate == null || isSubmittingDecision
                    ? null
                    : confirmSelectedProduct,
                icon: isSubmittingDecision
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.check_circle_outline),
                label: Text(isSubmittingDecision ? 'Recording reception...' : 'Confirm selected product'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green.shade700,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ],

        ],
      ),
    );
  }

  // --------------------------------------------------
  // ERROR DISPLAY
  // --------------------------------------------------

  Widget buildErrorMessage() {
    if (errorMessage == null) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 15),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline, color: Colors.red.shade700),

          const SizedBox(width: 10),

          Expanded(
            child: Text(
              errorMessage!,
              style: TextStyle(color: Colors.red.shade800),
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // LOADING DISPLAY
  // --------------------------------------------------

  Widget buildLoadingIndicator() {
    if (!isLoading) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Column(
        children: [
          CircularProgressIndicator(),

          SizedBox(height: 15),

          Text(
            'AI is analyzing the product...',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),

          SizedBox(height: 5),

          Text(
            'The Raspberry Pi webcam is capturing the product.',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // MAIN UI
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Product Reception'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
      ),

      body: Padding(
        padding: const EdgeInsets.all(24),

        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,

          children: [
            const Text(
              'Product Identification',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: primaryColor,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Place the product in front of the Raspberry Pi webcam '
              'and start the identification.',
              style: TextStyle(color: Colors.grey),
            ),

            const SizedBox(height: 20),

            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    // WEBCAM PLACEHOLDER

                    Container(
                      width: double.infinity,
                      height: 300,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAF2F5),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Colors.grey.shade300,
                        ),
                      ),
                      child: const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.camera_alt,
                              size: 85,
                              color: accentColor,
                            ),

                            SizedBox(height: 15),

                            Text(
                              'Raspberry Pi Webcam',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: primaryColor,
                              ),
                            ),

                            SizedBox(height: 8),

                            Text(
                              'Camera ready for product capture',
                              style: TextStyle(color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // LOADING

                    buildLoadingIndicator(),

                    // ERROR

                    buildErrorMessage(),

                    // AI RESULT

                    buildRecognitionResult(),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // CAPTURE & IDENTIFY BUTTON

            SizedBox(
              width: double.infinity,
              height: 60,
              child: ElevatedButton.icon(
                onPressed: isLoading ? null : identifyProduct,

                icon: isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.camera_alt),

                label: Text(
                  isLoading
                      ? 'Capturing & Analyzing...'
                      : 'Capture & Identify Product',
                  style: const TextStyle(fontSize: 16),
                ),

                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Colors.grey.shade400,
                ),
              ),
            ),

            const SizedBox(height: 10),

            // RESET BUTTON

            SizedBox(
              width: double.infinity,
              height: 45,
              child: TextButton(
                onPressed: isLoading
                    ? null
                    : () {
                        setState(() {
                          recognitionResult = null;
                          errorMessage = null;
                          decisionMessage = null;
                          decisionMade = false;
                        });
                      },
                child: const Text(
                  'Reset Results',
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
