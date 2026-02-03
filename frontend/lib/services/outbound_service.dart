import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_filex/open_filex.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../widgets/app_notification.dart';
import 'api_service.dart';

class OutboundService {
  static Future<void> downloadFile({
    required String endpoint,
    Map<String, dynamic>? queryParameters,
    required String fileName,
  }) async {
    try {
      print('[Export] Start download: $endpoint');
      final dio = Dio(BaseOptions(
        baseUrl: ApiService.baseUrl,
        responseType: ResponseType.bytes,
        headers: { 'Content-Type': 'application/json' },
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 30),
      ));
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      if (token != null && token.isNotEmpty) {
        dio.options.headers['Authorization'] = 'Bearer $token';
      }
      final resp = await dio.get(endpoint, queryParameters: queryParameters, options: Options(responseType: ResponseType.bytes));
      final bytes = resp.data is List<int> ? resp.data as List<int> : (resp.data as List<dynamic>).cast<int>();
      print('[Export] Received bytes: ${bytes.length}');
      final savedPath = await _saveBytes(fileName, bytes);
      print('[Export] Saved: $savedPath');
      await _openSavedFile(savedPath);
      print('[Export] Opened');
    } catch (e) {
      print('[Export] Error: $e');
      AppNotificationService.show("Lỗi tải file", type: AppNotificationType.error);
      rethrow;
    }
  }

  static Future<void> downloadOutboundDetail({
    required String id,
    required String format,
    required String fileName,
  }) async {
    await downloadFile(endpoint: '/outbounds/$id/export/$format', fileName: fileName);
  }

  static Future<void> downloadOutboundList({
    required String format,
    String? idsCsv,
    Map<String, String>? filters,
    required String fileName,
  }) async {
    final query = <String, dynamic>{};
    if (idsCsv != null && idsCsv.isNotEmpty) query['ids'] = idsCsv;
    if (filters != null) query.addAll(filters);
    await downloadFile(endpoint: '/outbounds/export/$format', queryParameters: query, fileName: fileName);
  }

  static Future<String> _saveBytes(String fileName, List<int> bytes) async {
    Directory dir;
    if (kIsWeb) {
      dir = Directory.systemTemp;
    } else {
      dir = await getApplicationDocumentsDirectory();
    }
    final file = File('${dir.path}/$fileName');
    if (!(await file.parent.exists())) {
      await file.parent.create(recursive: true);
    }
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  static Future<void> _openSavedFile(String path) async {
    if (kIsWeb) {
      return;
    }
    await OpenFilex.open(path);
  }
}
