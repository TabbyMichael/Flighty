import 'package:bloc/bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/api_service.dart';
import '../../models/user.dart';

part 'auth_event.dart';
part 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final ApiService _apiService;

  AuthBloc({ApiService? apiService})
    : _apiService = apiService ?? ApiService(),
      super(AuthInitial()) {
    on<AppStarted>(_onAppStarted);
    on<LoggedIn>(_onLoggedIn);
    on<LoggedOut>(_onLoggedOut);
    on<LoginRequested>(_onLoginRequested);
    on<SignupRequested>(_onSignupRequested);
    on<RefreshTokenRequested>(_onRefreshTokenRequested);
    on<LoadUserProfile>(_onLoadUserProfile);
  }

  Future<void> _onAppStarted(AppStarted event, Emitter<AuthState> emit) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    
    if (token != null) {
      // Try to load user profile
      try {
        final user = await _apiService.getUserProfile(token);
        emit(Authenticated(token: token, user: user));
      } catch (e) {
        // If we can't load the user profile, still authenticate
        emit(Authenticated(token: token, user: null));
      }
    } else {
      emit(Unauthenticated());
    }
  }

  Future<void> _onLoggedIn(LoggedIn event, Emitter<AuthState> emit) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', event.token);
    
    // Try to load user profile
    try {
      final user = await _apiService.getUserProfile(event.token);
      emit(Authenticated(token: event.token, user: user));
    } catch (e) {
      // If we can't load the user profile, still authenticate
      emit(Authenticated(token: event.token, user: null));
    }
  }

  Future<void> _onLoggedOut(LoggedOut event, Emitter<AuthState> emit) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    emit(Unauthenticated());
  }

  Future<void> _onLoginRequested(LoginRequested event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      final response = await _apiService.login(
        event.email,
        event.password,
      );
      add(LoggedIn(token: response.accessToken));
    } catch (e) {
      emit(AuthError(message: e.toString()));
    }
  }

  Future<void> _onSignupRequested(SignupRequested event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      final response = await _apiService.signup(
        event.email,
        event.password,
        event.fullName,
      );
      add(LoggedIn(token: response.accessToken));
    } catch (e) {
      emit(AuthError(message: e.toString()));
    }
  }

  Future<void> _onRefreshTokenRequested(RefreshTokenRequested event, Emitter<AuthState> emit) async {
    // Implement token refresh logic if needed
    emit(state); // For now, just keep the current state
  }
  
  Future<void> _onLoadUserProfile(LoadUserProfile event, Emitter<AuthState> emit) async {
    if (state is Authenticated) {
      final authenticatedState = state as Authenticated;
      try {
        final user = await _apiService.getUserProfile(authenticatedState.token);
        emit(Authenticated(token: authenticatedState.token, user: user));
      } catch (e) {
        // If we can't load the user profile, keep the current state
        emit(authenticatedState);
      }
    }
  }
}