import 'dart:async';
import 'dart:convert';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../database/database_helper.dart';

class SyncService {
  static final SyncService instance = SyncService._init();
  SyncService._init();

  final String backendUrl = "http://10.0.2.2:5001";
  bool _isSyncing = false;

  void startListening() {
    Connectivity().onConnectivityChanged.listen((List<ConnectivityResult> results) {
      if (results.isNotEmpty && !results.contains(ConnectivityResult.none)) {
        syncNow();
      }
    });
  }

  Future<void> syncNow() async {
    if (_isSyncing) return;
    _isSyncing = true;
    
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('jwt_token');
      
      if (token == null) {
        debugPrint("Sync: User not logged in. Skipping cloud sync.");
        _isSyncing = false;
        return;
      }

      final dbHelper = DatabaseHelper.instance;
      final unsynced = await dbHelper.getUnsyncedProgress();
      
      if (unsynced.isEmpty) {
        _isSyncing = false;
        return;
      }

      debugPrint("Sync: Network detected. Batching ${unsynced.length} records...");
      
      // PRODUCTION SYNC LOGIC: Robust JSON Batching with Event IDs
      final payload = unsynced.map((p) => {
        'lessonId': p.lessonId,
        'quizScore': p.quizScore,
        'event_id': p.uniqueEventId,
        'isCompleted': p.isCompleted
      }).toList();

      final response = await http.post(
        Uri.parse("$backendUrl/sync-progress"),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(payload),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final Map<String, dynamic> result = jsonDecode(response.body);
        debugPrint("Sync: Clouds success. Processed ${result['rows']} rows.");
        
        for (var prog in unsynced) {
          await dbHelper.markAsSynced(prog.id);
        }
      } else {
        debugPrint("Sync: Backend rejected payload (${response.statusCode})");
      }
    } catch (e) {
      debugPrint("Sync Error: ${e.toString()}");
    } finally {
      _isSyncing = false;
    }
  }
}
