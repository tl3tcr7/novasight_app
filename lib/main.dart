import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'theme/app_theme.dart';
import 'l10n/app_localizations.dart';
import 'services/glasses_service.dart';
import 'services/voice_service.dart';
import 'services/haptic_service.dart';
import 'services/locale_service.dart';
import 'services/user_service.dart';
import 'services/location_service.dart';
import 'services/family_service.dart';
import 'services/notification_service.dart';
import 'services/social_auth_service.dart';
import 'screens/intro_screen.dart';
import 'screens/home_screen.dart';
import 'screens/family_home_screen.dart';
import 'screens/location_screen.dart';
import 'screens/family_screen.dart';
import 'screens/family_alerts_screen.dart';
import 'screens/bluetooth_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/chatbot_screen.dart';
import 'screens/live_detection_screen.dart';
import 'widgets/voice_command_sheet.dart';


void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp();
    await NotificationService.instance.init();
  } catch (e) {
    debugPrint('Firebase init failed: $e');
  }

  VoiceService.instance.init();
  HapticService.instance.init();
  SocialAuthService.instance.initGoogle();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => GlassesService()),
        ChangeNotifierProvider(create: (_) => LocaleService()),
        ChangeNotifierProvider(create: (_) => UserService()),
        ChangeNotifierProvider(create: (_) => LocationService()),
        ChangeNotifierProvider(create: (_) => FamilyService()),
        ChangeNotifierProvider(create: (_) => HapticService.instance),
      ],
      child: const NovaSightApp(),
    ),
  );
}

class NovaSightApp extends StatelessWidget {
  const NovaSightApp({super.key});

  @override
  Widget build(BuildContext context) {
    final localeService = context.watch<LocaleService>();

    return MaterialApp(
      title: 'NovaSight',
      debugShowCheckedModeBanner: false,
      locale: localeService.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        colorScheme: const ColorScheme.dark(
          surface: AppTheme.background,
          primary: AppTheme.primary,
          secondary: AppTheme.accent,
        ),
        scaffoldBackgroundColor: AppTheme.background,
        textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme),
        useMaterial3: true,
      ),
      home: const IntroScreen(),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final userService = context.watch<UserService>();
    final isFamily = userService.isFamilyMember;

    const familyPages = [
      FamilyHomeScreen(),
      FamilyAlertsScreen(),
      LocationScreen(),
      BluetoothScreen(),
      SettingsScreen(),
    ];

    const familyNavItems = [
      _NavItem(
          labelKey: 'home',
          icon: Icons.dashboard_outlined,
          activeIcon: Icons.dashboard),
      _NavItem(
          labelKey: 'alerts',
          icon: Icons.notifications_outlined,
          activeIcon: Icons.notifications),
      _NavItem(
          labelKey: 'location',
          icon: Icons.navigation_outlined,
          activeIcon: Icons.navigation),
      _NavItem(
          labelKey: 'glasses',
          icon: Icons.bluetooth_outlined,
          activeIcon: Icons.bluetooth),
      _NavItem(
          labelKey: 'settings',
          icon: Icons.settings_outlined,
          activeIcon: Icons.settings),
    ];

    const UserPages = [
      HomeScreen(),
      LocationScreen(),
      FamilyScreen(),
      BluetoothScreen(),
      LiveDetectionScreen(),
    ];

    const UserNavItems = [
      _NavItem(
          labelKey: 'home',
          icon: Icons.home_outlined,
          activeIcon: Icons.home),
      _NavItem(
          labelKey: 'location',
          icon: Icons.navigation_outlined,
          activeIcon: Icons.navigation),
      _NavItem(
          labelKey: 'family',
          icon: Icons.people_outline,
          activeIcon: Icons.people),
      _NavItem(
          labelKey: 'glasses',
          icon: Icons.bluetooth_outlined,
          activeIcon: Icons.bluetooth),

      _NavItem(
          labelKey: 'camera',
          icon: Icons.camera_alt_outlined,
          activeIcon: Icons.camera_alt),
    ];

    final pages = isFamily ? familyPages : UserPages;
    final navItems = isFamily ? familyNavItems : UserNavItems;

    return Scaffold(
      backgroundColor: AppTheme.background,
      extendBody: false,
      body: IndexedStack(index: _currentIndex, children: pages),
      floatingActionButton: FloatingActionButton(
        backgroundColor: isFamily ? AppTheme.primary : AppTheme.accent,
        elevation: 6,
        onPressed: () {
          if (isFamily) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ChatbotScreen()),
            );
          } else {
            VoiceCommandSheet.show(
              context,
              isArabic: context.read<LocaleService>().isArabic,
              onSwitchTab: (tabIndex) {
                setState(() => _currentIndex = tabIndex);
              },
            );
          }
        },
        child: Icon(
          isFamily ? Icons.chat_bubble_outline : Icons.mic,
          color: isFamily ? AppTheme.primaryFg : AppTheme.accentFg,
          size: 28,
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      bottomNavigationBar: _BottomNav(
        currentIndex: _currentIndex,
        items: navItems,
        onTap: (i) => setState(() => _currentIndex = i),
      ),
    );
  }
}

class _NavItem {
  final String labelKey;
  final IconData icon;
  final IconData activeIcon;
  const _NavItem(
      {required this.labelKey,
        required this.icon,
        required this.activeIcon});
}

class _BottomNav extends StatelessWidget {
  final int currentIndex;
  final List<_NavItem> items;
  final ValueChanged<int> onTap;

  const _BottomNav({
    required this.currentIndex,
    required this.items,
    required this.onTap,
  });

  String _label(AppLocalizations l10n, String key) {
    switch (key) {
      case 'home':
        return l10n.home;
      case 'location':
        return l10n.location;
      case 'family':
        return l10n.family;
      case 'glasses':
        return l10n.glasses;
      case 'alerts':
        return l10n.alerts;
      case 'settings':
        return l10n.settings;
      default:
        return key;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return RepaintBoundary(
      child: Container(
        decoration: const BoxDecoration(
          color: AppTheme.card,
          border:
          Border(top: BorderSide(color: AppTheme.border, width: 1)),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(items.length, (i) {
                final item = items[i];
                final isActive = i == currentIndex;
                return GestureDetector(
                  onTap: () => onTap(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: isActive
                          ? AppTheme.primary.withValues(alpha: 0.1)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      border: isActive
                          ? Border.all(color: AppTheme.border, width: 1)
                          : null,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isActive ? item.activeIcon : item.icon,
                          color: isActive
                              ? AppTheme.primary
                              : AppTheme.mutedForeground,
                          size: 20,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _label(l10n, item.labelKey),
                          style: GoogleFonts.jetBrainsMono(
                            fontSize: 9,
                            color: isActive
                                ? AppTheme.primary
                                : AppTheme.mutedForeground,
                            fontWeight: isActive
                                ? FontWeight.w600
                                : FontWeight.w400,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}