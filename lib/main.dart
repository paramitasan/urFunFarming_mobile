// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';
import 'package:urfunfarming_mobile/screens/app_shell.dart';
import 'package:urfunfarming_mobile/theme.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.marketApi});

  /// Tests pass a mock so they never reach the real server.
  final MarketApi? marketApi;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'UrFunFarming',
      debugShowCheckedModeBanner: false,
      theme: appTheme(),
      home: AppShell(marketApi: marketApi),
    );
  }
}
