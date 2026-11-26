import 'package:flutter_test/flutter_test.dart';
import 'package:novasight_app/main.dart';
import 'package:provider/provider.dart';
import 'package:novasight_app/services/glasses_service.dart';
import 'package:novasight_app/services/locale_service.dart';
import 'package:novasight_app/services/user_service.dart';
import 'package:novasight_app/services/location_service.dart';
import 'package:novasight_app/services/family_service.dart';
import 'package:novasight_app/services/haptic_service.dart';

void main() {
  testWidgets('NovaSight smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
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

    expect(find.byType(NovaSightApp), findsOneWidget);
  });
}
