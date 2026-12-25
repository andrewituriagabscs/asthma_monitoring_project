import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../database_helper.dart';

/// OfflineQueueService stores failed POST requests and retries later.
/// Payloads are stored as JSON strings alongside endpoint and method.
class OfflineQueueService {
  OfflineQueueService._();
  static final OfflineQueueService instance = OfflineQueueService._();

  final String backendUrl = String.fromEnvironment(
    'BACKEND_URL',
    defaultValue: 'http://localhost:8000',
  );

  /// Enqueue a failed request for later sync.
  Future<void> enqueue({
    required String endpoint,
    required String method,
    required Map<String, dynamic> payload,
  }) async {
    await DatabaseHelper.instance.enqueueRequest(
      endpoint: endpoint,
      method: method,
      payload: jsonEncode(payload),
    );
  }

  /// Attempt to sync pending requests. Returns number of successfully synced items.
  Future<int> syncPending() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt_token') ?? prefs.getString('auth_token');
    if (token == null) return 0;

    final pending = await DatabaseHelper.instance.pendingRequests(limit: 100);
    int successCount = 0;

    for (final item in pending) {
      final id = item['id'] as int;
      final endpoint = item['endpoint'] as String;
      final method = item['method'] as String;
      final payload = jsonDecode(item['payload'] as String) as Map<String, dynamic>;

      try {
        final uri = Uri.parse('$backendUrl$endpoint');
        late http.Response response;

        if (method.toUpperCase() == 'POST') {
          response = await http
              .post(
                uri,
                headers: {
                  'Authorization': 'Bearer $token',
                  'Content-Type': 'application/json',
                },
                body: jsonEncode(payload),
              )
              .timeout(const Duration(seconds: 6));
        } else if (method.toUpperCase() == 'PUT') {
          response = await http
              .put(
                uri,
                headers: {
                  'Authorization': 'Bearer $token',
                  'Content-Type': 'application/json',
                },
                body: jsonEncode(payload),
              )
              .timeout(const Duration(seconds: 6));
        } else {
          // Unsupported method, skip
          continue;
        }

        if (response.statusCode == 200) {
          await DatabaseHelper.instance.deleteRequest(id);
          successCount++;
        }
      } catch (_) {
        // Stop early on connectivity errors to avoid hammering
        break;
      }
    }

    return successCount;
  }
}
