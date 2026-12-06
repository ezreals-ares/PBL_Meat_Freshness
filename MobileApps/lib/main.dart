import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'data/api/dio_client.dart';
import 'data/api/meat_prediction_remote_datasource.dart';
import 'data/db/classification_dao.dart';
import 'data/repositories/local_app_settings_repository.dart';
import 'data/repositories/local_ftue_preferences_repository.dart';
import 'data/repositories/local_image_storage_repository.dart';
import 'data/repositories/remote_llm_advice_repository.dart';
import 'data/repositories/remote_meat_classifier_repository.dart';
import 'data/repositories/remote_server_health_repository.dart';
import 'data/repositories/sqlite_classification_repository.dart';
import 'domain/repositories/llm_advice_repository.dart';
import 'domain/repositories/server_health_repository.dart';
import 'domain/usecases/analyze_meat_usecase.dart';
import 'presentation/providers/app_settings_provider.dart';
import 'presentation/providers/ftue_provider.dart';
import 'presentation/providers/history_provider.dart';
import 'presentation/providers/scan_provider.dart';
import 'presentation/providers/server_health_provider.dart';
import 'presentation/widgets/startup_config_error_app.dart';

/// Entry point aplikasi.
///
/// Semua dependensi dirakit di sini (Composition Root / Dependency Injection terpusat).
/// Widget/Provider tidak pernah membuat dependency sendiri — hanya
/// menerima abstraksi yang disuntikkan dari file ini.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  _configureSystemChrome();
  runApp(createStartupApp());
}

/// Mengunci orientasi portrait & membuat status bar transparan dengan ikon gelap.
void _configureSystemChrome() {
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
}

/// Merakit widget root aplikasi, dengan *fallback* aman bila konfigurasi
/// startup gagal.
///
/// `DioClient.create()` melempar `ArgumentError` ketika `API_BASE_URL` kosong
/// atau tidak valid (lihat `lib/data/api/api_endpoints.dart`). Tanpa
/// penanganan, kegagalan tersebut memunculkan layar merah bawaan Flutter.
/// Karena itu seluruh perakitan dependensi dibungkus `try/catch`: bila gagal,
/// aplikasi menampilkan [StartupConfigErrorApp] yang menjelaskan cara
/// memperbaiki konfigurasi tanpa membocorkan *stack trace*.
///
/// [appFactory] dapat diganti pada pengujian untuk mensimulasikan keberhasilan
/// maupun kegagalan wiring.
Widget createStartupApp({Widget Function()? appFactory}) {
  try {
    return (appFactory ?? _buildWiredApp)();
  } catch (_) {
    return const StartupConfigErrorApp();
  }
}

/// Composition root: merakit seluruh dependency lalu mengembalikan widget root.
///
/// Dilempar `ArgumentError` oleh `DioClient.create()` bila konfigurasi API
/// tidak valid; `createStartupApp()` menangkapnya.
Widget _buildWiredApp() {
  // ─── Dependency Injection (Wiring) ───────────────────────
  // Data layer: client Dio, remote FastAPI datasource, dan penyimpanan lokal
  final dio = DioClient.create();
  final remoteDataSource = MeatPredictionRemoteDataSourceImpl(dio: dio);
  final classifierRepository = RemoteMeatClassifierRepository(
    remoteDataSource: remoteDataSource,
  );
  final serverHealthRepository = RemoteServerHealthRepository(
    remoteDataSource: remoteDataSource,
  );
  final llmAdviceRepository = RemoteLlmAdviceRepository(
    remoteDataSource: remoteDataSource,
  );
  const imageStorageRepository = LocalImageStorageRepository();

  final dao = ClassificationDao();
  final classificationRepository = SqliteClassificationRepository(
    dao: dao,
    imageStorageRepository: imageStorageRepository,
  );
  const ftuePreferencesRepository = LocalFtuePreferencesRepository();
  const appSettingsRepository = LocalAppSettingsRepository();

  // Domain layer: use case menggabungkan abstraksi repository
  final analyzeMeatUseCase = AnalyzeMeatUseCase(
    imageStorageRepository: imageStorageRepository,
    classifierRepository: classifierRepository,
    classificationRepository: classificationRepository,
  );

  return MultiProvider(
    providers: [
      Provider<ServerHealthRepository>.value(value: serverHealthRepository),
      Provider<LlmAdviceRepository>.value(value: llmAdviceRepository),
      ChangeNotifierProvider(
        create: (_) =>
            ServerHealthProvider(repository: serverHealthRepository)
              ..checkHealth(),
      ),
      ChangeNotifierProvider(
        create: (_) => ScanProvider(analyzeMeatUseCase: analyzeMeatUseCase),
      ),
      ChangeNotifierProvider(
        create: (_) => HistoryProvider(repository: classificationRepository),
      ),
      ChangeNotifierProvider(
        create: (_) =>
            FtueProvider(repository: ftuePreferencesRepository)..load(),
      ),
      ChangeNotifierProvider(
        create: (_) =>
            AppSettingsProvider(repository: appSettingsRepository)..load(),
      ),
    ],
    child: const MeatFreshApp(),
  );
}
