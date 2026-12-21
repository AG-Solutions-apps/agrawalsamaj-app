import 'package:flutter/material.dart';

import '../models/image_url_helper.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';
import '../services/session_service.dart';
import 'about_screen.dart';
import 'committee_screen.dart';
import 'family_screen.dart';
import 'home_screen.dart';
import 'login_screen.dart';
import 'profile_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  final SessionData initialSession;
  final ApiService apiService;
  final SessionService sessionService;

  const MainNavigationScreen({
    super.key,
    required this.initialSession,
    required this.apiService,
    required this.sessionService,
  });

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  late SessionData _session;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _session = widget.initialSession;
  }

  Future<void> _handleEventRegistered(int eventId) async {
    final updatedUser = _session.user.withAddedEventEntry(eventId);
    setState(() {
      _session = _session.copyWith(user: updatedUser);
    });
    await widget.sessionService.updateUser(updatedUser);
  }

  Future<void> _handleProfileUpdated(
    UserModel fetchedUser,
    ImageUrlSet fetchedImageUrls,
  ) async {
    final mergedUser = _session.user.mergeWithProfile(fetchedUser);
    final updatedSession = _session.copyWith(
      user: mergedUser,
      memberImageUrls: fetchedImageUrls.baseUrl != null
          ? fetchedImageUrls
          : _session.memberImageUrls,
    );
    setState(() => _session = updatedSession);
    await widget.sessionService.saveSession(updatedSession);
  }

  Future<void> _handleFamilyCountUpdated(int newNoOfFamily) async {
    final updatedUser = _session.user.withNoOfFamily(newNoOfFamily);
    setState(() {
      _session = _session.copyWith(user: updatedUser);
    });
    await widget.sessionService.updateUser(updatedUser);
  }

  Future<void> _handleLogout() async {
    await widget.sessionService.clearSession();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => LoginScreen(
          apiService: widget.apiService,
          sessionService: widget.sessionService,
        ),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(
        session: _session,
        apiService: widget.apiService,
        onEventRegistered: _handleEventRegistered,
        onSessionExpired: _handleLogout,
      ),
      AboutScreen(company: _session.company),
      CommitteeScreen(
        apiService: widget.apiService,
        token: _session.token,
      ),
      FamilyScreen(
        token: _session.token,
        user: _session.user,
        apiService: widget.apiService,
        onFamilyCountUpdated: _handleFamilyCountUpdated,
        onSessionExpired: _handleLogout,
      ),
      ProfileScreen(
        token: _session.token,
        user: _session.user,
        memberImageUrls: _session.memberImageUrls,
        apiService: widget.apiService,
        onProfileUpdated: _handleProfileUpdated,
        onLogout: _handleLogout,
        onSessionExpired: _handleLogout,
      ),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: pages,
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: Color(0xFFE9DFDA), width: 1)),
        ),
        child: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: (index) {
            setState(() => _selectedIndex = index);
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.info_outline_rounded),
              selectedIcon: Icon(Icons.info_rounded),
              label: 'About',
            ),
            NavigationDestination(
              icon: Icon(Icons.groups_outlined),
              selectedIcon: Icon(Icons.groups_rounded),
              label: 'Committee',
            ),
            NavigationDestination(
              icon: Icon(Icons.family_restroom_outlined),
              selectedIcon: Icon(Icons.family_restroom_rounded),
              label: 'Family',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}
