import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:provider/provider.dart';
import 'package:quiz_generator_app/Provider/theme_provider.dart';
import 'package:quiz_generator_app/screens/home_page.dart';

import '../services/api_service.dart';
import 'study_hub_page.dart';

class LoadingScreen extends StatefulWidget {
  final String youtubeLink;
  const LoadingScreen({super.key, required this.youtubeLink});

  @override
  State<LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen> {
  @override
  void initState() {
    super.initState();
    log('[INIT] LoadingScreen initState called');
    generateQuiz();
  }

  Future<void> generateQuiz() async {
    log('[STEP 1] generateQuiz() started');
    log('[STEP 2] Received YouTube link: ${widget.youtubeLink}');
    log('[STEP 3] Backend URL: ${ApiService.baseUrl}/api/process-video');

    try {
      final result = await ApiService.processVideo(widget.youtubeLink);
      log('[STEP 4] ProcessVideoResult received. VideoId: ${result.videoId}, Cached: ${result.cached}, MCQs: ${result.quiz.length}');

      await Future.delayed(const Duration(seconds: 2));

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => StudyHubPage(result: result)),
      );
    } catch (e, st) {
      log('[EXCEPTION] ${e.toString()}');
      log('[STACKTRACE]\n$st');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          content: Text(e.toString().replaceFirst('Exception: ', '')),
        ),
      );
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => HomePage()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode;
    log('[BUILD] LoadingScreen build()');
    return Scaffold(
      backgroundColor: isDark
          ? const Color(0xff000000)
          : const Color(0xfff8f9fc),
      body: Center(
        child: Lottie.asset(
          isDark
              ? 'Assets/Lottie/Loader_black.json'
              : 'Assets/Lottie/Loader_white.json',
          width: 600,
          height: 600,
        ),
      ),
    );
  }
}
