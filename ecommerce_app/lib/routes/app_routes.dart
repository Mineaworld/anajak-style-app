import 'package:ecommerce_app/views/detail_page.dart';
import 'package:ecommerce_app/views/login_page.dart';
import 'package:ecommerce_app/views/main_page.dart';
import 'package:ecommerce_app/views/notification_page.dart';
import 'package:ecommerce_app/views/splash_page.dart';
import 'package:flutter/material.dart';

Map<String, WidgetBuilder> appRoute = {
  SplashPage.routeName: (context) => const SplashPage(),
  MainPage.routeName: (context) => const MainPage(),
  DetailPage.routeName: (context) => const DetailPage(),
  LoginPage.routeName: (context) => const LoginPage(),
  NotificationPage.routeName: (context) => const NotificationPage(),
};

Map<String, WidgetBuilder> appRoutes = appRoute;
