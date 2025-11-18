// lib/widgets/api_status_banner.dart

import 'package:flutter/material.dart';
import '../managers/questions_manager.dart';

class ApiStatusBanner extends StatelessWidget {
  final QuestionManager questionManager;

  const ApiStatusBanner({Key? key, required this.questionManager}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<bool>(
      stream: questionManager.apiHealthStream,
      initialData: false,
      builder: (context, healthSnapshot) {
        if (healthSnapshot.data!) return SizedBox.shrink();
        
        return Container(
          width: double.infinity,
          padding: EdgeInsets.all(8),
          color: Colors.orange[100],
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.warning, size: 16, color: Colors.orange),
              SizedBox(width: 8),
              Text(
                'TTS service unavailable - audio will not play',
                style: TextStyle(fontSize: 12, color: Colors.orange[800]),
              ),
            ],
          ),
        );
      },
    );
  }
}