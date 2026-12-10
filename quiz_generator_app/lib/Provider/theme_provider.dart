import 'package:flutter/material.dart';

class ThemeProvider extends ChangeNotifier {
  bool get isDarkMode => true;

  ThemeMode get themeMode => ThemeMode.dark;
}
