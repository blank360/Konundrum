import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';

import '../core/env.dart';
import '../models/snapshot.dart';
import 'bootstrap_fallback.dart';

class SwrSyncRepository {
  SwrSyncRepository(this._box)
      : _dio = Dio(
          BaseOptions(
            baseUrl: EnvConfig.apiBaseUrl,
            connectTimeout: const Duration(seconds: 6),
            receiveTimeout: const Duration(seconds: 10),
            validateStatus: (status) => status != null && status < 500,
          ),
        );

  static const String cacheBoxName = 'unipulse_cache';
  static const String snapshotKey = '@unipulse_swr_snapshot';
  static const String metaVersionKey = '@unipulse_meta_version';
  static const String deviceIdKey = '@unipulse_device_id';

  final Box<dynamic> _box;
  final Dio _dio;
  final Uuid _uuid = const Uuid();

  Future<Map<String, String>> _authHeaders() async {
    try {
      final auth = FirebaseAuth.instance;
      var user = auth.currentUser;
      if (user == null) {
        final cred = await auth.signInAnonymously();
        user = cred.user;
      }
      final token = await user?.getIdToken();
      if (token != null && token.isNotEmpty) {
        return {'Authorization': 'Bearer $token'};
      }
    } catch (_) {
      // Offline/local-dev fallback when Firebase Auth isn't reachable
    }
    return const {};
  }

  String get deviceId {
    final existing = _box.get(deviceIdKey) as String?;
    if (existing != null && existing.isNotEmpty) return existing;
    final created = _uuid.v4();
    _box.put(deviceIdKey, created);
    return created;
  }

  int get localMetaVersion => (_box.get(metaVersionKey) as int?) ?? 0;

  /// Synchronous 0ms disk hydration — never blocks first frame with a spinner.
  SnapshotPayload readCachedSnapshotSync() {
    final raw = _box.get(snapshotKey) as String?;
    if (raw != null && raw.isNotEmpty) {
      try {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        return SnapshotPayload.fromJson(map);
      } catch (_) {
        // Fallback if cache JSON was corrupted
      }
    }
    return BootstrapFallback.create();
  }

  Future<void> _persistSnapshotAtomically(SnapshotPayload snapshot) async {
    final encoded = jsonEncode(snapshot.toJson());
    await _box.putAll({
      snapshotKey: encoded,
      metaVersionKey: snapshot.version,
    });
  }

  /// Background SWR sync against Cloudflare Worker `GET /v1/sync?since={localVersion}`.
  /// Returns a new SnapshotPayload only if serverVersion > localVersion.
  Future<SnapshotPayload?> syncInBackground() async {
    final localVer = localMetaVersion;
    final res = await _dio.get<dynamic>(
      '/v1/sync',
      queryParameters: {'since': localVer},
      options: Options(
        headers: {
          'X-Device-Id': deviceId,
          if (localVer > 0) 'If-None-Match': '"v$localVer"',
        },
      ),
    );

    if (res.statusCode == 304) return null;
    if (res.statusCode != 200 || res.data is! Map<String, dynamic>) return null;

    final body = res.data as Map<String, dynamic>;
    if (body['upToDate'] == true) return null;

    final rawSnapshot = body['snapshot'];
    if (rawSnapshot is! Map<String, dynamic>) return null;

    final snapshot = SnapshotPayload.fromJson(rawSnapshot);
    await _persistSnapshotAtomically(snapshot);
    return snapshot;
  }

  Future<String?> uploadSellImage(File file) async {
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(
        file.path,
        filename: file.path.split(Platform.pathSeparator).last,
      ),
    });

    final authHeaders = await _authHeaders();
    final res = await _dio.post<dynamic>(
      '/v1/media/upload',
      data: formData,
      options: Options(
        headers: {
          'X-Device-Id': deviceId,
          'X-Turnstile-Token': EnvConfig.turnstileSiteKey,
          ...authHeaders,
        },
      ),
    );

    if (res.statusCode == 201 && res.data is Map<String, dynamic>) {
      return (res.data as Map<String, dynamic>)['imageUrl'] as String?;
    }
    throw Exception(_extractError(res.data, 'Image upload failed'));
  }

  Future<void> postStudentItem({
    required String moduleId,
    required String title,
    required String description,
    String? location,
    String? priceLabel,
    String? contactInfo,
    String? imageUrl,
    List<String> tags = const [],
    String? authorAlias,
  }) async {
    final authHeaders = await _authHeaders();
    final res = await _dio.post<dynamic>(
      '/v1/items',
      data: {
        'moduleId': moduleId,
        'title': title,
        'description': description,
        if (location != null && location.isNotEmpty) 'location': location,
        if (priceLabel != null && priceLabel.isNotEmpty) 'priceLabel': priceLabel,
        if (contactInfo != null && contactInfo.isNotEmpty) 'contactInfo': contactInfo,
        if (imageUrl != null && imageUrl.isNotEmpty) 'imageUrl': imageUrl,
        'tags': tags,
        if (authorAlias != null && authorAlias.isNotEmpty) 'authorAlias': authorAlias,
        'turnstileToken': EnvConfig.turnstileSiteKey,
      },
      options: Options(
        headers: {
          'X-Device-Id': deviceId,
          'Idempotency-Key': _uuid.v4(),
          ...authHeaders,
        },
      ),
    );

    if (res.statusCode != 200 && res.statusCode != 201) {
      throw Exception(_extractError(res.data, 'Unable to publish listing'));
    }
  }

  Future<void> postTea({
    required String alias,
    required String content,
    required String tag,
  }) async {
    final authHeaders = await _authHeaders();
    final res = await _dio.post<dynamic>(
      '/v1/tea',
      data: {
        'alias': alias,
        'content': content,
        'tag': tag,
        'turnstileToken': EnvConfig.turnstileSiteKey,
      },
      options: Options(
        headers: {
          'X-Device-Id': deviceId,
          'Idempotency-Key': _uuid.v4(),
          ...authHeaders,
        },
      ),
    );

    if (res.statusCode != 200 && res.statusCode != 201) {
      throw Exception(_extractError(res.data, 'Unable to post Anonymous Tea'));
    }
  }

  Future<void> reactTea({
    required String postId,
    required String reaction, // 'spill' | 'real' | 'cap'
  }) async {
    final res = await _dio.post<dynamic>(
      '/v1/tea/$postId/react',
      data: {'reaction': reaction},
      options: Options(headers: {'X-Device-Id': deviceId}),
    );

    if (res.statusCode != 200) {
      throw Exception(_extractError(res.data, 'Reaction already recorded'));
    }
  }

  Future<({bool autoHidden, int reportCount})> reportContent({
    required String targetType, // 'tea' | 'item'
    required String targetId,
    required String reason,
  }) async {
    final path = targetType == 'tea'
        ? '/v1/tea/$targetId/report'
        : '/v1/items/$targetId/report';

    final authHeaders = await _authHeaders();
    final res = await _dio.post<dynamic>(
      path,
      data: {
        'reason': reason,
        'turnstileToken': EnvConfig.turnstileSiteKey,
      },
      options: Options(headers: {'X-Device-Id': deviceId, ...authHeaders}),
    );

    if (res.statusCode != 200) {
      throw Exception(_extractError(res.data, 'Report failed'));
    }

    final map = res.data as Map<String, dynamic>;
    return (
      autoHidden: (map['autoHidden'] as bool?) ?? false,
      reportCount: (map['reportCount'] as num?)?.toInt() ?? 1,
    );
  }

  String _extractError(dynamic data, String fallback) {
    if (data is Map<String, dynamic> && data['error'] is String) {
      return data['error'] as String;
    }
    return fallback;
  }
}
