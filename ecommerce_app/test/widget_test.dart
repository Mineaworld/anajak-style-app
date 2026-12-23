import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:ecommerce_app/configs/api_config.dart';
import 'package:ecommerce_app/configs/app_preference.dart';
import 'package:ecommerce_app/configs/url_config.dart';
import 'package:ecommerce_app/main.dart';
import 'package:ecommerce_app/models/product.dart';
import 'package:ecommerce_app/providers/cart_provider.dart';
import 'package:ecommerce_app/routes/app_routes.dart';
import 'package:ecommerce_app/services/auth_service.dart';
import 'package:ecommerce_app/services/product_service.dart';
import 'package:ecommerce_app/views/all_products_page.dart';
import 'package:ecommerce_app/views/cart_page.dart';
import 'package:ecommerce_app/views/detail_page.dart';
import 'package:ecommerce_app/views/favorite_page.dart';
import 'package:ecommerce_app/views/home_page.dart';
import 'package:ecommerce_app/views/login_page.dart';
import 'package:ecommerce_app/views/main_page.dart';
import 'package:ecommerce_app/views/notification_page.dart';
import 'package:ecommerce_app/views/profile_page.dart';
import 'package:ecommerce_app/views/splash_page.dart';
import 'package:qr/qr.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khqr_sdk/khqr_sdk.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

final List<int> _kTransparentImage = <int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, 0x49,
  0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, 0x08, 0x06,
  0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44,
  0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00, 0x05, 0x00, 0x01, 0x0D,
  0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42,
  0x60, 0x82,
];

const String _mockProductsJson = '''
[
  {
    "id": 1,
    "title": "Fjallraven Backpack",
    "price": 109.95,
    "description": "Your perfect pack for everyday use.",
    "category": "men's clothing",
    "image": "https://fakestoreapi.com/img/81fPKd-2AYL._AC_SL1500_.jpg",
    "rating": {
      "rate": 3.9,
      "count": 120
    }
  },
  {
    "id": 2,
    "title": "Mens Casual Slim Fit",
    "price": 22.3,
    "description": "Slim-fitting style, contrast raglan long sleeve.",
    "category": "men's clothing",
    "image": "https://fakestoreapi.com/img/71-3HjGNDUL._AC_SY879._SX._UX._SY._UY_.jpg",
    "rating": {
      "rate": 4.1,
      "count": 259
    }
  }
]
''';

const String _mockLoginSuccessJson = '''
{
  "token": "mock_jwt_token_12345"
}
''';

class _FakeHttpHeaders extends Fake implements HttpHeaders {
  final Map<String, List<String>> _headers = {};

  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {
    _headers.putIfAbsent(name.toLowerCase(), () => []).add(value.toString());
  }

  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {
    _headers[name.toLowerCase()] = [value.toString()];
  }

  @override
  void forEach(void Function(String name, List<String> values) action) {
    _headers.forEach(action);
  }

  @override
  List<String>? operator [](String name) => _headers[name.toLowerCase()];

  @override
  String? value(String name) => _headers[name.toLowerCase()]?.firstOrNull;
}

class _FakeHttpClientRequest extends Fake implements HttpClientRequest {
  final List<int> _responseBytes;
  final int _statusCode;
  _FakeHttpClientRequest(this._responseBytes, {this._statusCode = 200});

  @override
  bool followRedirects = true;

  @override
  int maxRedirects = 5;

  @override
  int contentLength = 0;

  @override
  bool persistentConnection = true;

  @override
  bool bufferOutput = true;

  @override
  final HttpHeaders headers = _FakeHttpHeaders();

  @override
  void add(List<int> data) {}

  @override
  Future addStream(Stream<List<int>> stream) async {
    await stream.drain();
  }

  @override
  Future<HttpClientResponse> close() async {
    return _FakeHttpClientResponse(_responseBytes, statusCode: _statusCode);
  }
}

class _FakeHttpClientResponse extends Fake implements HttpClientResponse {
  final List<int> _responseBytes;
  final int _statusCode;
  _FakeHttpClientResponse(this._responseBytes, {this._statusCode = 200});

  @override
  int get statusCode => _statusCode;

  @override
  int get contentLength => _responseBytes.length;

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  final HttpHeaders headers = _FakeHttpHeaders();

  @override
  String get reasonPhrase => _statusCode == 200 ? 'OK' : 'Error';

  @override
  bool get isRedirect => false;

  @override
  List<RedirectInfo> get redirects => const [];

  @override
  bool get persistentConnection => true;

  @override
  X509Certificate? get certificate => null;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.fromIterable([_responseBytes]).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }
}

class _FakeHttpClient extends Fake implements HttpClient {
  static int simulatedStatusCode = 200;
  static bool simulatedThrow = false;
  static String simulatedBody = _mockProductsJson;
  static int simulatedLoginStatusCode = 200;
  static String simulatedLoginBody = _mockLoginSuccessJson;

  @override
  bool autoUncompress = false;

  @override
  Duration? connectionTimeout;

  @override
  Duration idleTimeout = const Duration(seconds: 15);

  @override
  int? maxConnectionsPerHost;

  @override
  String? userAgent;

  @override
  void close({bool force = false}) {}

  @override
  bool Function(X509Certificate cert, String host, int port)? badCertificateCallback;

  static int simulatedOrdersStatusCode = 200;
  static String simulatedOrdersBody = '[]';

  HttpClientRequest _requestForUrl(String method, Uri url) {
    if (simulatedThrow) {
      throw const SocketException('Simulated network failure');
    }
    final matchesHost =
        url.host == ApiConfig.baseUrl || url.authority == ApiConfig.baseUrl;

    if (matchesHost && url.path == ApiConfig.product) {
      return _FakeHttpClientRequest(
        utf8.encode(simulatedBody),
        statusCode: simulatedStatusCode,
      );
    }
    if (matchesHost && url.path == ApiConfig.login) {
      return _FakeHttpClientRequest(
        utf8.encode(simulatedLoginBody),
        statusCode: simulatedLoginStatusCode,
      );
    }
    if (matchesHost && url.path == ApiConfig.register) {
      return _FakeHttpClientRequest(
        utf8.encode(
          jsonEncode({
            'token': 'jwt_anajak_signup_token_999',
            'user': {
              'id': 99,
              'username': 'sokha',
              'name': 'Sokha Chan',
              'phone': '012 999 888',
              'address': 'BKK1, Chamkarmon, Phnom Penh',
            },
          }),
        ),
        statusCode: 201,
      );
    }
    if (matchesHost && url.path == ApiConfig.orders) {
      if (method.toUpperCase() == 'POST') {
        const testBackendQr =
            '00020101021230410015anajakstyle@aba01061234560208ABA Bank5204599953038405406140.005802KH5912ANAJAK STYLE6010Phnom Penh62150111QR_TEST_1239934001317942049761580113179420527615863049704';
        return _FakeHttpClientRequest(
          utf8.encode(
            '{"success": true, "order": {"transaction_id": "QR_TEST_123", "total_amount": 140.0, "amount": 140.0, "status": "PENDING", "qr": "$testBackendQr", "merchant_name": "ANAJAK STYLE"}}',
          ),
          statusCode: 201,
        );
      }
      return _FakeHttpClientRequest(
        utf8.encode(simulatedOrdersBody),
        statusCode: simulatedOrdersStatusCode,
      );
    }
    if (matchesHost && url.path.startsWith(ApiConfig.checkPayment)) {
      return _FakeHttpClientRequest(
        utf8.encode('{"status": "PAID", "transaction_id": "QR_TEST"}'),
        statusCode: 200,
      );
    }
    if (matchesHost && url.path == ApiConfig.confirmPayment) {
      return _FakeHttpClientRequest(
        utf8.encode('{"success": true, "status": "PAID", "transaction_id": "QR_TEST"}'),
        statusCode: 200,
      );
    }
    if (matchesHost && url.path == ApiConfig.profile) {
      if (url.queryParameters['username'] == 'sokha') {
        return _FakeHttpClientRequest(
          utf8.encode(
            '{"username": "sokha", "name": "Sokha Chan", "phone": "012 999 888", "address": "BKK1, Chamkarmon, Phnom Penh"}',
          ),
          statusCode: 200,
        );
      }
      return _FakeHttpClientRequest(
        utf8.encode(
          '{"username": "minea", "name": "Dy Minea", "phone": "012 345 678", "address": "St. 2004, Sen Sok, Phnom Penh"}',
        ),
        statusCode: 200,
      );
    }
    return _FakeHttpClientRequest(_kTransparentImage);
  }

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async {
    return _requestForUrl(method, url);
  }

  @override
  Future<HttpClientRequest> getUrl(Uri url) async {
    return _requestForUrl('GET', url);
  }

  @override
  Future<HttpClientRequest> postUrl(Uri url) async {
    return _requestForUrl('POST', url);
  }
}

class _MockHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return _FakeHttpClient();
  }
}

void main() {
  setUpAll(() {
    HttpOverrides.global = _MockHttpOverrides();
  });

  tearDownAll(() {
    HttpOverrides.global = null;
  });

  setUp(() async {
    _FakeHttpClient.simulatedStatusCode = 200;
    _FakeHttpClient.simulatedThrow = false;
    _FakeHttpClient.simulatedBody = _mockProductsJson;
    _FakeHttpClient.simulatedLoginStatusCode = 200;
    _FakeHttpClient.simulatedLoginBody = _mockLoginSuccessJson;
    _FakeHttpClient.simulatedOrdersStatusCode = 200;
    _FakeHttpClient.simulatedOrdersBody = '[]';

    SharedPreferences.setMockInitialValues({});
    await AppPreference.init();
  });

  test('ApiConfig and UrlConfig constants', () {
    expect(ApiConfig.baseUrl, 'localhost:3000');
    expect(ApiConfig.product, '/products');
    expect(ApiConfig.login, '/auth/login');
    expect(ApiConfig.profile, '/auth/profile');
    expect(ApiConfig.orders, '/orders');
    expect(ApiConfig.checkPayment, '/payments/check');
    expect(ApiConfig.confirmPayment, '/payments/confirm');

    expect(UrlConfig.baseUrl, 'localhost:3000');
    expect(UrlConfig.product, '/products');
    expect(UrlConfig.login, '/auth/login');
  });

  test('Product model serialization and deserialization', () {
    final products = productFromJson(_mockProductsJson);
    expect(products.length, 2);
    expect(products.first.id, 1);
    expect(products.first.title, 'Fjallraven Backpack');
    expect(products.first.price, 109.95);
    expect(products.first.category, Category.MEN_S_CLOTHING);
    expect(products.first.category.name, 'MEN_S_CLOTHING');
    expect(products.first.rating.rate, 3.9);
    expect(products.first.rating.count, 120);

    final serializedJson = productToJson(products);
    expect(serializedJson, contains('Fjallraven Backpack'));
  });

  test('Product model parses integer prices, missing ratings, and unknown categories', () {
    const rawJson = '''
    [
      {
        "id": 5,
        "title": "John Hardy Bracelet",
        "price": 695,
        "description": "Chain bracelet",
        "category": "jewelery",
        "image": "https://fakestoreapi.com/img/john.jpg",
        "rating": {
          "rate": 4,
          "count": 400
        }
      },
      {
        "id": 6,
        "title": "No Rating Item",
        "price": 15,
        "description": "Item without rating",
        "category": "unknown_future_category",
        "image": "https://fakestoreapi.com/img/item.jpg"
      }
    ]
    ''';

    final products = productFromJson(rawJson);
    expect(products.length, 2);
    expect(products[0].price, 695.0);
    expect(products[0].rating.rate, 4.0);
    expect(products[0].category, Category.JEWELERY);

    expect(products[1].rating.rate, 0.0);
    expect(products[1].rating.count, 0);
    expect(products[1].category, Category.ELECTRONICS);
  });

  test('AppPreference stores and retrieves authentication token', () async {
    expect(AppPreference.getToken(), isNull);
    await AppPreference.setToken('test_token_abcdef');
    expect(AppPreference.getToken(), 'test_token_abcdef');
  });

  test('ProductService.getAllProducts returns products via mock HTTP', () async {
    final service = ProductService();
    final list = await service.getAllProducts();
    expect(list.length, 2);
    expect(list.first.title, 'Fjallraven Backpack');
  });

  test('ProductService handles non-200 HTTP responses and network exceptions safely', () async {
    final service = ProductService();

    _FakeHttpClient.simulatedStatusCode = 500;
    final list500 = await service.getAllProducts();
    expect(list500.isEmpty, true);

    _FakeHttpClient.simulatedStatusCode = 200;
    _FakeHttpClient.simulatedThrow = true;
    final listOffline = await service.getAllProducts();
    expect(listOffline.isEmpty, true);
  });

  test('AuthService.login handles successful login (200 & 201) and sets token', () async {
    final authService = AuthService();

    _FakeHttpClient.simulatedLoginStatusCode = 200;
    _FakeHttpClient.simulatedLoginBody = '{"token": "token_200"}';
    final success200 = await authService.login('johnd', r'm38rmF$');
    expect(success200, true);
    expect(AppPreference.getToken(), 'token_200');

    _FakeHttpClient.simulatedLoginStatusCode = 201;
    _FakeHttpClient.simulatedLoginBody = '{"token": "token_201"}';
    final success201 = await authService.login('johnd', r'm38rmF$');
    expect(success201, true);
    expect(AppPreference.getToken(), 'token_201');
  });

  test('AuthService.login handles failed responses', () async {
    final authService = AuthService();

    _FakeHttpClient.simulatedLoginStatusCode = 401;
    _FakeHttpClient.simulatedLoginBody = 'Unauthorized';
    final failed = await authService.login('wrong', 'creds');
    expect(failed, false);
    expect(AppPreference.getToken(), isNull);
  });

  test('Routes definition contains all required named routes', () {
    expect(appRoute.containsKey(SplashPage.routeName), true);
    expect(appRoute.containsKey(MainPage.routeName), true);
    expect(appRoute.containsKey(DetailPage.routeName), true);
    expect(appRoute.containsKey(LoginPage.routeName), true);
    expect(appRoute.containsKey(NotificationPage.routeName), true);
    expect(appRoutes, equals(appRoute));
  });

  testWidgets('App starts with SplashPage and navigates to MainPage',
      (WidgetTester tester) async {
    await AppPreference.setToken('logged_in_token');
    await tester.pumpWidget(const MyApp());
    expect(find.byType(SplashPage), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.byType(MainPage), findsOneWidget);
    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets('HomePage displays products fetched from API',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const MaterialApp(
        home: HomePage(),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('Categories'), findsOneWidget);
    expect(find.text('Popular Product'), findsOneWidget);
    expect(find.text('New Product'), findsOneWidget);

    expect(find.text('Fjallraven Backpack'), findsWidgets);
    expect(find.text('\$ 109.95'), findsWidgets);
    expect(find.text('MEN_S_CLOTHING'), findsWidgets);
  });

  testWidgets('HomePage gracefully settles when API fails offline',
      (WidgetTester tester) async {
    _FakeHttpClient.simulatedThrow = true;

    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const MaterialApp(
        home: HomePage(),
      ),
    );

    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Categories'), findsOneWidget);
    expect(find.text('Popular Product'), findsOneWidget);
  });

  testWidgets('Navigation from HomePage to DetailPage and pop back',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(
        initialRoute: MainPage.routeName,
        routes: appRoute,
      ),
    );

    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Fjallraven Backpack').first);
    await tester.pumpAndSettle();

    expect(find.byType(DetailPage), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets('HomePage notification icon routes to LoginPage when not logged in',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(
        initialRoute: MainPage.routeName,
        routes: appRoute,
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.notifications_active));
    await tester.pumpAndSettle();

    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
  });

  testWidgets('HomePage notification icon routes to NotificationPage when logged in',
      (WidgetTester tester) async {
    await AppPreference.setToken('logged_in_token_test');

    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(
        initialRoute: MainPage.routeName,
        routes: appRoute,
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.notifications_active));
    await tester.pumpAndSettle();

    expect(find.byType(NotificationPage), findsOneWidget);
    expect(find.text('Notification'), findsOneWidget);
  });

  testWidgets('LoginPage password toggle works correctly',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const MaterialApp(
        home: LoginPage(),
      ),
    );
    await tester.pumpAndSettle();

    final passwordFinder = find.byWidgetPredicate(
      (widget) =>
          widget is TextField && widget.decoration?.hintText == 'Password',
    );
    expect(passwordFinder, findsOneWidget);
    TextField passwordField = tester.widget<TextField>(passwordFinder);
    expect(passwordField.obscureText, true);

    await tester.tap(find.byIcon(Icons.visibility));
    await tester.pumpAndSettle();

    passwordField = tester.widget<TextField>(passwordFinder);
    expect(passwordField.obscureText, false);
  });

  testWidgets('LoginPage shows SnackBar on failed authentication',
      (WidgetTester tester) async {
    _FakeHttpClient.simulatedLoginStatusCode = 401;

    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: LoginPage()),
      ),
    );
    await tester.pumpAndSettle();

    final usernameFinder = find.byWidgetPredicate(
      (widget) =>
          widget is TextField && widget.decoration?.hintText == 'Username',
    );
    await tester.enterText(usernameFinder, 'bad_user');

    final passwordFinder = find.byWidgetPredicate(
      (widget) =>
          widget is TextField && widget.decoration?.hintText == 'Password',
    );
    await tester.enterText(passwordFinder, 'wrong_pass');

    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();

    expect(find.text('Login Failed'), findsOneWidget);
    expect(AppPreference.getToken(), isNull);
  });

  testWidgets('LoginPage successful login stores token and navigates to MainPage',
      (WidgetTester tester) async {
    _FakeHttpClient.simulatedLoginStatusCode = 200;
    _FakeHttpClient.simulatedLoginBody = '{"token": "valid_token_xyz"}';

    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(
        initialRoute: LoginPage.routeName,
        routes: appRoute,
      ),
    );
    await tester.pumpAndSettle();

    final usernameFinder = find.byWidgetPredicate(
      (widget) =>
          widget is TextField && widget.decoration?.hintText == 'Username',
    );
    await tester.enterText(usernameFinder, 'johnd');

    final passwordFinder = find.byWidgetPredicate(
      (widget) =>
          widget is TextField && widget.decoration?.hintText == 'Password',
    );
    await tester.enterText(passwordFinder, r'm38rmF$');

    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();

    expect(AppPreference.getToken(), 'valid_token_xyz');
    expect(find.byType(MainPage), findsOneWidget);
  });

  testWidgets('MainPage bottom navigation tab switching works',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        initialRoute: MainPage.routeName,
        routes: appRoute,
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.byType(BottomNavigationBar), findsOneWidget);

    await tester.tap(find.text('Products'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(Center, 'Product'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.shopping_cart));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(Center, 'Cart'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.favorite));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(Center, 'Favorite'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.person));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(Center, 'Profile'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.home));
    await tester.pumpAndSettle();
    expect(find.text('E-Shop'), findsOneWidget);
  });

  test('AuthService.login handles network exceptions and malformed payloads safely', () async {
    final authService = AuthService();

    // 1. Network exception (SocketException / offline)
    _FakeHttpClient.simulatedThrow = true;
    final offlineResult = await authService.login('johnd', 'pass');
    expect(offlineResult, false);

    // 2. HTTP 200 but empty/missing token JSON
    _FakeHttpClient.simulatedThrow = false;
    _FakeHttpClient.simulatedLoginStatusCode = 200;
    _FakeHttpClient.simulatedLoginBody = '{}';
    final emptyTokenResult = await authService.login('johnd', 'pass');
    expect(emptyTokenResult, false);

    // 3. HTTP 200 but non-JSON / HTML payload
    _FakeHttpClient.simulatedLoginStatusCode = 200;
    _FakeHttpClient.simulatedLoginBody = '<html>Error</html>';
    final nonJsonResult = await authService.login('johnd', 'pass');
    expect(nonJsonResult, false);
  });

  testWidgets('LoginPage does not overflow on small viewports simulating active keyboard',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 500);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const MaterialApp(
        home: LoginPage(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Login'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('HomePage AppBar configures automaticallyImplyLeading as false',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const MaterialApp(
        home: HomePage(),
      ),
    );
    await tester.pumpAndSettle();

    final appBarFinder = find.byType(AppBar);
    expect(appBarFinder, findsOneWidget);
    final AppBar appBar = tester.widget<AppBar>(appBarFinder);
    expect(appBar.automaticallyImplyLeading, false);
  });

  testWidgets('AllProductsPage renders appropriately',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: AllProductsPage(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Product'), findsOneWidget);
  });

  test('CartProvider manages cart items, quantities, totals, and favorites', () {
    final cart = CartProvider();
    final product = Product(
      id: 1,
      title: 'Nike Air Jordan 1 Low OG',
      price: 140.0,
      description: 'Classic sneaker',
      category: Category.SNEAKERS,
      image: 'https://example.com/jordan.jpg',
      rating: Rating(rate: 4.9, count: 100),
      sizes: ['40', '41', '42'],
      colors: ['Black', 'White'],
    );

    expect(cart.items.isEmpty, true);
    expect(cart.totalQuantity, 0);
    expect(cart.totalPrice, 0.0);

    // Add item
    cart.addItem(product, size: '42', color: 'Black', quantity: 1);
    expect(cart.items.length, 1);
    expect(cart.totalQuantity, 1);
    expect(cart.totalPrice, 140.0);

    // Add same item (increments quantity)
    cart.addItem(product, size: '42', color: 'Black', quantity: 2);
    expect(cart.items.length, 1);
    expect(cart.items.first.quantity, 3);
    expect(cart.totalQuantity, 3);
    expect(cart.totalPrice, 420.0);

    // Increment and Decrement
    cart.incrementQuantity(0);
    expect(cart.items.first.quantity, 4);

    cart.decrementQuantity(0);
    expect(cart.items.first.quantity, 3);

    // Add different variant
    cart.addItem(product, size: '41', color: 'White', quantity: 1);
    expect(cart.items.length, 2);
    expect(cart.totalQuantity, 4);
    expect(cart.totalPrice, 560.0);

    // Favorite toggle
    expect(cart.isFavorite(1), false);
    cart.toggleFavorite(1);
    expect(cart.isFavorite(1), true);
    cart.toggleFavorite(1);
    expect(cart.isFavorite(1), false);

    // Remove item and clear cart
    cart.removeItem(0);
    expect(cart.items.length, 1);
    cart.clearCart();
    expect(cart.items.isEmpty, true);
  });

  test('CartProvider creates order with valid EMVCo Bakong KHQR and confirms payment', () async {
    final cart = CartProvider();
    final product = Product(
      id: 1,
      title: 'Nike Air Jordan 1 Low OG',
      price: 140.0,
      description: 'Classic sneaker',
      category: Category.SNEAKERS,
      image: 'https://example.com/jordan.jpg',
      rating: Rating(rate: 4.9, count: 100),
    );
    cart.addItem(product, size: '42', color: 'Black', quantity: 1);

    final order = await cart.createOrderAndKhqr();
    expect(order['transaction_id'], isNotNull);
    expect(order['amount'], 140.0);
    expect(order['qr'], isNotNull);

    // Verify EMVCo compliance using official KhqrSdk
    final validation = KhqrSdk.verify(order['qr']);
    expect(validation.isValid, isTrue, reason: 'Generated KHQR must be a valid EMVCo Bakong QR');

    // Confirm payment
    final confirmed = await cart.confirmPayment(order['transaction_id']);
    expect(confirmed, isTrue);
    expect(cart.items.isEmpty, true);
  });

  testWidgets('DetailPage variant selection and Add to Cart updates provider',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final cart = CartProvider();
    final product = Product(
      id: 1,
      title: 'Nike Air Jordan 1 Low OG',
      price: 140.0,
      description: 'Classic sneaker',
      category: Category.SNEAKERS,
      image: 'https://example.com/jordan.jpg',
      rating: Rating(rate: 4.9, count: 100),
      sizes: ['40', '41', '42'],
      colors: ['Black/White', 'Chicago Red'],
    );

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: cart,
        child: MaterialApp(
          initialRoute: DetailPage.routeName,
          onGenerateRoute: (settings) {
            return MaterialPageRoute(
              settings: RouteSettings(
                name: DetailPage.routeName,
                arguments: product,
              ),
              builder: (ctx) => const DetailPage(),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Nike Air Jordan 1 Low OG'), findsWidgets);
    expect(find.text('SNEAKERS'), findsOneWidget);

    // Select Size 42
    await tester.tap(find.text('42'));
    await tester.pumpAndSettle();

    // Select Color Chicago Red
    await tester.tap(find.text('Chicago Red'));
    await tester.pumpAndSettle();

    // Increment Quantity
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    expect(find.text('2'), findsOneWidget);

    // Tap Add to Cart
    await tester.tap(find.text('Add to Cart'));
    await tester.pumpAndSettle();

    expect(cart.items.length, 1);
    expect(cart.items.first.size, '42');
    expect(cart.items.first.color, 'Chicago Red');
    expect(cart.items.first.quantity, 2);
    expect(cart.totalPrice, 280.0);
  });

  testWidgets('KhqrCardWidget renders real AnajakPay QR without exception', (WidgetTester tester) async {
    const qr = '00020101021230510016abaakhppxxx@abaa01151261108214514320208ABA Bank5204539953038405406140.005802KH5908DY MINEA6010Phnom Penh626068560010PAYWAY@ABA0115565036-353338200209042657264030110501199670013179415507722501131794156877226672100170013F1BF016411FDA6804PLIK63047C0C';
    final typeNumber = QrCode.fromData(data: qr, errorCorrectLevel: QrErrorCorrectLevel.M).typeNumber;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: KhqrCardWidget(
              width: 300.0,
              receiverName: 'DY MINEA',
              amount: 140.0,
              currency: KhqrCurrency.usd,
              qr: qr,
              qrTypeNumber: typeNumber,
              keepIntegerDecimal: false,
              showCurrencySymbol: false,
              alwaysShowBakongIcon: true,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('DY MINEA'), findsOneWidget);
    expect(find.text('140'), findsOneWidget);
    expect(find.text('USD'), findsOneWidget);
  });

  testWidgets('Full flow with DevicePreview and MyApp', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1000, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await AppPreference.setToken('logged_in_token');
    await tester.pumpWidget(const MyApp());
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    // Tap popular product mini cart button
    final miniCart = find.byIcon(Icons.shopping_cart_checkout_sharp).first;
    await tester.tap(miniCart);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // Switch to Cart tab (index 2)
    final cartTab = find.byIcon(Icons.shopping_cart).last;
    await tester.tap(cartTab);
    await tester.pumpAndSettle();

    final payButton = find.text('Pay with ABA KHQR');
    await tester.ensureVisible(payButton);
    await tester.tap(payButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
  });

  testWidgets('CartPage displays items and opens KhqrCardWidget checkout modal with demo confirmation',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await AppPreference.setToken('logged_in_token');
    final cart = CartProvider();
    final product = Product(
      id: 1,
      title: 'Nike Air Jordan 1 Low OG',
      price: 140.0,
      description: 'Classic sneaker',
      category: Category.SNEAKERS,
      image: 'https://example.com/jordan.jpg',
      rating: Rating(rate: 4.9, count: 100),
      sizes: ['42'],
      colors: ['Black'],
    );
    cart.addItem(product, size: '42', color: 'Black', quantity: 1);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: cart,
        child: const MaterialApp(
          home: CartPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Nike Air Jordan 1 Low OG'), findsOneWidget);
    expect(find.text('Size: 42'), findsOneWidget);
    expect(find.text('Black'), findsOneWidget);
    expect(find.text('\$ 140.00'), findsWidgets);
    expect(find.text('Pay with ABA KHQR'), findsOneWidget);

    // Tap Pay with ABA KHQR
    await tester.tap(find.text('Pay with ABA KHQR'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    // Verify KhqrCardWidget modal opens
    expect(find.text('ABA Pay (KHQR)'), findsOneWidget);
    expect(find.byType(KhqrCardWidget), findsOneWidget);
    expect(find.text('ANAJAK STYLE'), findsOneWidget);
    expect(find.text('Simulate Scan & Pay (Demo)'), findsOneWidget);

    // Tap Simulate Scan & Pay (Demo)
    await tester.tap(find.text('Simulate Scan & Pay (Demo)'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Payment Successful!'), findsOneWidget);

    // Dismiss dialog
    await tester.tap(find.text('Done'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    // Verify cart is cleared
    expect(cart.items.isEmpty, true);
  });

  testWidgets('ProfilePage displays login prompt when logged out and profile/orders when logged in',
      (WidgetTester tester) async {
    final cart = CartProvider();

    // Case 1: Logged out
    await AppPreference.clearToken();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: cart,
        child: const MaterialApp(
          home: ProfilePage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('អាណាចក្រ ស្ទាយ — ANAJAK STYLE'), findsOneWidget);
    expect(find.text('Demo Credentials: minea / 123456'), findsOneWidget);
    expect(find.widgetWithText(ElevatedButton, 'Login'), findsOneWidget);

    // Case 2: Logged in
    await AppPreference.setToken('mock_user_token_abc');
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: cart,
        child: const MaterialApp(
          home: ProfilePage(key: Key('logged_in_profile')),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('Shipping Address'), findsOneWidget);
    expect(find.text('Order History'), findsOneWidget);
  });

  testWidgets('FavoritePage displays empty state when no favorites and lists products when favorited',
      (WidgetTester tester) async {
    final cart = CartProvider();

    // Empty state
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: cart,
        child: const MaterialApp(
          home: FavoritePage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No favorite products added yet'), findsOneWidget);

    // Add favorite
    cart.toggleFavorite(1);
    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('Fjallraven Backpack'), findsOneWidget);
  });

  test('Product.fromJson parses case-insensitive fashion categories', () {
    const mixedCaseJson = '''
    [
      {"id": 101, "title": "Sneaker Item", "price": 120, "description": "Desc", "category": "Sneakers", "image": ""},
      {"id": 102, "title": "Watch Item", "price": 250, "description": "Desc", "category": "WATCHES", "image": ""},
      {"id": 103, "title": "Streetwear Item", "price": 80, "description": "Desc", "category": "STREETWEAR", "image": ""},
      {"id": 104, "title": "Hoodie Item", "price": 95, "description": "Desc", "category": "hoodies", "image": ""}
    ]
    ''';

    final products = productFromJson(mixedCaseJson);
    expect(products[0].category, Category.SNEAKERS);
    expect(products[0].categoryLabel, 'Sneakers');

    expect(products[1].category, Category.WATCHES);
    expect(products[1].categoryLabel, 'Watches');

    expect(products[2].category, Category.STREETWEAR);
    expect(products[2].categoryLabel, 'Streetwear');

    expect(products[3].category, Category.HOODIES);
    expect(products[3].categoryLabel, 'Hoodies');
  });

  test('KhqrSdk.verify validates live AnajakPay QR, local EMVCo fallback QR, and rejects tampered CRC', () {
    // 1. Live AnajakPay KHQRcc string
    const liveAnajakQr =
        '00020101021230510016abaakhppxxx@abaa01151261108214514320208ABA Bank5204539953038405406140.005802KH5908DY MINEA6010Phnom Penh626068560010PAYWAY@ABA0115565036-353303050209042657264030110501199670013179415354450501131794155344505672100170013F1BF016411FDA6804PLIK6304C977';
    final verifyLive = KhqrSdk.verify(liveAnajakQr);
    expect(verifyLive.isValid, isTrue, reason: 'Live AnajakPay QR must be valid EMVCo');

    // 2. Local fallback EMVCo QR string
    const localFallbackQr =
        '00020101021230410015anajakstyle@aba01061234560208ABA Bank5204599953038405406140.005802KH5912ANAJAK STYLE6010Phnom Penh62150111QR_TEST_1239934001317942049761580113179420527615863049704';
    final verifyLocal = KhqrSdk.verify(localFallbackQr);
    expect(verifyLocal.isValid, isTrue, reason: 'Local fallback QR must be valid EMVCo');

    // 3. Tampered CRC must be rejected
    final tamperedQr = '${localFallbackQr.substring(0, localFallbackQr.length - 4)}0000';
    final verifyTampered = KhqrSdk.verify(tamperedQr);
    expect(verifyTampered.isValid, isFalse, reason: 'Tampered CRC must fail validation');
  });

  testWidgets('HomePage category tap navigates to AllProductsPage with category pre-filtered',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final cart = CartProvider();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: cart,
        child: MaterialApp(
          initialRoute: '/',
          routes: {
            '/': (_) => const HomePage(),
            AllProductsPage.routeName: (_) => const AllProductsPage(),
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify category "Sneakers" exists on HomePage
    expect(find.text('Sneakers'), findsOneWidget);

    // Tap "Sneakers" category
    await tester.tap(find.text('Sneakers'));
    await tester.pumpAndSettle();

    // Verify AllProductsPage is pushed and "Sneakers" chip is selected
    expect(find.text('Product'), findsOneWidget);
    final FilterChip sneakersChip = tester.widget(
      find.widgetWithText(FilterChip, 'Sneakers'),
    );
    expect(sneakersChip.selected, isTrue);
  });

  testWidgets('DetailPage resets variant selections when navigated with different product',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final cart = CartProvider();
    final productA = Product(
      id: 1,
      title: 'Shoe Product',
      price: 100.0,
      description: 'Shoe desc',
      category: Category.SNEAKERS,
      image: '',
      rating: Rating(rate: 5.0, count: 1),
      sizes: ['40', '41', '42'],
      colors: ['Black', 'White'],
    );
    final productB = Product(
      id: 2,
      title: 'Hoodie Product',
      price: 80.0,
      description: 'Hoodie desc',
      category: Category.HOODIES,
      image: '',
      rating: Rating(rate: 4.5, count: 2),
      sizes: ['S', 'M', 'L'],
      colors: ['Red', 'Navy'],
    );

    // Load Product A
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: cart,
        child: MaterialApp(
          home: Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () => Navigator.pushNamed(
                ctx,
                DetailPage.routeName,
                arguments: productA,
              ),
              child: const Text('Open A'),
            ),
          ),
          onGenerateRoute: (settings) {
            return MaterialPageRoute(
              settings: settings,
              builder: (_) => const DetailPage(),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open A'));
    await tester.pumpAndSettle();

    expect(find.text('Shoe Product'), findsWidgets);
    expect(find.text('40'), findsOneWidget);

    // Select Size 42
    await tester.tap(find.text('42'));
    await tester.pumpAndSettle();

    // Pop back
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    // Load Product B (different product, different sizes)
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: cart,
        child: MaterialApp(
          home: Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () => Navigator.pushNamed(
                ctx,
                DetailPage.routeName,
                arguments: productB,
              ),
              child: const Text('Open B'),
            ),
          ),
          onGenerateRoute: (settings) {
            return MaterialPageRoute(
              settings: settings,
              builder: (_) => const DetailPage(),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open B'));
    await tester.pumpAndSettle();

    expect(find.text('Hoodie Product'), findsWidgets);
    // Verifies size was cleanly reset to Product B's default 'S', not stuck on Product A's '42'
    final ChoiceChip sChip = tester.widget(
      find.widgetWithText(ChoiceChip, 'S'),
    );
    expect(sChip.selected, isTrue);
  });

  testWidgets('SplashPage renders អាណាចក្រ ស្ទាយ — ANAJAK STYLE branding and spinner',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        initialRoute: SplashPage.routeName,
        routes: appRoute,
      ),
    );
    expect(find.text('អាណាចក្រ ស្ទាយ'), findsOneWidget);
    expect(find.text('ANAJAK STYLE'), findsOneWidget);
    expect(find.text('Official ABA KHQR Fashion Store'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.byType(MainPage), findsOneWidget);
  });

  testWidgets(
      'CartProvider.showAddedToast renders floating SnackBar at elevated bottom-right',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () =>
                  CartProvider.showAddedToast(ctx, 'Added Test Sneaker to cart'),
              child: const Text('Trigger Toast'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Trigger Toast'));
    await tester.pump();

    expect(find.text('Added Test Sneaker to cart'), findsOneWidget);
    final SnackBar snackBar = tester.widget(find.byType(SnackBar));
    expect(snackBar.behavior, SnackBarBehavior.floating);
    expect(
      snackBar.margin,
      const EdgeInsets.only(bottom: 72, left: 72, right: 16),
    );
  });

  testWidgets(
      'NotificationPage displays live order alerts, promos, and pops back cleanly',
      (WidgetTester tester) async {
    _FakeHttpClient.simulatedThrow = true;
    final cart = CartProvider();
    final product = Product(
      id: 1,
      title: 'Nike Air Jordan 1 Low OG',
      price: 0.01,
      description: 'Test sneaker',
      category: Category.SNEAKERS,
      image: '',
      rating: Rating(rate: 4.9, count: 10),
    );
    cart.addItem(product, size: '42', color: 'Chicago Red', quantity: 1);
    final order = await cart.createOrderAndKhqr();
    final txId = order['transaction_id'] as String;

    await AppPreference.setToken('logged_in_token_test');
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: cart,
        child: MaterialApp(
          initialRoute: MainPage.routeName,
          routes: appRoute,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Navigate to NotificationPage via bell icon
    await tester.tap(find.byIcon(Icons.notifications_active));
    await tester.pumpAndSettle();

    expect(find.byType(NotificationPage), findsOneWidget);
    expect(find.text('Awaiting ABA KHQR Payment — $txId'), findsOneWidget);
    expect(find.text('Live ABA KHQR Test Ready (\$0.01)'), findsOneWidget);

    // Tap Back arrow in AppBar to return to HomePage
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets(
      'ProfilePage displays itemized order line items and completes PENDING payment',
      (WidgetTester tester) async {
    _FakeHttpClient.simulatedThrow = true;
    final cart = CartProvider();
    final product = Product(
      id: 1,
      title: 'Nike Air Jordan 1 Low OG',
      price: 0.01,
      description: 'Test sneaker',
      category: Category.SNEAKERS,
      image: '',
      rating: Rating(rate: 4.9, count: 10),
    );
    cart.addItem(product, size: '42', color: 'Chicago Red', quantity: 2);
    await cart.createOrderAndKhqr();

    await AppPreference.setToken('mock_user_token_abc');
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: cart,
        child: const MaterialApp(
          home: ProfilePage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify itemized line item & PENDING badge
    expect(
      find.text('2x Nike Air Jordan 1 Low OG (42 • Chicago Red)'),
      findsOneWidget,
    );
    expect(find.text('PENDING'), findsOneWidget);
    expect(find.text('Complete Payment'), findsOneWidget);

    // Tap Complete Payment
    await tester.tap(find.text('Complete Payment'));
    await tester.pumpAndSettle();

    expect(find.text('PAID'), findsOneWidget);
    expect(find.text('Complete Payment'), findsNothing);
  });

  testWidgets(
      'CartPage requires Login before checkout when logged out, returns to Cart, edits shipping address, and opens Order Delivery Tracking',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await AppPreference.clearToken();
    final cart = CartProvider();
    final product = Product(
      id: 1,
      title: 'Nike Air Jordan 1 Low OG',
      price: 0.01,
      description: 'Test sneaker',
      category: Category.SNEAKERS,
      image: '',
      rating: Rating(rate: 4.9, count: 10),
    );
    cart.addItem(product, size: '42', color: 'Black', quantity: 1);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: cart,
        child: const MaterialApp(
          home: CartPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Tap Pay with ABA KHQR while logged out -> should redirect to LoginPage
    await tester.tap(find.text('Pay with ABA KHQR'));
    await tester.pumpAndSettle();

    expect(find.byType(LoginPage), findsOneWidget);
    expect(
      find.text('Demo Login: minea / 123456 (Tap to Autofill)'),
      findsOneWidget,
    );

    // 2. Tap autofill chip and tap Login -> returns to CartPage and opens KHQR modal
    await tester.tap(find.text('Demo Login: minea / 123456 (Tap to Autofill)'));
    await tester.pump();
    await tester.tap(find.text('Login'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(AppPreference.getToken(), isNotNull);
    expect(find.text('ABA Pay (KHQR)'), findsOneWidget);

    // 3. Simulate Scan & Pay (Demo)
    await tester.tap(find.text('Simulate Scan & Pay (Demo)'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Payment Successful!'), findsOneWidget);
    expect(find.text('Track Order'), findsOneWidget);

    // 4. Tap Track Order -> opens Order Delivery Tracking sheet
    await tester.tap(find.text('Track Order'));
    await tester.pumpAndSettle();

    expect(find.text('Order Delivery Tracking'), findsOneWidget);
    expect(find.text('Packed at Warehouse'), findsOneWidget);
    expect(find.text('Simulate Next Delivery Step (Demo)'), findsOneWidget);

    // 5. Advance delivery step
    await tester.tap(find.text('Simulate Next Delivery Step (Demo)'));
    await tester.pumpAndSettle();

    expect(find.text('Out for Delivery in Phnom Penh'), findsOneWidget);
  });

  testWidgets(
      'ProfilePage Sign Up button opens LoginPage in Sign Up mode, registers new user, and displays their profile',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await AppPreference.clearToken();
    final cart = CartProvider();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: cart,
        child: MaterialApp(
          initialRoute: '/profile_host',
          routes: {
            '/profile_host': (_) => const ProfilePage(),
            LoginPage.routeName: (_) => const LoginPage(),
            MainPage.routeName: (_) => const MainPage(),
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify Sign Up button is visible alongside Login on ProfilePage
    expect(find.widgetWithText(ElevatedButton, 'Login'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Sign Up'), findsOneWidget);

    // Tap Sign Up button -> opens LoginPage directly in Sign Up mode
    await tester.tap(find.widgetWithText(OutlinedButton, 'Sign Up'));
    await tester.pumpAndSettle();

    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.text('Create Account'), findsOneWidget);

    // Fill in Sign Up fields
    TextField findField(String hint) => tester.widget<TextField>(
          find.byWidgetPredicate(
            (w) => w is TextField && w.decoration?.hintText == hint,
          ),
        );
    findField('Full Name').controller!.text = 'Sokha Chan';
    findField('Username').controller!.text = 'sokha';
    findField('Password').controller!.text = 'password123';
    findField('Phone Number').controller!.text = '012 999 888';
    findField('Shipping Address').controller!.text =
        'BKK1, Chamkarmon, Phnom Penh';
    await tester.pump();

    // Tap Sign Up submit button
    await tester.tap(find.text('Sign Up'));
    await tester.pumpAndSettle();

    // Verify returned to ProfilePage with new user's profile and shipping address
    expect(AppPreference.getToken(), isNotNull);
    expect(find.text('Sokha Chan'), findsOneWidget);
    expect(find.text('@sokha'), findsOneWidget);
    expect(find.text('BKK1, Chamkarmon, Phnom Penh'), findsOneWidget);
  });
}

