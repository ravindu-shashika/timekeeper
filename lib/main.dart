import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:logger/logger.dart';
// Local project imports
import 'localization/app_localizations_delegate.dart';
import 'notifiers/language_notifier.dart';
import 'pages/HomePage.dart';
import 'no_internet.dart';
import 'LoginPage.dart';
import 'package:shared_preferences/shared_preferences.dart';

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
FlutterLocalNotificationsPlugin();

const AndroidNotificationChannel channel = AndroidNotificationChannel(
  'high_importance_channel',
  'High Importance Notifications',
  description: 'Used for important notifications.',
  importance: Importance.high,
);

Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  print("🔔 BG Message: [1m${message.messageId}[0m");
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  // Initialize flutter_local_notifications
  const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
  const initSettings = InitializationSettings(android: androidSettings);
  await flutterLocalNotificationsPlugin.initialize(initSettings);

  // Set background FCM handler
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  runApp(
    ChangeNotifierProvider(
      create: (_) => LanguageNotifier(),
      child: const MainApp(),
    ),
  );
}

class MainApp extends StatefulWidget {
  const MainApp({Key? key}) : super(key: key);
  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> {
  bool _isConnected = false;
  bool _isCheckingConnection = true;
  bool _loggedIn = false;
  late StreamSubscription<List<ConnectivityResult>> _connectivitySubscription;

  @override
  void initState() {
    super.initState();
    _initializeApp();
    _connectivitySubscription =
        Connectivity().onConnectivityChanged.listen(_updateConnectionStatus);
    initFCM();
    saveTokenToServer();
  }

  Future<void> _initializeApp() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _loggedIn = prefs.getBool('loggedIn') ?? false;
    });
    await initConnectivity();
  }

  void initFCM() async {
    FirebaseMessaging messaging = FirebaseMessaging.instance;
    await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      RemoteNotification? notification = message.notification;
      AndroidNotification? android = message.notification?.android;
      if (notification != null && android != null) {
        flutterLocalNotificationsPlugin.show(
          notification.hashCode,
          notification.title,
          notification.body,
          const NotificationDetails(
            android: AndroidNotificationDetails(
              'high_importance_channel',
              'High Importance Notifications',
              importance: Importance.high,
              priority: Priority.high,
              icon: '@mipmap/ic_launcher',
            ),
          ),
        );
      }
    });
    FirebaseMessaging.instance.getInitialMessage().then((message) {
      if (message != null) {
        print('🚀 App launched by notification: ${message.notification?.title}');
      }
    });
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      print('📨 App opened from background: ${message.notification?.title}');
    });
  }

  void saveTokenToServer() async {
    FirebaseMessaging messaging = FirebaseMessaging.instance;
    await messaging.subscribeToTopic('timekeeper_app');
    if (kDebugMode) {
      print("✅ Subscribed to topics");
    }
  }

  @override
  void dispose() {
    _connectivitySubscription.cancel();
    super.dispose();
  }

  Future<void> initConnectivity() async {
    setState(() {
      _isCheckingConnection = true;
    });
    try {
      final results = await Connectivity().checkConnectivity();
      _updateConnectionStatus(results);
    } catch (e) {
      Logger().e("❌ Error checking connection: $e");
      _updateConnectionStatus([ConnectivityResult.none]);
    }
  }

  void _updateConnectionStatus(List<ConnectivityResult> results) {
    setState(() {
      _isConnected = results.contains(ConnectivityResult.mobile) ||
          results.contains(ConnectivityResult.wifi);
      _isCheckingConnection = false;
    });
  }

  void _retryConnection() => initConnectivity();

  Future<String?> fetchLatestVersionFromServer() async {
    try {
      // You can update this URL to your own version endpoint
      final response = await http.get(
        Uri.parse('https://traveller.newgenideas.com/api/get-app-version'),
      );
      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
    } catch (e) {
      print('Error fetching version: $e');
    }
    return null;
  }

  Future<void> _checkAppVersion(BuildContext context) async {
    final info = await PackageInfo.fromPlatform();
    final currentVersion = info.version.split('+').first;
    final latestVersion = await fetchLatestVersionFromServer();
    Logger().i('Old: $currentVersion, Latest: $latestVersion');
    if (latestVersion != null && isOutdated(currentVersion, latestVersion)) {
      _showUpdateDialog(context);
    }
  }

  bool isOutdated(String current, String latest) {
    List<int> cur = _normalizeVersion(current);
    List<int> lat = _normalizeVersion(latest);
    for (int i = 0; i < 3; i++) {
      if (cur[i] < lat[i]) return true;
      if (cur[i] > lat[i]) return false;
    }
    return false;
  }

  List<int> _normalizeVersion(String version) {
    final nums = version.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    while (nums.length < 3) nums.add(0);
    return nums.sublist(0, 3);
  }

  void _showUpdateDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Update Available'),
        content: const Text('Please update the app to the latest version.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Later'),
          ),
          TextButton(
            onPressed: () => launchUrl(Uri.parse(
                "https://play.google.com/store/apps/details?id=com.newgenideas.timekeeper")),
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final languageNotifier = Provider.of<LanguageNotifier>(context);
    final isSinhala = languageNotifier.locale.languageCode == 'si';
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
        textTheme: const TextTheme(
          bodyLarge: TextStyle(fontFamily: 'Akshar', color: Colors.black),
          bodyMedium: TextStyle(fontFamily: 'Akshar', color: Colors.black),
        ).copyWith(
          titleSmall: TextStyle(
            fontFamily: isSinhala ? 'Derana' : 'Akshar',
            fontSize: 13,
          ),
          titleMedium: TextStyle(
            fontFamily: isSinhala ? 'Derana' : 'Akshar',
            fontSize: 17,
          ),
        ),
      ),
      localizationsDelegates: const [
        AppLocalizationsDelegate(),
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('en', ''),
        Locale('si', ''),
      ],
      locale: languageNotifier.locale,
      home: Builder(
        builder: (context) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _checkAppVersion(context);
          });
          if (_isCheckingConnection) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          } else {
            return _isConnected
                ? (_loggedIn ? const HomePage() : const LoginPage())
                : NoInternetScreen(onRetry: _retryConnection);
          }
        },
      ),
    );
  }
}
