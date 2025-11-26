import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'search_form_screen.dart';
import 'my_bookings_screen.dart';
import 'profile_screen.dart';
import '../blocs/theme/theme_bloc.dart';
import '../blocs/theme/theme_state.dart';
import '../blocs/theme/theme_event.dart';
import '../blocs/auth/auth_bloc.dart';

class MainTabScreen extends StatefulWidget {
  final int initialTabIndex;
  
  const MainTabScreen({super.key, this.initialTabIndex = 0});

  @override
  State<MainTabScreen> createState() => _MainTabScreenState();
}

class _MainTabScreenState extends State<MainTabScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTabIndex,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, authState) {
        String userEmail = 'user@example.com';
        if (authState is Authenticated && authState.user != null) {
          userEmail = authState.user!.email;
        }
        
        return Scaffold(
          appBar: AppBar(
            toolbarHeight: 150,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text('SkyScan', style: TextStyle(fontWeight: FontWeight.bold)),
                SizedBox(height: 14),
                Text('Find and manage your flights', style: TextStyle(fontSize: 14, color: Colors.grey),),
              ],
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: BlocBuilder<ThemeBloc, ThemeState>(
                  builder: (context, state) {
                    if (state is ThemeLoaded) {
                      return IconButton(
                        icon: Icon(
                          state.themeMode == ThemeMode.dark
                              ? Icons.light_mode
                              : Icons.dark_mode,
                        ),
                        onPressed: () {
                          context.read<ThemeBloc>().add(ToggleTheme());
                        },
                      );
                    }
                    return const SizedBox.shrink();
                  },
                ),
              ),
            ],
            bottom: TabBar(
              controller: _tabController,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              labelColor: Theme.of(context).colorScheme.primary,
              unselectedLabelColor: Theme.of(context).textTheme.bodyLarge?.color?.withValues(alpha: 0.5) ?? Colors.grey,
              indicatorColor: Theme.of(context).colorScheme.primary,
              indicatorWeight: 3.0,
              indicatorSize: TabBarIndicatorSize.tab,
              labelStyle: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
              unselectedLabelStyle: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
              tabs: const [
                Tab(text: 'Search Flights'),
                Tab(text: 'My Bookings'),
                Tab(text: 'Profile'),
              ],
            ),
          ),
          body: TabBarView(
            controller: _tabController,
            children: [
              SearchFormScreen(),
              MyBookingsScreen(userEmail: userEmail),
              ProfileScreen(),
            ],
          ),
        );
      },
    );
  }
}