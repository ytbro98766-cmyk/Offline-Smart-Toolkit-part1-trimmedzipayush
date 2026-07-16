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
import 'screens/photo_tools/face_restore_screen.dart';
import 'screens/photo_tools/ocr_screen.dart';

// Screens — advanced photo tools
import 'screens/advanced_photo_tools/advanced_photo_tools_screen.dart';
import 'screens/advanced_photo_tools/advanced_enhance_screen.dart';
import 'screens/advanced_photo_tools/batch_processing_screen.dart';
import 'screens/advanced_photo_tools/smart_face_center_screen.dart';
import 'screens/advanced_photo_tools/smart_background_screen.dart';
import 'screens/advanced_photo_tools/metadata_screen.dart';
import 'screens/advanced_photo_tools/dpi_tool_screen.dart';
import 'screens/advanced_photo_tools/bulk_watermark_screen.dart';
import 'screens/advanced_photo_tools/image_comparison_screen.dart';
import 'screens/advanced_photo_tools/duplicate_image_screen.dart';
import 'screens/advanced_photo_tools/image_information_screen.dart';

// Screens — PDF Tools (individual)
import 'screens/pdf_tools/pdf_tools_screen.dart';
import 'screens/pdf_tools/pdf_merge_screen.dart';
import 'screens/pdf_tools/pdf_split_screen.dart';
import 'screens/pdf_tools/pdf_compress_screen.dart';
import 'screens/pdf_tools/pdf_rotate_screen.dart';
import 'screens/pdf_tools/pdf_extract_screen.dart';
import 'screens/pdf_tools/pdf_delete_pages_screen.dart';
import 'screens/pdf_tools/image_to_pdf_screen.dart';
import 'screens/pdf_tools/pdf_to_image_screen.dart';
import 'screens/pdf_tools/pdf_information_screen.dart';

// Screens — Print Tools (individual)
import 'screens/print/print_screen.dart';
import 'screens/print/print_layout_screen.dart';
import 'screens/print/passport_sheet_screen.dart';
import 'screens/print/multiple_copy_screen.dart';

// Screens — other categories
import 'screens/qr_tools/qr_tools_screen.dart';
import 'screens/signature/signature_screen.dart';
import 'screens/aadhaar/aadhaar_screen.dart';
import 'screens/pan/pan_screen.dart';
import 'screens/utilities/utilities_screen.dart';

// Screens — Document Tools
import 'screens/document_tools/document_tools_screen.dart';
import 'screens/document_tools/aadhaar_tools_screen.dart';
import 'screens/document_tools/pan_tools_screen.dart';
import 'screens/document_tools/voter_id_screen.dart';
import 'screens/document_tools/driving_license_screen.dart';
import 'screens/document_tools/passport_doc_screen.dart';
import 'screens/document_tools/signature_doc_screen.dart';
import 'screens/document_tools/stamp_maker_screen.dart';
import 'screens/document_tools/id_card_screen.dart';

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
        // ── Core ──────────────────────────────────────────────────────────
        AppConstants.routeSplash:      (_) => const SplashScreen(),
        AppConstants.routeDashboard:   (_) => const DashboardScreen(),
        AppConstants.routeTools:       (_) => const ToolsScreen(),
        AppConstants.routeFavorites:   (_) => const FavoritesScreen(),
        AppConstants.routeRecent:      (_) => const RecentScreen(),
        AppConstants.routeSettings:    (_) => const SettingsScreen(),

        // ── Photo Tools ───────────────────────────────────────────────────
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
        AppConstants.routeFaceRestore: (_) => const FaceRestoreScreen(),
        AppConstants.routeOcr:         (_) => const OcrScreen(),

        // ── Advanced Photo Tools ──────────────────────────────────────────
        AppConstants.routeAdvancedPhotoTools: (_) => const AdvancedPhotoToolsScreen(),
        AppConstants.routeAdvancedEnhance:    (_) => const AdvancedEnhanceScreen(),
        AppConstants.routeBatchProcessing:    (_) => const BatchProcessingScreen(),
        AppConstants.routeSmartFaceCenter:    (_) => const SmartFaceCenterScreen(),
        AppConstants.routeSmartBackground:    (_) => const SmartBackgroundScreen(),
        AppConstants.routeMetadata:           (_) => const MetadataScreen(),
        AppConstants.routeDpiTool:            (_) => const DpiToolScreen(),
        AppConstants.routeBulkWatermark:      (_) => const BulkWatermarkScreen(),
        AppConstants.routeImageComparison:    (_) => const ImageComparisonScreen(),
        AppConstants.routeDuplicateFinder:    (_) => const DuplicateImageScreen(),
        AppConstants.routeImageInfo:          (_) => const ImageInformationScreen(),

        // ── PDF Tools ─────────────────────────────────────────────────────
        AppConstants.routePdfTools:       (_) => const PdfToolsScreen(),
        AppConstants.routePdfMerge:       (_) => const PdfMergeScreen(),
        AppConstants.routePdfSplit:       (_) => const PdfSplitScreen(),
        AppConstants.routePdfCompress:    (_) => const PdfCompressScreen(),
        AppConstants.routePdfRotate:      (_) => const PdfRotateScreen(),
        AppConstants.routePdfExtract:     (_) => const PdfExtractScreen(),
        AppConstants.routePdfDeletePages: (_) => const PdfDeletePagesScreen(),
        AppConstants.routeImageToPdf:     (_) => const ImageToPdfScreen(),
        AppConstants.routePdfToImage:     (_) => const PdfToImageScreen(),
        AppConstants.routePdfInfo:        (_) => const PdfInformationScreen(),

        // ── Print Tools ───────────────────────────────────────────────────
        AppConstants.routePrint:          (_) => const PrintScreen(),
        AppConstants.routePrintLayout:    (_) => const PrintLayoutScreen(),
        AppConstants.routePassportSheet:  (_) => const PassportSheetScreen(),
        AppConstants.routeMultipleCopy:   (_) => const MultipleCopyScreen(),

        // ── Other Categories ──────────────────────────────────────────────
        AppConstants.routeQrTools:   (_) => const QrToolsScreen(),
        AppConstants.routeSignature: (_) => const SignatureScreen(),
        AppConstants.routeAadhaar:   (_) => const AadhaarScreen(),
        AppConstants.routePan:       (_) => const PanScreen(),
        AppConstants.routeUtilities: (_) => const UtilitiesScreen(),

        // ── Document Tools ────────────────────────────────────────────────
        AppConstants.routeDocumentTools:     (_) => const DocumentToolsScreen(),
        AppConstants.routeDocAadhaar:        (_) => const AadhaarToolsScreen(),
        AppConstants.routeDocPan:            (_) => const PanToolsScreen(),
        AppConstants.routeDocVoterId:        (_) => const VoterIdScreen(),
        AppConstants.routeDocDrivingLicense: (_) => const DrivingLicenseScreen(),
        AppConstants.routeDocPassport:       (_) => const PassportDocScreen(),
        AppConstants.routeDocSignature:      (_) => const SignatureDocScreen(),
        AppConstants.routeDocStampMaker:     (_) => const StampMakerScreen(),
        AppConstants.routeDocIdCard:         (_) => const IdCardScreen(),
      },
    );
  }
}
