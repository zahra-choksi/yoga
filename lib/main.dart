import 'package:flutter/material.dart';
import 'core/services/service_loader.dart';
import 'features/models/yoga_session.dart';
import 'features/screens/session_screeens.dart';


void main() {
  runApp(const YogaApp());
}

class YogaApp extends StatelessWidget {
  const YogaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Yoga Session',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: FutureBuilder<YogaSession>(
        future: SessionLoader.loadSession(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          return SessionScreen(session: snapshot.data!);
        },
      ),
    );
  }
}
