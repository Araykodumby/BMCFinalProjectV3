import 'package:ecommerce_app/providers/cart_provider.dart';
import 'package:ecommerce_app/providers/wishlist_provider.dart';
import 'package:ecommerce_app/screens/auth_wrapper.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'package:google_fonts/google_fonts.dart';

// --- BOSE-INSPIRED COLOR PALETTE ---
const Color kPureBlack = Color(0xFF000000); // Pure black for text and buttons
const Color kPureWhite = Color(0xFFFFFFFF); // Pure white for cards
const Color kLightCream = Color(0xFFF8F8F8); // Very light off-white background
const Color kLightGray = Color(0xFFE0E0E0); // Light gray for navigation
const Color kAccentBlue = Color(0xFF007AFF); // Medium blue for accents/ratings
const Color kDarkGray = Color(0xFF333333); // Dark gray for secondary text
// --- END OF COLOR PALETTE ---

Future<void> main() async {
  // 1. Preserve splash screen (Unchanged)
  final WidgetsBinding widgetsBinding =
      WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  // 2. Initialize Firebase (Unchanged)
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // 3. Set web persistence (only for non-web platforms)
  //    setPersistence is not available on web, so we skip it
  if (!kIsWeb) {
    try {
      await FirebaseAuth.instance.setPersistence(Persistence.LOCAL);
    } catch (e) {
      // Ignore errors if persistence is not supported
      debugPrint('Persistence not available: $e');
    }
  }

  // 4. --- THIS IS THE FIX ---
  // We manually create the CartProvider instance *before* runApp
  final cartProvider = CartProvider();
  final wishlistProvider = WishlistProvider();

  // 5. We call our new initialize method *before* runApp
  cartProvider.initializeAuthListener();
  wishlistProvider.initializeAuthListener();

  // 7. This is the NEW code for runApp
  runApp(
    // 8. We use MultiProvider to provide both providers
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: cartProvider),
        ChangeNotifierProvider.value(value: wishlistProvider),
      ],
      child: const MyApp(),
    ),
  );

  // 10. Remove splash screen (Unchanged)
  FlutterNativeSplash.remove();
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'BOSE',

      // --- BOSE-INSPIRED PROFESSIONAL THEME ---
      theme: ThemeData(
        useMaterial3: true,

        // Color Scheme - Clean, minimalist palette
        colorScheme: const ColorScheme.light(
          primary: kPureBlack, // Black as primary (for buttons, accents)
          onPrimary: kPureWhite, // White text on black
          secondary: kAccentBlue, // Blue for ratings and interactive elements
          onSecondary: kPureWhite,
          surface: kPureWhite, // White for cards
          onSurface: kPureBlack, // Black text on white
          brightness: Brightness.light,
        ),

        // Background color for all screens
        scaffoldBackgroundColor: kLightCream,

        // Typography - Clean, modern sans-serif
        textTheme: GoogleFonts.interTextTheme().copyWith(
          displayLarge: GoogleFonts.inter(
            fontSize: 32,
            fontWeight: FontWeight.bold,
            color: kPureBlack,
          ),
          displayMedium: GoogleFonts.inter(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: kPureBlack,
          ),
          displaySmall: GoogleFonts.inter(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: kPureBlack,
          ),
          headlineLarge: GoogleFonts.inter(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: kPureBlack,
          ),
          headlineMedium: GoogleFonts.inter(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: kPureBlack,
          ),
          titleLarge: GoogleFonts.inter(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: kPureBlack,
          ),
          titleMedium: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: kPureBlack,
          ),
          bodyLarge: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.normal,
            color: kPureBlack,
          ),
          bodyMedium: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.normal,
            color: kDarkGray,
          ),
          labelLarge: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: kPureBlack,
          ),
        ),

        // Button Theme - Black buttons with white text, rounded corners
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: kPureBlack,
            foregroundColor: kPureWhite,
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 32),
            shape: RoundedRectangleBorder(
              borderRadius:
                  BorderRadius.circular(8), // Slightly rounded, modern
            ),
            elevation: 0, // Flat design, no shadow
            textStyle: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),

        // Text Button Theme - For secondary actions
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: kPureBlack,
            textStyle: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),

        // Text Field Theme - Clean, minimal borders
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: kPureWhite,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: Colors.grey[300]!),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: Colors.grey[300]!),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: kPureBlack, width: 2.0),
          ),
          labelStyle: GoogleFonts.inter(
            color: kDarkGray,
            fontSize: 14,
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),

        // Card Theme - Pure white cards with subtle shadow
        cardTheme: CardThemeData(
          color: kPureWhite,
          elevation: 2, // Subtle shadow for depth
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          clipBehavior: Clip.antiAlias,
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        ),

        // AppBar Theme - Clean white with black text
        appBarTheme: AppBarTheme(
          backgroundColor: kPureWhite,
          foregroundColor: kPureBlack,
          elevation: 0, // No shadow, flat design
          centerTitle: true,
          titleTextStyle: GoogleFonts.inter(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: kPureBlack,
          ),
          iconTheme: const IconThemeData(
            color: kPureBlack,
            size: 24,
          ),
        ),

        // Divider Theme
        dividerTheme: DividerThemeData(
          color: Colors.grey[300],
          thickness: 1,
          space: 1,
        ),

        // Icon Theme
        iconTheme: const IconThemeData(
          color: kPureBlack,
          size: 24,
        ),

        // Floating Action Button Theme
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: kPureBlack,
          foregroundColor: kPureWhite,
          elevation: 4,
        ),
      ),
      // --- END OF NEW THEME ---
      home: const AuthWrapper(),
    );
  }
}
