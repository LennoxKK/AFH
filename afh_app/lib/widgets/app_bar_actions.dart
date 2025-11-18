// lib/widgets/app_bar_actions.dart

import 'package:flutter/material.dart';
import '../managers/questions_manager.dart';

class AppBarActions extends StatelessWidget {
  final QuestionManager questionManager;

  const AppBarActions({Key? key, required this.questionManager}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // API Health Indicator
        StreamBuilder<bool>(
          stream: questionManager.apiHealthStream,
          initialData: false,
          builder: (context, healthSnapshot) {
            return IconButton(
              icon: Icon(
                healthSnapshot.data! ? Icons.cloud_done : Icons.cloud_off,
                color: healthSnapshot.data! ? Colors.green : Colors.red,
              ),
              onPressed: !healthSnapshot.data! 
                  ? () => questionManager.retryApiConnection()
                  : null,
              tooltip: healthSnapshot.data! 
                  ? 'API Connected' 
                  : 'API Disconnected - Tap to retry',
            );
          },
        ),
        // Auto-play Toggle
        StreamBuilder<bool>(
          stream: questionManager.autoPlayStream,
          initialData: true,
          builder: (context, snapshot) {
            return IconButton(
              icon: Icon(snapshot.data! ? Icons.volume_up : Icons.volume_off),
              onPressed: () => questionManager.toggleAutoPlay(),
              tooltip: snapshot.data! ? 'Auto-play ON' : 'Auto-play OFF',
            );
          },
        ),
      ],
    );
  }
}