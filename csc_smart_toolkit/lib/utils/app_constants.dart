/// App-wide constants for CSC Smart Toolkit.
class AppConstants {
  AppConstants._();

  static const String appName    = 'CSC Smart Toolkit';
  static const String appTagline = 'Complete Offline Toolkit for CSC & Cyber Cafe';
  static const String appVersion = '1.0.0';
  static const String buildDate  = '2024.01';

  static const double drawerWidth = 280.0;
  static const double borderRadius = 12.0;
  static const double cardRadius   = 16.0;

  // Supported image formats
  static const List<String> supportedImageFormats = [
    'jpg', 'jpeg', 'png', 'webp', 'bmp',
  ];

  // Passport photo standard sizes (width x height in mm)
  static const Map<String, List<double>> passportSizes = {
    'Passport (35×45 mm)': [35, 45],
    'Stamp Size (25×35 mm)': [25, 35],
    'Visa Photo (2×2 inch)': [50.8, 50.8],
    '2×2 Inch': [50.8, 50.8],
    '50×50 mm': [50, 50],
  };

  // Image resize presets (width x height in pixels)
  static const Map<String, List<int>> resizePresets = {
    'Passport (413×531)': [413, 531],
    'PAN Card (400×300)': [400, 300],
    'Aadhaar (827×591)': [827, 591],
    'Instagram Square (1080×1080)': [1080, 1080],
    'Instagram Story (1080×1920)': [1080, 1920],
    'Facebook Cover (851×315)': [851, 315],
    'YouTube Thumbnail (1280×720)': [1280, 720],
  };

  // Route names
  static const String routeSplash       = '/';
  static const String routeDashboard    = '/dashboard';
  static const String routeTools        = '/tools';
  static const String routeFavorites    = '/favorites';
  static const String routeRecent       = '/recent';
  static const String routeSettings     = '/settings';
  static const String routePhotoTools   = '/photo-tools';
  static const String routeBgRemove     = '/photo-tools/bg-remove';
  static const String routePassport     = '/photo-tools/passport';
  static const String routeResize       = '/photo-tools/resize';
  static const String routeCrop         = '/photo-tools/crop';
  static const String routeCompress     = '/photo-tools/compress';
  static const String routeEnhance      = '/photo-tools/enhance';
  static const String routeRotateFlip   = '/photo-tools/rotate-flip';
  static const String routeMirror       = '/photo-tools/mirror';
  static const String routeConverter    = '/photo-tools/converter';
  static const String routeWatermark    = '/photo-tools/watermark';
  static const String routeBatchResize  = '/photo-tools/batch-resize';
  static const String routeFaceCenter   = '/photo-tools/face-center';
  static const String routeWhiteBg      = '/photo-tools/white-bg';
  static const String routeBlueBg       = '/photo-tools/blue-bg';
  static const String routeRedBg        = '/photo-tools/red-bg';
  static const String routeTransparent  = '/photo-tools/transparent-png';

  // Advanced Photo Tools
  static const String routeAdvancedPhotoTools  = '/advanced-photo-tools';
  static const String routeAdvancedEnhance     = '/advanced/enhance';
  static const String routeBatchProcessing     = '/advanced/batch';
  static const String routeSmartFaceCenter     = '/advanced/face-center';
  static const String routeSmartBackground     = '/advanced/background';
  static const String routeMetadata            = '/advanced/metadata';
  static const String routeDpiTool             = '/advanced/dpi';
  static const String routeBulkWatermark       = '/advanced/bulk-watermark';
  static const String routeImageComparison     = '/advanced/comparison';
  static const String routeDuplicateFinder     = '/advanced/duplicates';
  static const String routeImageInfo           = '/advanced/info';

  // Default settings
  static const int    defaultDpi               = 300;
  static const String defaultOutputFormat      = 'jpg';
  static const String defaultBgColor           = 'white';
  static const String outputFolder             = 'CSC Toolkit';
}
