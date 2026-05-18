import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zubichats/config/theme/app_theme.dart';
import 'package:zubichats/data/repositories/chat_repository.dart';
import 'package:zubichats/data/services/service_locator.dart';
import 'package:zubichats/logic/cubits/auth/auth_cubit.dart';
import 'package:zubichats/logic/cubits/auth/auth_state.dart';
import 'package:zubichats/logic/observer/app_life_cycle_observer.dart';
import 'package:zubichats/presentation/home/home_screen.dart';
import 'package:zubichats/presentation/screens/auth/login_screen.dart';
import 'package:zubichats/router/app_router.dart';

void main() async {
  await setupServiceLocator();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  AppLifeCycleObserver? _lifeCycleObserver;
  StreamSubscription<AuthState>? _authSubscription;

  @override
  void initState() {
    super.initState();
    _authSubscription = getIt<AuthCubit>().stream.listen(_onAuthStateChanged);
  }

  void _onAuthStateChanged(AuthState state) {
    if (state.status == AuthStatus.authenticated && state.user != null) {
      if (_lifeCycleObserver != null) return;
      _lifeCycleObserver = AppLifeCycleObserver(
        userId: state.user!.uid,
        chatRepository: getIt<ChatRepository>(),
      );
      WidgetsBinding.instance.addObserver(_lifeCycleObserver!);
      return;
    }
    _removeLifeCycleObserver();
  }

  void _removeLifeCycleObserver() {
    final observer = _lifeCycleObserver;
    if (observer == null) return;
    WidgetsBinding.instance.removeObserver(observer);
    _lifeCycleObserver = null;
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _removeLifeCycleObserver();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: MaterialApp(
        navigatorKey: getIt<AppRouter>().navigatorKey,
        title: 'ZubiChats',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: BlocBuilder<AuthCubit, AuthState>(
          bloc: getIt<AuthCubit>(),
          builder: (context, state) {
            if (state.status == AuthStatus.initial) {
              return Scaffold(body: Center(child: CircularProgressIndicator()));
            }
            if (state.status == AuthStatus.authenticated) {
              return HomeScreen();
            }
            return LoginScreen();
          },
        ),
      ),
    );
  }
}
