import 'package:flutter/material.dart';
import 'database/database_helper.dart';
import 'screens/home_screen.dart';
import 'screens/teacher_home_screen.dart'; // To be created
import 'services/sync_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/login_screen.dart';

final ValueNotifier<bool> dataSaverNotifier = ValueNotifier<bool>(false);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DatabaseHelper.instance.loadInitialLessons();
  SyncService.instance.startListening();
  SyncService.instance.syncNow();

  final prefs = await SharedPreferences.getInstance();
  final bool isLoggedIn = prefs.containsKey('jwt_token');
  final String? role = prefs.getString('user_role');

  runApp(OfflineLearningApp(isLoggedIn: isLoggedIn, role: role));
}

class OfflineLearningApp extends StatelessWidget {
  final bool isLoggedIn;
  final String? role;
  const OfflineLearningApp({Key? key, required this.isLoggedIn, this.role}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: dataSaverNotifier,
      builder: (context, isDataSaverOn, child) {
        return MaterialApp(
          title: 'Vidyodaya Platform',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            primarySwatch: Colors.teal,
            scaffoldBackgroundColor: isDataSaverOn ? Colors.black : Colors.grey[50],
          ),
          home: _getHome(),
        );
      }
    );
  }

  Widget _getHome() {
    if (!isLoggedIn) return const LoginScreen();
    if (role == 'teacher') return const TeacherHomeScreen();
    return const HomeScreen();
  }
}
