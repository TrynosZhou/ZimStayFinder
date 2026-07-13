import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zimstay_finder/core/config/env_config.dart';

/// Uploads locally-picked property photos to the server so they get a
/// public URL that any device (tenant, owner, other visitors) can load —
/// a local device file path is only ever visible on that same device.
class UploadService {
  UploadService({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 15),
                sendTimeout: const Duration(seconds: 60),
                receiveTimeout: const Duration(seconds: 30),
              ),
            );

  final Dio _dio;

  String get _uploadUrl {
    var url = EnvConfig.restApiUrl;
    if (url.endsWith('/')) url = url.substring(0, url.length - 1);
    return '$url/uploads';
  }

  /// Uploads any paths that are local files and returns the full list of
  /// viewable URLs (already-remote URLs are passed through untouched).
  Future<List<String>> uploadImages(List<String> paths) async {
    final remote = paths.where(_isRemote).toList();
    final local = paths.where((p) => !_isRemote(p)).toList();
    if (local.isEmpty) return remote;
    if (!EnvConfig.hasRestApi) return remote;

    try {
      final form = FormData();
      for (final path in local) {
        final file = File(path);
        if (!await file.exists()) continue;
        form.files.add(
          MapEntry(
            'images',
            await MultipartFile.fromFile(path, filename: path.split(Platform.pathSeparator).last),
          ),
        );
      }
      if (form.files.isEmpty) return remote;

      final response = await _dio.post<Map<String, dynamic>>(
        _uploadUrl,
        data: form,
        options: Options(headers: {
          'apikey': EnvConfig.restApiKey,
          'Authorization': 'Bearer ${EnvConfig.restApiKey}',
        }),
      );
      final urls = (response.data?['urls'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList();
      return [...remote, ...urls];
    } catch (_) {
      // Upload failed (offline/server down) — keep any already-remote
      // photos rather than persisting unusable local paths.
      return remote;
    }
  }

  bool _isRemote(String path) =>
      path.startsWith('http://') || path.startsWith('https://');
}

final uploadServiceProvider = Provider<UploadService>((ref) => UploadService());
