import 'package:flutter/material.dart';

import '../core/components/audio_settings_button.dart';

class LearningRouteObserver extends RouteObserver<ModalRoute<void>> {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route.settings.name != audioSettingsRoute) {
      super.didPush(route, previousRoute);
    }
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route.settings.name != audioSettingsRoute) {
      super.didPop(route, previousRoute);
    }
  }
}

final learningRouteObserver = LearningRouteObserver();
