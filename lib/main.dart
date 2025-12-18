// main.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

// Сервисы
import 'services/auth_service.dart' as auth_service;
import 'services/api_service.dart';
import 'services/shared_preferences_service.dart';

// Провайдеры
import 'src/core/providers/auth_provider.dart' as auth_provider;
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
        // Сервисы как провайдеры
        Provider<SharedPreferencesService>(
          create: (_) => sharedPreferences,
        ),
        Provider<auth_service.AuthService>(
          create: (context) => auth_service.AuthService(
            sharedPreferences: context.read<SharedPreferencesService>(),
          ),
        ),
        Provider<ApiService>(
          create: (context) => ApiService(
            sharedPreferences: context.read<SharedPreferencesService>(),
          ),
        ),

        // Провайдеры состояния
        ChangeNotifierProvider<auth_provider.AuthProvider>(
          create: (context) => auth_provider.AuthProvider(
            authService: context.read<auth_service.AuthService>(), // Имя параметра
            sharedPreferences: context.read<SharedPreferencesService>(), // Имя параметра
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

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
  final authProvider = Provider.of<auth_provider.AuthProvider>(context, listen: false);
  
  try {
    // Проверяем статус авторизации
    await authProvider.checkAuthStatus(); // Теперь используем публичный метод
  } catch (e) {
    print('Ошибка инициализации: $e');
  } finally {
    if (mounted) {
      setState(() {
        _isInitializing = false;
      });
    }
  }
}

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<auth_provider.AuthProvider>(context);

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

    if (authProvider.isAuthenticated) {
      return const HomeScreen();
    } else {
      return const LoginScreen();
    }
  }
}
