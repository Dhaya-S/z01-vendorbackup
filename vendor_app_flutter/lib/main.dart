import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'core/auth_service.dart';
import 'core/constants.dart';

// Auth
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'screens/auth/vendor_login_screen.dart';
import 'screens/auth/vendor_intro_screen.dart';
import 'screens/auth/vendor_register_screen.dart';
import 'screens/auth/otp_verification_screen.dart';
import 'screens/auth/google_phone_screen.dart';

// Onboarding — 7 steps + success
import 'screens/onboarding/step1_service_type.dart';
import 'screens/onboarding/step2_profile_info.dart';
import 'screens/onboarding/step3_location.dart';
import 'screens/onboarding/step4_verify.dart';
import 'screens/onboarding/step5_bank.dart';
import 'screens/onboarding/step6_terms.dart';
import 'screens/onboarding/step7_review.dart';
import 'screens/onboarding/verification_progress.dart';

// Dashboard
import 'screens/dashboard/vendor_dashboard_screen.dart';
import 'screens/dashboard/create_listing_screen.dart';
import 'screens/dashboard/create_equipment_screen.dart';
import 'screens/dashboard/create_service_screen.dart';
import 'screens/dashboard/listing_success_screen.dart';
import 'screens/dashboard/notifications_screen.dart';
import 'screens/dashboard/view_listing_screen.dart';
import 'screens/dashboard/availability_dashboard_screen.dart';
import 'screens/dashboard/studio_schedule_screen.dart';
import 'screens/dashboard/block_availability_screen.dart';
import 'screens/dashboard/category_inventory_screen.dart';
import 'screens/dashboard/item_schedule_screen.dart';
import 'screens/dashboard/block_inventory_screen.dart';
import 'screens/dashboard/inventory_blocked_success_screen.dart';
import 'screens/dashboard/booking_details_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize OneSignal
  OneSignal.Debug.setLogLevel(OSLogLevel.verbose);
  OneSignal.initialize("8ba49c7c-97fb-4410-8354-ccb8dd2abfb5");
  OneSignal.Notifications.requestPermission(true);

  // ── Foreground notification: show in-app banner when app is open ──
  OneSignal.Notifications.addForegroundWillDisplayListener((event) {
    // Always display the notification even when app is in foreground
    event.notification.display();
  });

  // ── Notification tap: deep-link to relevant screen ──
  OneSignal.Notifications.addClickListener((event) {
    final data = event.notification.additionalData;
    if (data == null) {
      _router.push('/dashboard');
      return;
    }
    final type = data['type']?.toString() ?? '';
    final bookingId = data['bookingId']?.toString();

    if ((type == 'booking' || type == 'new_booking' || type == 'booking_cancelled' ||
         type == 'delivery' || type == 'earnings') && bookingId != null) {
      // Navigate directly to the booking details screen
      _router.push('/booking-detail/$bookingId');
    } else if (type == 'review' || type == 'review_reply') {
      _router.push('/dashboard?tab=4&openReviews=true');
    } else if (type == 'payment' || type == 'money_credited') {
      _router.push('/dashboard?tab=3');
    } else {
      _router.push('/dashboard');
    }
  });

  runApp(const VendorApp());
}

// ── Router ────────────────────────────────────────────────────────────────────
final _router = GoRouter(
  initialLocation: '/intro',
  redirect: (context, state) async {
    final isAuthenticated = await AuthService().isAuthenticated();
    final publicRoutes = ['/', '/intro', '/register', '/verify-otp', '/google-phone'];
    final isPublic = publicRoutes.contains(state.matchedLocation);

    if (!isAuthenticated && !isPublic) return '/intro';
    
    // If authenticated user tries to view login/intro/register, skip to dashboard or onboarding
    if (isAuthenticated && ['/', '/intro', '/register'].contains(state.matchedLocation)) {
      final user = await AuthService().getCurrentUser();
      if (user != null && user['onboardingStatus'] != 'Completed') {
         final step = user['currentStep'] ?? 1;
         return '/onboarding/step-$step';
      }
      return '/dashboard';
    }
    
    return null;
  },
  routes: [
    // ── Auth ──
    GoRoute(path: '/', builder: (_, __) => const VendorLoginScreen()),
    GoRoute(path: '/intro', builder: (_, __) => const VendorIntroScreen()),
    GoRoute(path: '/register', builder: (_, __) => const VendorRegisterScreen()),
    GoRoute(
        path: '/verify-otp',
        builder: (context, state) {
          final data = state.extra as Map<String, dynamic>? ?? {};
          return OtpVerificationScreen(
            phone: data['phone'] ?? '',
            mode: data['mode'] ?? 'login',
            name: data['name'],
            email: data['email'],
          );
        }),
    GoRoute(
        path: '/google-phone',
        builder: (_, __) => const GooglePhoneScreen()),

    // ── Onboarding (7 steps) ──
    GoRoute(
        path: '/onboarding/step-1',
        builder: (context, state) => Step1Screen(isEditing: state.uri.queryParameters['edit'] == 'true')),
    GoRoute(
        path: '/onboarding/step-2',
        builder: (context, state) => Step2Screen(isEditing: state.uri.queryParameters['edit'] == 'true')),
    GoRoute(
        path: '/onboarding/step-3',
        builder: (context, state) => Step3Screen(isEditing: state.uri.queryParameters['edit'] == 'true')),
    GoRoute(
        path: '/onboarding/step-4',
        builder: (context, state) => Step4Screen(isEditing: state.uri.queryParameters['edit'] == 'true')),
    GoRoute(
        path: '/onboarding/step-5',
        builder: (context, state) => Step5Screen(isEditing: state.uri.queryParameters['edit'] == 'true')),
    GoRoute(
        path: '/onboarding/step-6',
        builder: (context, state) => Step6Screen(isEditing: state.uri.queryParameters['edit'] == 'true')),
    GoRoute(
        path: '/onboarding/step-7',
        builder: (_, __) => const Step7Screen()),
    GoRoute(
        path: '/onboarding/success',
        builder: (_, __) => const VerificationProgressScreen()),

    // ── Dashboard ──
    GoRoute(
        path: '/dashboard',
        builder: (context, state) {
          final tabIndex = int.tryParse(state.uri.queryParameters['tab'] ?? '0') ?? 0;
          final openReviews = state.uri.queryParameters['openReviews'] == 'true';
          return VendorDashboardScreen(initialIndex: tabIndex, openReviews: openReviews);
        }),
    GoRoute(
        path: '/create-listing',
        builder: (context, state) {
          final data = state.extra as Map<String, dynamic>?;
          return CreateListingScreen(editingData: data);
        },
      ),
      GoRoute(
        path: '/create-equipment',
        builder: (context, state) {
          final data = state.extra as Map<String, dynamic>?;
          return CreateEquipmentScreen(editingData: data);
        },
      ),
      GoRoute(
        path: '/create-service',
        builder: (context, state) {
          final data = state.extra as Map<String, dynamic>?;
          return CreateServiceScreen(editingData: data);
        },
      ),
      GoRoute(
        path: '/listing-success',
        builder: (context, state) {
          final data = state.extra as Map<String, dynamic>? ?? {};
          return ListingSuccessScreen(listingPayload: data);
        }),
    GoRoute(
        path: '/view-listing',
        builder: (context, state) {
          final data = state.extra as Map<String, dynamic>? ?? {};
          return ViewListingScreen(listing: data);
        }),
    GoRoute(
        path: '/availability-dashboard',
        builder: (_, __) => const AvailabilityDashboardScreen()),
    GoRoute(
        path: '/studio-schedule',
        builder: (context, state) {
          final category = state.uri.queryParameters['category'] ?? 'Studio';
          return StudioScheduleScreen(category: category);
        }),
    GoRoute(
        path: '/block-availability',
        builder: (_, __) => const BlockAvailabilityScreen()),
    GoRoute(
        path: '/category-inventory',
        builder: (context, state) {
          final category = state.uri.queryParameters['category'] ?? 'Equipment';
          return CategoryInventoryScreen(category: category);
        }),
    GoRoute(
        path: '/item-schedule',
        builder: (context, state) {
          final category = state.uri.queryParameters['category'] ?? 'Equipment';
          final itemId = state.uri.queryParameters['itemId'] ?? '';
          final itemName = state.uri.queryParameters['itemName'] ?? '';
          final totalCount = state.uri.queryParameters['totalCount'];
          final extra = state.extra as Map<String, dynamic>?;
          return ItemScheduleScreen(
            category: category,
            itemId: itemId,
            itemName: itemName,
            totalCount: totalCount,
            listingData: extra,
          );
        }),
    GoRoute(
        path: '/block-inventory',
        builder: (context, state) {
          final category = state.uri.queryParameters['category'] ?? 'Equipment';
          final initialItemId = state.uri.queryParameters['initialItemId'];
          return BlockInventoryScreen(category: category, initialItemId: initialItemId);
        }),
    GoRoute(
        path: '/block-success',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};
          return InventoryBlockedSuccessScreen(blockInfo: extra);
        }),
    GoRoute(
        path: '/notifications',
        builder: (_, __) => const NotificationsScreen()),
    // Deep-link route from notification tap → booking details
    GoRoute(
        path: '/booking-detail/:id',
        builder: (context, state) {
          final bookingId = state.pathParameters['id'] ?? '';
          // We pass a minimal booking map with just the id;
          // BookingDetailsScreen will show what it has and the vendor can refresh.
          return BookingDetailsScreen(
            booking: {'id': bookingId},
          );
        }),
  ],
);

// ── App ───────────────────────────────────────────────────────────────────────
final ValueNotifier<ThemeMode> appThemeNotifier = ValueNotifier(ThemeMode.light);

class VendorApp extends StatelessWidget {
  const VendorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: appThemeNotifier,
      builder: (context, currentMode, _) {
        return MaterialApp.router(
      title: 'CreatorSpace Vendor',
      debugShowCheckedModeBanner: false,
      routerConfig: _router,
      themeMode: ThemeMode.light,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: kPrimaryColor,
          primary: kPrimaryColor,
          surface: kBgColor,
        ),
        fontFamily: kFontFamily,
        scaffoldBackgroundColor: kBgColor,
        appBarTheme: const AppBarTheme(
          backgroundColor: kBgColor,
          foregroundColor: kTextPrimary,
          elevation: 0,
          centerTitle: false,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: kPrimaryColor,
            foregroundColor: Colors.white,
            elevation: 0,
            textStyle: const TextStyle(fontWeight: FontWeight.w700),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(kRadius)),
          ),
        ),
        checkboxTheme: CheckboxThemeData(
          fillColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.selected)
                  ? kPrimaryColor
                  : Colors.transparent),
          side: const BorderSide(color: kBorderColor, width: 2),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: kSurfaceColor,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(kRadiusSm),
            borderSide: const BorderSide(color: kBorderColor),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(kRadiusSm),
            borderSide: const BorderSide(color: kBorderColor),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(kRadiusSm),
            borderSide: const BorderSide(color: kPrimaryColor, width: 1.5),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(kRadiusSm),
            borderSide: const BorderSide(color: Color(0xFFEF4444)),
          ),
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: kPrimaryColor,
          brightness: Brightness.dark,
          primary: kPrimaryColor,
          surface: const Color(0xFF1E1E1E),
        ),
        fontFamily: kFontFamily,
        scaffoldBackgroundColor: const Color(0xFF121212),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF121212),
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: false,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: kPrimaryColor,
            foregroundColor: Colors.white,
            elevation: 0,
            textStyle: const TextStyle(fontWeight: FontWeight.w700),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(kRadius)),
          ),
        ),
        checkboxTheme: CheckboxThemeData(
          fillColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.selected)
                  ? kPrimaryColor
                  : Colors.transparent),
          side: const BorderSide(color: Colors.white38, width: 2),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF1E1E1E),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(kRadiusSm),
            borderSide: const BorderSide(color: Colors.white24),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(kRadiusSm),
            borderSide: const BorderSide(color: Colors.white24),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(kRadiusSm),
            borderSide: const BorderSide(color: kPrimaryColor, width: 1.5),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(kRadiusSm),
            borderSide: const BorderSide(color: Color(0xFFEF4444)),
          ),
        ),
      ),
    );
      },
    );
  }
}
