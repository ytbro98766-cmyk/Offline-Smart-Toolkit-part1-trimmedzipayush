import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'providers/theme_provider.dart';
import 'providers/app_provider.dart';
import 'utils/app_theme.dart';
import 'utils/app_constants.dart';

// Screens — main
import 'screens/splash_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/tools_screen.dart';
import 'screens/favorites_screen.dart';
import 'screens/recent_screen.dart';
import 'screens/settings_screen.dart';

// Screens — photo tools
import 'screens/photo_tools/photo_tools_screen.dart';
import 'screens/photo_tools/background_remove_screen.dart';
import 'screens/photo_tools/passport_photo_screen.dart';
import 'screens/photo_tools/photo_resize_screen.dart';
import 'screens/photo_tools/photo_crop_screen.dart';
import 'screens/photo_tools/photo_compress_screen.dart';
import 'screens/photo_tools/photo_enhance_screen.dart';
import 'screens/photo_tools/rotate_flip_screen.dart';
import 'screens/photo_tools/mirror_tool_screen.dart';
import 'screens/photo_tools/image_converter_screen.dart';
import 'screens/photo_tools/watermark_screen.dart';
import 'screens/photo_tools/batch_resize_screen.dart';
import 'screens/photo_tools/face_center_screen.dart';
import 'screens/photo_tools/white_background_screen.dart';
import 'screens/photo_tools/blue_background_screen.dart';
import 'screens/photo_tools/red_background_screen.dart';
import 'screens/photo_tools/transparent_png_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => AppProvider()),
      ],
      child: const CscSmartToolkitApp(),
    ),
  );
}

class CscSmartToolkitApp extends StatelessWidget {
  const CscSmartToolkitApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeProvider.themeMode,
      initialRoute: AppConstants.routeSplash,
      routes: {
        AppConstants.routeSplash:      (_) => const SplashScreen(),
        AppConstants.routeDashboard:   (_) => const DashboardScreen(),
        AppConstants.routeTools:       (_) => const ToolsScreen(),
        AppConstants.routeFavorites:   (_) => const FavoritesScreen(),
        AppConstants.routeRecent:      (_) => const RecentScreen(),
        AppConstants.routeSettings:    (_) => const SettingsScreen(),
        // Photo Tools
        AppConstants.routePhotoTools:  (_) => const PhotoToolsScreen(),
        AppConstants.routeBgRemove:    (_) => const BackgroundRemoveScreen(),
        AppConstants.routePassport:    (_) => const PassportPhotoScreen(),
        AppConstants.routeResize:      (_) => const PhotoResizeScreen(),
        AppConstants.routeCrop:        (_) => const PhotoCropScreen(),
        AppConstants.routeCompress:    (_) => const PhotoCompressScreen(),
        AppConstants.routeEnhance:     (_) => const PhotoEnhanceScreen(),
        AppConstants.routeRotateFlip:  (_) => const RotateFlipScreen(),
        AppConstants.routeMirror:      (_) => const MirrorToolScreen(),
        AppConstants.routeConverter:   (_) => const ImageConverterScreen(),
        AppConstants.routeWatermark:   (_) => const WatermarkScreen(),
        AppConstants.routeBatchResize: (_) => const BatchResizeScreen(),
        AppConstants.routeFaceCenter:  (_) => const FaceCenterScreen(),
        AppConstants.routeWhiteBg:     (_) => const WhiteBackgroundScreen(),
        AppConstants.routeBlueBg:      (_) => const BlueBackgroundScreen(),
        AppConstants.routeRedBg:       (_) => const RedBackgroundScreen(),
        AppConstants.routeTransparent: (_) => const TransparentPngScreen(),
      },
    );
  }
}
