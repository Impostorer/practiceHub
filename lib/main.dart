// main.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

// Сервисы
import 'services/auth_service.dart';
import 'services/api_service.dart';
import 'services/shared_preferences_service.dart';

// Провайдеры
import 'src/core/providers/auth_provider.dart';
import 'src/core/providers/subject_provider.dart';
import 'src/core/providers/practice_provider.dart';
import 'src/core/providers/task_provider.dart';

// Экраны
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/home_screen.dart';
import 'screens/subjects_screen.dart';
import 'screens/create_subject_screen.dart';
import 'screens/subject_detail_screen.dart';
import 'screens/create_practice_screen.dart';
import 'screens/practice_detail_screen.dart';

// Студенческие экраны
import 'screens/student/student_home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Инициализация SharedPreferencesService
  final sharedPreferences = await SharedPreferencesService.getInstance();

  runApp(MyApp(sharedPreferences: sharedPreferences));
}

class MyApp extends StatelessWidget {
  final SharedPreferencesService sharedPreferences;

  const MyApp({super.key, required this.sharedPreferences});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<SharedPreferencesService>(
          create: (_) => sharedPreferences,
        ),
        Provider<AuthService>(
          create: (context) => AuthService(
            sharedPreferences: context.read<SharedPreferencesService>(),
          ),
        ),
        Provider<ApiService>(
          create: (context) => ApiService(
            sharedPreferences: context.read<SharedPreferencesService>(),
          ),
        ),
        ChangeNotifierProvider<AuthProvider>(
          create: (context) => AuthProvider(
            authService: context.read<AuthService>(),
            sharedPreferences: context.read<SharedPreferencesService>(),
          ),
        ),
        ChangeNotifierProvider<SubjectProvider>(
          create: (context) => SubjectProvider(
            context.read<ApiService>(),
          ),
        ),
        ChangeNotifierProvider<PracticeProvider>(
          create: (context) => PracticeProvider(
            context.read<ApiService>(),
          ),
        ),
        ChangeNotifierProvider<TaskProvider>(
          create: (context) => TaskProvider(
            context.read<ApiService>(),
          ),
        ),
      ],
      child: MaterialApp(
        title: 'School Platform',
        theme: ThemeData(
          primarySwatch: Colors.blue,
          useMaterial3: true,
          appBarTheme: const AppBarTheme(
            elevation: 0,
            centerTitle: true,
          ),
        ),
        initialRoute: '/',
        routes: {
          '/': (context) => const AuthWrapper(),
          '/login': (context) => const LoginScreen(),
          '/register': (context) => const RegisterScreen(),
          '/home': (context) => const HomeScreen(),
          '/student-home': (context) => const StudentHomeScreen(),
          '/subjects': (context) => const SubjectsScreen(),
          '/create-subject': (context) => const CreateSubjectScreen(),
          '/subject-detail': (context) => const SubjectDetailScreen(),
          '/create-practice': (context) => const CreatePracticeScreen(),
          '/practice-detail': (context) => const PracticeDetailScreen(),
        },
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  bool _isInitializing = true;
  String? _userRole;

  @override
  void initState() {
    super.initState();
    _checkAuthSync();
  }

  void _checkAuthSync() {
    final sharedPreferences = SharedPreferencesService();
    
    final token = sharedPreferences.getAccessToken();
    final role = sharedPreferences.getRole();
    
    print('🔍 СИНХРОННАЯ ПРОВЕРКА: token=${token != null}, role=$role');
    
    _userRole = role;
    _isInitializing = false;
    
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      await authProvider.checkAuthStatus();
      if (mounted) {
        setState(() {
          _userRole = sharedPreferences.getRole();
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isInitializing) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 20),
              Text('Загрузка приложения...'),
            ],
          ),
        ),
      );
    }

    final hasToken = Provider.of<SharedPreferencesService>(context, listen: false).getAccessToken() != null;

    if (!hasToken) {
      return const LoginScreen();
    }

    print('🔍 ФИНАЛЬНАЯ роль для экрана: $_userRole');
    
    if (_userRole == 'student') {
      return const StudentHomeScreen();
    } else {
      return const HomeScreen();
    }
  }
}