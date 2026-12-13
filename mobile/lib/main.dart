import 'core/theme/theme_preferences.dart';
import 'core/components/reference_design.dart';
import 'app/app_session.dart';
import 'app/navigation_plan.dart';

import 'package:flutter/material.dart';

import 'app/app.dart';
import 'core/api/learning_session.dart';
import 'core/api/bacatepat_api.dart';
import 'core/feedback/feedback_preferences.dart';
import 'core/feedback/feedback_manager.dart';
import 'core/audio/audio_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (LearningSession.enabled) {
    try {
      await LearningSession.restore();
    } on ApiError {
      LearningSession.clear();
    }
  }
  await ThemePreferences.instance.load();
  await ReadingPreferences.instance.load();
  await AudioPreferences.instance.load();
  await FeedbackPreferences.instance.load();
  MobileFeedback.instance;
  ThemePreferences.instance.setTeacher(AppSession.role == AppRole.teacher);
  runApp(const BacaTepatApp());
}
