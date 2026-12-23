import 'dart:ui';
import 'package:device_preview/device_preview.dart';
import 'package:ecommerce_app/configs/app_preference.dart';
import 'package:ecommerce_app/providers/cart_provider.dart';
import 'package:ecommerce_app/routes/app_routes.dart';
import 'package:ecommerce_app/views/splash_page.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppPreference.init();
  runApp(
    DevicePreview(
      enabled: !kReleaseMode,
      builder: (context) => const MyApp(),
    ),
  );
}

class AppScrollBehavior extends MaterialScrollBehavior {
  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
      };
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => CartProvider(),
      child: MaterialApp(
        title: 'អាណាចក្រ ស្ទាយ',
        scrollBehavior: AppScrollBehavior(),
        locale: DevicePreview.locale(context),
        builder: DevicePreview.appBuilder,
        debugShowCheckedModeBanner: false,
        initialRoute: SplashPage.routeName,
        routes: appRoute,
      ),
    );
  }
}
