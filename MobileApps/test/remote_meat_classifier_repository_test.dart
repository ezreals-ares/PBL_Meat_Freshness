import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meatfresh_ai/core/cancellation.dart';
import 'package:meatfresh_ai/core/failures.dart';
import 'package:meatfresh_ai/data/api/api_endpoints.dart';
import 'package:meatfresh_ai/data/api/dio_client.dart';
import 'package:meatfresh_ai/data/api/meat_prediction_remote_datasource.dart';
import 'package:meatfresh_ai/data/repositories/remote_llm_advice_repository.dart';
import 'package:meatfresh_ai/data/repositories/remote_meat_classifier_repository.dart';
import 'package:meatfresh_ai/data/repositories/remote_server_health_repository.dart';
import 'package:meatfresh_ai/domain/models/prediction_model_type.dart';

class _FakeHttpClientAdapter implements HttpClientAdapter {
  final ResponseBody Function(RequestOptions options) onFetch;
  RequestOptions? lastOptions;

  _FakeHttpClientAdapter(this.onFetch);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (requestStream != null) {
      await requestStream.drain<void>();
    }
    lastOptions = options;
    return onFetch(options);
  }

  @override
  void close({bool force = false}) {}
}

class _CancellableHttpClientAdapter implements HttpClientAdapter {
  final Completer<ResponseBody> response = Completer<ResponseBody>();

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    final cancellation = cancelFuture?.then<ResponseBody>(
      (_) => throw DioException(
        requestOptions: options,
        type: DioExceptionType.cancel,
      ),
    );
    if (cancellation == null) return response.future;
    return Future.any([response.future, cancellation]);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(Map<String, dynamic> body, int statusCode) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  late Directory tempDir;
  late File tempImage;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('meatfresh_dio_test_');
    tempImage = File('${tempDir.path}/sample.jpg');
    await tempImage.writeAsBytes([0xFF, 0xD8, 0xFF, 0xE0]);
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test(
    'RemoteMeatClassifierRepository memanggil /predict/svm via Dio',
    () async {
      final adapter = _FakeHttpClientAdapter(
        (_) => _jsonResponse({
          'model': 'svm',
          'label': 'half-fresh',
          'confidence': 0.81,
          'probabilities': {'fresh': 0.10, 'half-fresh': 0.81, 'spoiled': 0.09},
          'segmentation_fallback': true,
        }, 200),
      );
      final dio = DioClient.create(baseUrl: 'https://example.test')
        ..httpClientAdapter = adapter;

      final repo = RemoteMeatClassifierRepository(
        remoteDataSource: MeatPredictionRemoteDataSourceImpl(dio: dio),
      );

      final outcome = await repo.classify(
        imagePath: tempImage.path,
        modelType: PredictionModelType.svm,
        meatType: '  Sapi  ',
      );

      expect(outcome.failure, isNull);
      expect(adapter.lastOptions?.path, '/predict/svm');
      expect(adapter.lastOptions?.method, 'POST');
      final requestForm = adapter.lastOptions?.data as FormData;
      expect(
        requestForm.fields.any(
          (field) => field.key == 'meat_type' && field.value == 'Sapi',
        ),
        isTrue,
      );
      expect(outcome.output?.modelType, PredictionModelType.svm);
      expect(outcome.output?.label, 'half_fresh');
      expect(outcome.output?.segmentationFallback, isTrue);
    },
  );

  test(
    'RemoteMeatClassifierRepository mengembalikan ServerFailure saat HTTP 413',
    () async {
      final adapter = _FakeHttpClientAdapter(
        (_) => _jsonResponse({'detail': 'File terlalu besar (maks 10MB)'}, 413),
      );
      final dio = DioClient.create(baseUrl: 'https://example.test')
        ..httpClientAdapter = adapter;

      final repo = RemoteMeatClassifierRepository(
        remoteDataSource: MeatPredictionRemoteDataSourceImpl(dio: dio),
      );

      final outcome = await repo.classify(
        imagePath: tempImage.path,
        modelType: PredictionModelType.svm,
      );

      expect(outcome.output, isNull);
      expect(
        outcome.failure,
        isA<ServerFailure>()
            .having((f) => f.statusCode, 'statusCode', 413)
            .having(
              (f) => f.message,
              'message',
              'File terlalu besar (maks 10MB)',
            ),
      );
    },
  );

  test(
    'DioClient.create menormalisasi trailing slash dan menyisipkan X-API-Key',
    () async {
      final adapter = _FakeHttpClientAdapter(
        (_) => _jsonResponse({
          'model': 'svm',
          'label': 'fresh',
          'confidence': 0.9,
          'probabilities': {'fresh': 0.9, 'half-fresh': 0.08, 'spoiled': 0.02},
        }, 200),
      );
      final dio = DioClient.create(
        baseUrl: '  https://api.example.test///  ',
        apiKey: '  rahasia-123  ',
      )..httpClientAdapter = adapter;

      expect(dio.options.baseUrl, 'https://api.example.test');
      expect(dio.options.headers[ApiEndpoints.apiKeyHeader], 'rahasia-123');

      final repo = RemoteMeatClassifierRepository(
        remoteDataSource: MeatPredictionRemoteDataSourceImpl(dio: dio),
      );
      await repo.classify(
        imagePath: tempImage.path,
        modelType: PredictionModelType.svm,
      );

      expect(
        adapter.lastOptions?.headers[ApiEndpoints.apiKeyHeader],
        'rahasia-123',
      );
    },
  );

  test('DioClient.create tidak menyisipkan X-API-Key saat apiKey kosong', () {
    final dio = DioClient.create(
      baseUrl: 'https://api.example.test',
      apiKey: '   ',
    );

    expect(dio.options.headers.containsKey(ApiEndpoints.apiKeyHeader), isFalse);
  });

  test('DioClient.create melempar ArgumentError saat baseUrl tidak valid', () {
    for (final invalidUrl in const [
      '',
      '   ',
      '/',
      'api.example.com',
      'ftp://example.com',
    ]) {
      expect(
        () => DioClient.create(baseUrl: invalidUrl),
        throwsArgumentError,
        reason: 'URL "$invalidUrl" seharusnya ditolak',
      );
    }
  });

  test('Mode ketat: ApiEndpoints.baseUrl kosong tanpa dart-define dan DioClient.create() melempar ArgumentError', () {
    expect(ApiEndpoints.baseUrl, isEmpty);
    expect(
      () => DioClient.create(),
      throwsA(
        isA<ArgumentError>().having(
          (e) => e.message.toString(),
          'message',
          contains('API_BASE_URL'),
        ),
      ),
    );
  });

  test('RemoteMeatClassifierRepository memetakan HTTP 401 dan 403 ke ServerFailure', () async {
    final adapter401 = _FakeHttpClientAdapter(
      (_) => ResponseBody.fromString('Unauthorized', 401),
    );
    final dio401 = DioClient.create(baseUrl: 'https://example.test')
      ..httpClientAdapter = adapter401;
    final repo401 = RemoteMeatClassifierRepository(
      remoteDataSource: MeatPredictionRemoteDataSourceImpl(dio: dio401),
    );

    final outcome401 = await repo401.classify(
      imagePath: tempImage.path,
      modelType: PredictionModelType.svm,
    );
    expect(outcome401.output, isNull);
    expect(
      outcome401.failure,
      isA<ServerFailure>()
          .having((f) => f.statusCode, 'statusCode', 401)
          .having(
            (f) => f.message,
            'message',
            'Autentikasi API gagal. Periksa konfigurasi API key.',
          ),
    );

    final adapter403 = _FakeHttpClientAdapter(
      (_) => ResponseBody.fromString('Forbidden', 403),
    );
    final dio403 = DioClient.create(baseUrl: 'https://example.test')
      ..httpClientAdapter = adapter403;
    final repo403 = RemoteMeatClassifierRepository(
      remoteDataSource: MeatPredictionRemoteDataSourceImpl(dio: dio403),
    );

    final outcome403 = await repo403.classify(
      imagePath: tempImage.path,
      modelType: PredictionModelType.svm,
    );
    expect(outcome403.output, isNull);
    expect(
      outcome403.failure,
      isA<ServerFailure>()
          .having((f) => f.statusCode, 'statusCode', 403)
          .having(
            (f) => f.message,
            'message',
            'Akses ke layanan prediksi ditolak.',
          ),
    );
  });

  test('RemoteMeatClassifierRepository memetakan HTTP 429 + Retry-After ke ServerFailure', () async {
    final adapter = _FakeHttpClientAdapter(
      (_) => ResponseBody.fromString(
        'Too Many Requests',
        429,
        headers: {
          'retry-after': ['15'],
        },
      ),
    );
    final dio = DioClient.create(baseUrl: 'https://example.test')
      ..httpClientAdapter = adapter;
    final repo = RemoteMeatClassifierRepository(
      remoteDataSource: MeatPredictionRemoteDataSourceImpl(dio: dio),
    );

    final outcome = await repo.classify(
      imagePath: tempImage.path,
      modelType: PredictionModelType.svm,
    );

    expect(outcome.output, isNull);
    expect(
      outcome.failure,
      isA<ServerFailure>()
          .having((f) => f.statusCode, 'statusCode', 429)
          .having(
            (f) => f.message,
            'message',
            'Terlalu banyak permintaan. Coba lagi dalam 15 detik.',
          ),
    );
  });

  test('RemoteMeatClassifierRepository memetakan respons HTTP 200 non-daging ke PredictionOutput', () async {
    final adapter = _FakeHttpClientAdapter(
      (_) => _jsonResponse({
        'model': 'svm',
        'is_meat': false,
        'label': 'non_meat',
        'confidence': 0.0,
        'probabilities': <String, dynamic>{},
        'reason': 'Objek daging tidak terdeteksi pada gambar.',
        'meat_coverage': 0.02,
      }, 200),
    );
    final dio = DioClient.create(baseUrl: 'https://example.test')
      ..httpClientAdapter = adapter;
    final repo = RemoteMeatClassifierRepository(
      remoteDataSource: MeatPredictionRemoteDataSourceImpl(dio: dio),
    );

    final outcome = await repo.classify(
      imagePath: tempImage.path,
      modelType: PredictionModelType.svm,
    );

    expect(outcome.failure, isNull);
    expect(outcome.output?.isMeat, isFalse);
    expect(outcome.output?.label, 'non_meat');
    expect(
      outcome.output?.rejectionReason,
      'Objek daging tidak terdeteksi pada gambar.',
    );
  });

  test('DioClient.create melempar ArgumentError saat timeout <= 0', () {
    expect(
      () => DioClient.create(
        baseUrl: 'https://example.test',
        timeout: Duration.zero,
      ),
      throwsArgumentError,
    );
    expect(
      () => DioClient.create(
        baseUrl: 'https://example.test',
        timeout: const Duration(seconds: -5),
      ),
      throwsArgumentError,
    );
  });

  test('RemoteMeatClassifierRepository gagal cepat (LocalFailure) pada file hilang, 0-byte, atau >10MB tanpa memanggil network', () async {
    var networkCalled = false;
    final adapter = _FakeHttpClientAdapter((_) {
      networkCalled = true;
      return _jsonResponse({'label': 'fresh', 'confidence': 0.9}, 200);
    });
    final dio = DioClient.create(baseUrl: 'https://example.test')
      ..httpClientAdapter = adapter;
    final repo = RemoteMeatClassifierRepository(
      remoteDataSource: MeatPredictionRemoteDataSourceImpl(dio: dio),
    );

    // 1. File hilang
    final missingOutcome = await repo.classify(
      imagePath: '${tempDir.path}/tidak_ada.jpg',
      modelType: PredictionModelType.svm,
    );
    expect(missingOutcome.failure, isA<LocalFailure>());
    expect(missingOutcome.failure?.message, 'File gambar tidak ditemukan.');

    // 2. File 0 byte
    final emptyFile = File('${tempDir.path}/empty.jpg');
    await emptyFile.writeAsBytes(const []);
    final emptyOutcome = await repo.classify(
      imagePath: emptyFile.path,
      modelType: PredictionModelType.svm,
    );
    expect(emptyOutcome.failure, isA<LocalFailure>());
    expect(emptyOutcome.failure?.message, 'File gambar kosong atau rusak.');

    // 3. File > 10MB (gunakan truncate agar cepat tanpa alokasi buffer 10MB)
    final oversizedFile = File('${tempDir.path}/oversized.jpg');
    final raf = await oversizedFile.open(mode: FileMode.write);
    await raf.truncate(ApiEndpoints.maxUploadBytes + 1);
    await raf.close();
    final oversizedOutcome = await repo.classify(
      imagePath: oversizedFile.path,
      modelType: PredictionModelType.svm,
    );
    expect(oversizedOutcome.failure, isA<LocalFailure>());
    expect(
      oversizedOutcome.failure?.message,
      'Ukuran gambar terlalu besar (maksimal 10MB).',
    );
    expect(networkCalled, isFalse);
  });

  test('RemoteMeatClassifierRepository memetakan connectionTimeout & SocketException ke NetworkFailure', () async {
    final timeoutAdapter = _FakeHttpClientAdapter((options) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionTimeout,
      );
    });
    final timeoutDio = DioClient.create(baseUrl: 'https://example.test')
      ..httpClientAdapter = timeoutAdapter;
    final timeoutRepo = RemoteMeatClassifierRepository(
      remoteDataSource: MeatPredictionRemoteDataSourceImpl(dio: timeoutDio),
    );

    final timeoutOutcome = await timeoutRepo.classify(
      imagePath: tempImage.path,
      modelType: PredictionModelType.svm,
    );
    expect(timeoutOutcome.failure, isA<NetworkFailure>());

    final socketAdapter = _FakeHttpClientAdapter((options) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.unknown,
        error: const SocketException('Connection refused'),
      );
    });
    final socketDio = DioClient.create(baseUrl: 'https://example.test')
      ..httpClientAdapter = socketAdapter;
    final socketRepo = RemoteMeatClassifierRepository(
      remoteDataSource: MeatPredictionRemoteDataSourceImpl(dio: socketDio),
    );

    final socketOutcome = await socketRepo.classify(
      imagePath: tempImage.path,
      modelType: PredictionModelType.svm,
    );
    expect(socketOutcome.failure, isA<NetworkFailure>());
  });

  test('RemoteMeatClassifierRepository memetakan HTTP 500 dengan detail spasi kosong ke fallback ServerFailure', () async {
    final adapter = _FakeHttpClientAdapter(
      (_) => _jsonResponse({'detail': '   '}, 500),
    );
    final dio = DioClient.create(baseUrl: 'https://example.test')
      ..httpClientAdapter = adapter;
    final repo = RemoteMeatClassifierRepository(
      remoteDataSource: MeatPredictionRemoteDataSourceImpl(dio: dio),
    );

    final outcome = await repo.classify(
      imagePath: tempImage.path,
      modelType: PredictionModelType.svm,
    );

    expect(outcome.output, isNull);
    expect(
      outcome.failure,
      isA<ServerFailure>()
          .having((f) => f.statusCode, 'statusCode', 500)
          .having(
            (f) => f.message,
            'message',
            'Server mengalami gangguan (500). Coba lagi nanti.',
          ),
    );
  });

  test('RemoteMeatClassifierRepository memetakan respons HTTP 200 tanpa label ke ServerFailure', () async {
    final adapter = _FakeHttpClientAdapter(
      (_) => _jsonResponse({'confidence': 0.8}, 200),
    );
    final dio = DioClient.create(baseUrl: 'https://example.test')
      ..httpClientAdapter = adapter;
    final repo = RemoteMeatClassifierRepository(
      remoteDataSource: MeatPredictionRemoteDataSourceImpl(dio: dio),
    );

    final outcome = await repo.classify(
      imagePath: tempImage.path,
      modelType: PredictionModelType.svm,
    );

    expect(outcome.output, isNull);
    expect(outcome.failure, isA<ServerFailure>());
  });

  test('RemoteServerHealthRepository mengembalikan latencyMs saat /health HTTP 200', () async {
    final adapter = _FakeHttpClientAdapter(
      (_) => _jsonResponse({'status': 'ok'}, 200),
    );
    final dio = DioClient.create(baseUrl: 'https://example.test')
      ..httpClientAdapter = adapter;
    final repo = RemoteServerHealthRepository(
      remoteDataSource: MeatPredictionRemoteDataSourceImpl(dio: dio),
    );

    final outcome = await repo.checkHealth();
    expect(outcome.failure, isNull);
    expect(outcome.latencyMs, isNotNull);
    expect(outcome.latencyMs, greaterThanOrEqualTo(0));
    expect(adapter.lastOptions?.path, '/health');
    expect(adapter.lastOptions?.method, 'GET');
  });

  test('RemoteServerHealthRepository memetakan timeout ke NetworkFailure dan HTTP 503 ke ServerFailure', () async {
    final timeoutAdapter = _FakeHttpClientAdapter((options) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionTimeout,
      );
    });
    final timeoutDio = DioClient.create(baseUrl: 'https://example.test')
      ..httpClientAdapter = timeoutAdapter;
    final timeoutRepo = RemoteServerHealthRepository(
      remoteDataSource: MeatPredictionRemoteDataSourceImpl(dio: timeoutDio),
    );

    final timeoutOutcome = await timeoutRepo.checkHealth();
    expect(timeoutOutcome.latencyMs, isNull);
    expect(timeoutOutcome.failure, isA<NetworkFailure>());

    final errorAdapter = _FakeHttpClientAdapter(
      (_) => ResponseBody.fromString('Service Unavailable', 503),
    );
    final errorDio = DioClient.create(baseUrl: 'https://example.test')
      ..httpClientAdapter = errorAdapter;
    final errorRepo = RemoteServerHealthRepository(
      remoteDataSource: MeatPredictionRemoteDataSourceImpl(dio: errorDio),
    );

    final errorOutcome = await errorRepo.checkHealth();
    expect(errorOutcome.latencyMs, isNull);
    expect(
      errorOutcome.failure,
      isA<ServerFailure>().having((f) => f.statusCode, 'statusCode', 503),
    );
  });

  test('RemoteLlmAdviceRepository memanggil POST /llm/advice dan mengembalikan LlmAdvice Gemini', () async {
    final adapter = _FakeHttpClientAdapter(
      (_) => _jsonResponse({
        'status': 'success',
        'label': 'fresh',
        'model': 'gemini-2.5-flash',
        'advice': 'Daging segar aman diolah atau disimpan di chiller 0-4°C.',
        'safety_warning': null,
      }, 200),
    );
    final dio = DioClient.create(baseUrl: 'https://example.test')
      ..httpClientAdapter = adapter;
    final repo = RemoteLlmAdviceRepository(
      remoteDataSource: MeatPredictionRemoteDataSourceImpl(dio: dio),
    );

    final outcome = await repo.getAdvice(
      label: 'fresh',
      confidence: 0.94,
      meatType: 'Daging Sapi',
      question: 'Tahan berapa lama di kulkas?',
    );

    expect(outcome.failure, isNull);
    expect(adapter.lastOptions?.path, '/llm/advice');
    expect(adapter.lastOptions?.method, 'POST');
    expect(adapter.lastOptions?.receiveTimeout, const Duration(seconds: 45));
    expect(adapter.lastOptions?.data, {
      'label': 'fresh',
      'confidence': 0.94,
      'meat_type': 'Daging Sapi',
      'question': 'Tahan berapa lama di kulkas?',
    });
    expect(outcome.advice?.model, 'gemini-2.5-flash');
    expect(
      outcome.advice?.advice,
      'Daging segar aman diolah atau disimpan di chiller 0-4°C.',
    );
    expect(outcome.advice?.safetyWarning, isNull);
  });

  test('CancellationSignal membatalkan request /llm/advice menjadi CancelledFailure', () async {
    final adapter = _CancellableHttpClientAdapter();
    final dio = DioClient.create(baseUrl: 'https://example.test')
      ..httpClientAdapter = adapter;
    final repo = RemoteLlmAdviceRepository(
      remoteDataSource: MeatPredictionRemoteDataSourceImpl(dio: dio),
    );
    final cancellation = CancellationSignal();

    final advice = repo.getAdvice(
      label: 'fresh',
      confidence: 0.9,
      cancellation: cancellation,
    );
    await Future<void>.delayed(Duration.zero);
    cancellation.cancel();
    final outcome = await advice;

    expect(outcome.advice, isNull);
    expect(outcome.failure, isA<CancelledFailure>());
  });

  test('RemoteLlmAdviceRepository memetakan HTTP 503/429 ke ServerFailure dan timeout ke NetworkFailure', () async {
    final err503Adapter = _FakeHttpClientAdapter(
      (_) => _jsonResponse({
        'detail': 'Layanan AI LLM Gemini belum dikonfigurasi pada server.',
      }, 503),
    );
    final dio503 = DioClient.create(baseUrl: 'https://example.test')
      ..httpClientAdapter = err503Adapter;
    final repo503 = RemoteLlmAdviceRepository(
      remoteDataSource: MeatPredictionRemoteDataSourceImpl(dio: dio503),
    );

    final out503 = await repo503.getAdvice(label: 'fresh', confidence: 0.9);
    expect(out503.advice, isNull);
    expect(
      out503.failure,
      isA<ServerFailure>()
          .having((f) => f.statusCode, 'statusCode', 503)
          .having(
            (f) => f.message,
            'message',
            'Layanan AI LLM Gemini belum dikonfigurasi pada server.',
          ),
    );

    final err429Adapter = _FakeHttpClientAdapter(
      (_) => _jsonResponse({
        'detail': 'Batas penggunaan Gemini API tercapai (Rate Limit).',
      }, 429),
    );
    final dio429 = DioClient.create(baseUrl: 'https://example.test')
      ..httpClientAdapter = err429Adapter;
    final repo429 = RemoteLlmAdviceRepository(
      remoteDataSource: MeatPredictionRemoteDataSourceImpl(dio: dio429),
    );

    final out429 = await repo429.getAdvice(label: 'spoiled', confidence: 0.98);
    expect(out429.advice, isNull);
    expect(
      out429.failure,
      isA<ServerFailure>().having((f) => f.statusCode, 'statusCode', 429),
    );

    final timeoutAdapter = _FakeHttpClientAdapter((options) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.receiveTimeout,
      );
    });
    final dioTimeout = DioClient.create(baseUrl: 'https://example.test')
      ..httpClientAdapter = timeoutAdapter;
    final repoTimeout = RemoteLlmAdviceRepository(
      remoteDataSource: MeatPredictionRemoteDataSourceImpl(dio: dioTimeout),
    );

    final outTimeout = await repoTimeout.getAdvice(
      label: 'fresh',
      confidence: 0.9,
    );
    expect(outTimeout.advice, isNull);
    expect(outTimeout.failure, isA<NetworkFailure>());
  });

  test('RemoteMeatClassifierRepository mengembalikan CancelledFailure saat request dibatalkan', () async {
    final adapter = _FakeHttpClientAdapter((options) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.cancel,
      );
    });
    final dio = DioClient.create(baseUrl: 'https://example.test')
      ..httpClientAdapter = adapter;
    final repo = RemoteMeatClassifierRepository(
      remoteDataSource: MeatPredictionRemoteDataSourceImpl(dio: dio),
    );
    final signal = CancellationSignal();

    final future = repo.classify(
      imagePath: tempImage.path,
      modelType: PredictionModelType.svm,
      cancellation: signal,
    );
    signal.cancel();

    final outcome = await future;
    expect(outcome.output, isNull);
    expect(outcome.failure, isA<CancelledFailure>());
  });

  test('MeatPredictionRemoteDataSource memetakan HandshakeException/HttpException ke NetworkFailure & pesan /health non-gambar', () async {
    final tlsAdapter = _FakeHttpClientAdapter((options) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.unknown,
        error: const HandshakeException('TLS handshake failed'),
      );
    });
    final dioTls = DioClient.create(baseUrl: 'https://example.test')
      ..httpClientAdapter = tlsAdapter;
    final repoTls = RemoteMeatClassifierRepository(
      remoteDataSource: MeatPredictionRemoteDataSourceImpl(dio: dioTls),
    );

    final tlsOutcome = await repoTls.classify(
      imagePath: tempImage.path,
      modelType: PredictionModelType.svm,
    );
    expect(tlsOutcome.output, isNull);
    expect(tlsOutcome.failure, isA<NetworkFailure>());

    final httpAdapter = _FakeHttpClientAdapter((options) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.unknown,
        error: const HttpException('Connection closed before full header'),
      );
    });
    final dioHttp = DioClient.create(baseUrl: 'https://example.test')
      ..httpClientAdapter = httpAdapter;
    final repoHttp = RemoteMeatClassifierRepository(
      remoteDataSource: MeatPredictionRemoteDataSourceImpl(dio: dioHttp),
    );

    final httpOutcome = await repoHttp.classify(
      imagePath: tempImage.path,
      modelType: PredictionModelType.svm,
    );
    expect(httpOutcome.output, isNull);
    expect(httpOutcome.failure, isA<NetworkFailure>());

    final health400Adapter = _FakeHttpClientAdapter(
      (_) => ResponseBody.fromString('Bad Request', 400),
    );
    final dioHealth = DioClient.create(baseUrl: 'https://example.test')
      ..httpClientAdapter = health400Adapter;
    final healthRepo = RemoteServerHealthRepository(
      remoteDataSource: MeatPredictionRemoteDataSourceImpl(dio: dioHealth),
    );

    final healthOutcome = await healthRepo.checkHealth();
    expect(healthOutcome.failure, isA<ServerFailure>());
    expect(healthOutcome.failure?.message, 'Permintaan tidak valid.');
    expect(
      health400Adapter.lastOptions?.sendTimeout,
      const Duration(seconds: 5),
    );
    expect(
      health400Adapter.lastOptions?.receiveTimeout,
      const Duration(seconds: 5),
    );
  });
}
