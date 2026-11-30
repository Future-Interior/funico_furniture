import 'dart:async';

import 'package:flutter_cache_manager/flutter_cache_manager.dart';

class FirebaseImageCacheManager extends CacheManager {
  FirebaseImageCacheManager._()
    : super(
        Config(
          'funicaFirebaseImages',
          stalePeriod: const Duration(days: 30),
          maxNrOfCacheObjects: 100,
          fileService: _FirebaseImageFileService(),
        ),
      );

  static final instance = FirebaseImageCacheManager._();
}

class _FirebaseImageFileService extends HttpFileService {
  @override
  Future<FileServiceResponse> get(
    String url, {
    Map<String, String>? headers,
  }) async {
    final response = await super.get(url, headers: headers);
    if (Uri.tryParse(url)?.host != 'firebasestorage.googleapis.com') {
      return response;
    }

    return _CachedFirebaseImageResponse(
      response,
      DateTime.now().add(const Duration(days: 30)),
    );
  }
}

class _CachedFirebaseImageResponse implements FileServiceResponse {
  const _CachedFirebaseImageResponse(this._response, this.validTill);

  final FileServiceResponse _response;

  @override
  final DateTime validTill;

  @override
  Stream<List<int>> get content => _response.content;

  @override
  int? get contentLength => _response.contentLength;

  @override
  String? get eTag => _response.eTag;

  @override
  String get fileExtension => _response.fileExtension;

  @override
  int get statusCode => _response.statusCode;
}
