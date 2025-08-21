import 'dart:convert';
import 'package:flutter/services.dart';
import '../../features/models/yoga_session.dart';


class SessionLoader {
  static Future<YogaSession> loadSession() async {
    final data = await rootBundle.loadString('assets/session.json');
    final Map<String, dynamic> jsonResult = json.decode(data);
    return YogaSession.fromJson(jsonResult);
  }
}
