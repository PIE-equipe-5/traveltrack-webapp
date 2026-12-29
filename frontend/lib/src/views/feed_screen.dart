import 'package:flutter/material.dart';
import 'package:traveltrack/src/constants/app_strings.dart';

class FeedScreen extends StatelessWidget {
  const FeedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.feedTitle)),
      body: Center(child: Text(AppStrings.feedComingSoon)),
    );
  }
}
