import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:safewalk/providers/theme_provider.dart';
import 'package:safewalk/providers/tips_provider.dart';
import 'package:safewalk/screens/profile_screen.dart';
import 'providers/user_provider.dart';
import 'screens/login_screen.dart';
import 'screens/signup_screen.dart';
import 'main_navigation.dart';
import 'firebase_options.dart';
import 'services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Initialize notification service
  await NotificationService().initialize();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => UserProvider()),
        ChangeNotifierProvider(create: (_) => TipsProvider()),
      ],
      child: SafeWalkApp(),
    ),
  );
}

class SafeWalkApp extends StatelessWidget {
  const SafeWalkApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final userProvider = Provider.of<UserProvider>(context);
    final userEmail = userProvider.user?.email ?? '';
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SafeWalk',
      themeMode: themeProvider.currentTheme,
      theme: ThemeData(
        primarySwatch: Colors.deepPurple,
        brightness: Brightness.light,
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        primarySwatch: Colors.deepPurple,
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      home: AuthWrapper(),
      routes: {
        '/login': (_) => LoginScreen(),
        '/signup': (_) => SignupScreen(),
        '/profile': (context) => ProfileScreen(),
        '/home': (context) => MainNavigation(userEmail: userEmail),
      },
    );
  }
}

class AuthWrapper extends StatefulWidget {
  @override
  _AuthWrapperState createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    // Initialize user provider
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    await userProvider.initializeUser();

    // Initialize tips if user is logged in
    if (userProvider.isLoggedIn) {
      final tipsProvider = Provider.of<TipsProvider>(context, listen: false);
      await tipsProvider.initializeTips();
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        if (snapshot.hasData && snapshot.data != null) {
          // User is logged in
          final userProvider = Provider.of<UserProvider>(
            context,
            listen: false,
          );
          final userEmail = userProvider.user?.email ?? '';
          return MainNavigation(userEmail: userEmail);
        } else {
          // User is not logged in
          return LoginScreen();
        }
      },
    );
  }
}
