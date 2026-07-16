import 'package:flutter/material.dart';
import '../models/tool_model.dart';
import '../models/recent_file_model.dart';
import '../services/database_service.dart';
import '../utils/app_colors.dart';
import '../utils/app_constants.dart';

class AppProvider extends ChangeNotifier {
  List<RecentFileModel> _recentFiles = [];
  List<String> _favoriteIds = [];
  bool _loading = true;

  List<RecentFileModel> get recentFiles => _recentFiles;
  List<String> get favoriteIds => _favoriteIds;
  bool get loading => _loading;

  // ── All Tools ──────────────────────────────────────────────────────────────
  static final List<ToolModel> allTools = [
    // Photo Tools
    ToolModel(id: 'bg-remove',    name: 'Background Remove', category: 'Photo Tools', icon: Icons.auto_fix_high,           color: kGreen,   description: 'Remove background from photos', route: AppConstants.routeBgRemove),
    ToolModel(id: 'passport',     name: 'Passport Photo',    category: 'Photo Tools', icon: Icons.portrait,                color: kBlue,    description: 'Create passport size photos',   route: AppConstants.routePassport),
    ToolModel(id: 'photo-resize', name: 'Photo Resize',      category: 'Photo Tools', icon: Icons.photo_size_select_large, color: kCyan,    description: 'Resize images to any size',     route: AppConstants.routeResize),
    ToolModel(id: 'photo-crop',   name: 'Photo Crop',        category: 'Photo Tools', icon: Icons.crop,                   color: kAmber,   description: 'Crop images freely',            route: AppConstants.routeCrop),
    ToolModel(id: 'compress',     name: 'Photo Compress',    category: 'Photo Tools', icon: Icons.compress,               color: kOrange,  description: 'Compress photo file size',      route: AppConstants.routeCompress),
    ToolModel(id: 'enhance',      name: 'Photo Enhance',     category: 'Photo Tools', icon: Icons.auto_awesome,           color: kPurple,  description: 'Enhance brightness & contrast', route: AppConstants.routeEnhance),
    ToolModel(id: 'rotate-flip',  name: 'Rotate & Flip',     category: 'Photo Tools', icon: Icons.rotate_right,           color: kIndigo,  description: 'Rotate and flip images',        route: AppConstants.routeRotateFlip),
    ToolModel(id: 'mirror',       name: 'Mirror Tool',       category: 'Photo Tools', icon: Icons.flip,                   color: kSlate,   description: 'Mirror images horizontally/vertically', route: AppConstants.routeMirror),
    ToolModel(id: 'converter',    name: 'Image Converter',   category: 'Photo Tools', icon: Icons.transform,              color: kPink,    description: 'Convert image formats',         route: AppConstants.routeConverter),
    ToolModel(id: 'watermark',    name: 'Watermark Tool',    category: 'Photo Tools', icon: Icons.branding_watermark,     color: kGreen,   description: 'Add watermarks to images',      route: AppConstants.routeWatermark),
    ToolModel(id: 'batch-resize', name: 'Batch Resize',      category: 'Photo Tools', icon: Icons.photo_library,          color: kBlue,    description: 'Resize multiple images',        route: AppConstants.routeBatchResize),
    ToolModel(id: 'face-center',  name: 'Face Center Tool',  category: 'Photo Tools', icon: Icons.face,                   color: kCyan,    description: 'Auto-center face in photo',     route: AppConstants.routeFaceCenter),
    ToolModel(id: 'white-bg',     name: 'White Background',  category: 'Photo Tools', icon: Icons.crop_square,            color: kSlate,   description: 'Add white background',          route: AppConstants.routeWhiteBg),
    ToolModel(id: 'blue-bg',      name: 'Blue Background',   category: 'Photo Tools', icon: Icons.rectangle,              color: kBlue,    description: 'Add blue background',           route: AppConstants.routeBlueBg),
    ToolModel(id: 'red-bg',       name: 'Red Background',    category: 'Photo Tools', icon: Icons.rectangle,              color: kRed,     description: 'Add red background',            route: AppConstants.routeRedBg),
    ToolModel(id: 'transparent',  name: 'Transparent PNG',   category: 'Photo Tools', icon: Icons.image_not_supported,    color: kPurple,  description: 'Export as transparent PNG',     route: AppConstants.routeTransparent),
    ToolModel(id: 'face-restore', name: 'Face Restore (AI)', category: 'Photo Tools', icon: Icons.face_retouching_natural, color: kIndigo,  description: 'Restore faces with GFPGAN AI', route: AppConstants.routeFaceRestore),
    ToolModel(id: 'ocr',          name: 'OCR Text Extractor', category: 'Photo Tools', icon: Icons.document_scanner,       color: kBlue,    description: 'Extract text from images (PaddleOCR)', route: AppConstants.routeOcr),
    // Advanced Photo Tools — 10
    ToolModel(id: 'adv-enhance',  name: 'Advanced Enhance',    category: 'Advanced Photo Tools', icon: Icons.auto_awesome,            color: kPurple,  description: 'AI-ready enhancement with 15 controls', route: AppConstants.routeAdvancedEnhance),
    ToolModel(id: 'batch-proc',   name: 'Batch Processing',    category: 'Advanced Photo Tools', icon: Icons.photo_library,           color: kBlue,    description: 'Process multiple images in a queue',    route: AppConstants.routeBatchProcessing),
    ToolModel(id: 'smart-face',   name: 'Smart Face Center',   category: 'Advanced Photo Tools', icon: Icons.face_retouching_natural, color: kGreen,   description: 'Auto-detect & align for passport/visa', route: AppConstants.routeSmartFaceCenter),
    ToolModel(id: 'smart-bg',     name: 'Smart Background',    category: 'Advanced Photo Tools', icon: Icons.layers,                  color: kCyan,    description: 'Solid, gradient, blur & custom BG',     route: AppConstants.routeSmartBackground),
    ToolModel(id: 'img-metadata', name: 'Metadata Tool',       category: 'Advanced Photo Tools', icon: Icons.info_outline,            color: kAmber,   description: 'View, remove & export EXIF metadata',   route: AppConstants.routeMetadata),
    ToolModel(id: 'dpi-tool',     name: 'DPI Converter',       category: 'Advanced Photo Tools', icon: Icons.print,                   color: kRed,     description: 'Convert for print: 72–600 DPI',         route: AppConstants.routeDpiTool),
    ToolModel(id: 'bulk-wm',      name: 'Bulk Watermark',      category: 'Advanced Photo Tools', icon: Icons.branding_watermark,      color: kOrange,  description: 'Batch watermark with ZIP export',       route: AppConstants.routeBulkWatermark),
    ToolModel(id: 'img-compare',  name: 'Image Comparison',    category: 'Advanced Photo Tools', icon: Icons.compare,                 color: kIndigo,  description: 'Slider before/after comparison',        route: AppConstants.routeImageComparison),
    ToolModel(id: 'dup-finder',   name: 'Duplicate Finder',    category: 'Advanced Photo Tools', icon: Icons.content_copy,            color: kPink,    description: 'Detect & remove duplicate images',      route: AppConstants.routeDuplicateFinder),
    ToolModel(id: 'img-info',     name: 'Image Information',   category: 'Advanced Photo Tools', icon: Icons.image_search,            color: kSlate,   description: 'Full technical details of any image',   route: AppConstants.routeImageInfo),
    // PDF Tools — individual fully-implemented screens
    ToolModel(id: 'pdf-merge',    name: 'PDF Merge',         category: 'PDF Tools', icon: Icons.merge_type,             color: kRed,     description: 'Combine multiple PDFs into one',          route: AppConstants.routePdfMerge),
    ToolModel(id: 'pdf-split',    name: 'PDF Split',         category: 'PDF Tools', icon: Icons.content_cut,            color: kAmber,   description: 'Split PDF into smaller files',            route: AppConstants.routePdfSplit),
    ToolModel(id: 'pdf-compress', name: 'PDF Compress',      category: 'PDF Tools', icon: Icons.compress,               color: kOrange,  description: 'Reduce PDF file size offline',            route: AppConstants.routePdfCompress),
    ToolModel(id: 'pdf-rotate',   name: 'PDF Rotate',        category: 'PDF Tools', icon: Icons.rotate_right,           color: kBlue,    description: 'Rotate all pages 90°/180°/270°',         route: AppConstants.routePdfRotate),
    ToolModel(id: 'pdf-extract',  name: 'Extract Pages',     category: 'PDF Tools', icon: Icons.file_copy_outlined,     color: kGreen,   description: 'Export selected pages as new PDF',        route: AppConstants.routePdfExtract),
    ToolModel(id: 'pdf-delete',   name: 'Delete Pages',      category: 'PDF Tools', icon: Icons.delete_outline,         color: kPink,    description: 'Remove pages and save new PDF',           route: AppConstants.routePdfDeletePages),
    ToolModel(id: 'img-to-pdf',   name: 'Image to PDF',      category: 'PDF Tools', icon: Icons.image,                  color: kCyan,    description: 'Convert JPG/PNG/WEBP to PDF',             route: AppConstants.routeImageToPdf),
    ToolModel(id: 'pdf-to-img',   name: 'PDF to Image',      category: 'PDF Tools', icon: Icons.photo_library,          color: kPurple,  description: 'Export PDF pages as PNG or JPG',          route: AppConstants.routePdfToImage),
    ToolModel(id: 'pdf-info',     name: 'PDF Information',   category: 'PDF Tools', icon: Icons.info_outline_rounded,   color: kIndigo,  description: 'View page count, size & dimensions',      route: AppConstants.routePdfInfo),
    // Print Tools
    ToolModel(id: 'print-layout', name: 'Print Layout',      category: 'Print Tools', icon: Icons.photo_size_select_large_rounded, color: kIndigo, description: 'Arrange image on A4/Letter/Legal', route: AppConstants.routePrintLayout),
    ToolModel(id: 'passport-sht', name: 'Passport Sheet',    category: 'Print Tools', icon: Icons.portrait_rounded,     color: kBlue,    description: '2/4/6/8 passport photos on A4 sheet',     route: AppConstants.routePassportSheet),
    ToolModel(id: 'multi-copy',   name: 'Multiple Copies',   category: 'Print Tools', icon: Icons.copy_all_rounded,     color: kGreen,   description: 'Tile any image multiple times on a page', route: AppConstants.routeMultipleCopy),
    // QR & Barcode
    ToolModel(id: 'qr-gen',       name: 'QR Generator',      category: 'QR & Barcode', icon: Icons.qr_code,             color: kPurple,  description: 'Generate QR codes',    route: AppConstants.routeQrTools),
    ToolModel(id: 'barcode-gen',  name: 'Barcode Generator',  category: 'QR & Barcode', icon: Icons.barcode_reader,      color: kIndigoDk, description: 'Generate barcodes',   route: AppConstants.routeQrTools),
    // Signature
    ToolModel(id: 'signature',    name: 'Signature Tool',    category: 'Signature Tools', icon: Icons.draw,              color: kPink,    description: 'Create digital signatures', route: AppConstants.routeSignature),
    // Aadhaar
    ToolModel(id: 'aadhaar',      name: 'Aadhaar Tools',     category: 'Aadhaar Tools', icon: Icons.credit_card,         color: kOrange,  description: 'Aadhaar document tools',   route: AppConstants.routeAadhaar),
    // PAN
    ToolModel(id: 'pan',          name: 'PAN Tools',          category: 'PAN Tools', icon: Icons.payment,                color: kCyan,    description: 'PAN card tools',           route: AppConstants.routePan),
    // Print (hub entry — navigates to PrintScreen)
    ToolModel(id: 'print',        name: 'Print Tools',        category: 'Print Tools', icon: Icons.print,                color: kIndigo,  description: 'Printing utilities',       route: AppConstants.routePrint),
    // Utilities
    ToolModel(id: 'calculator',   name: 'Calculator',         category: 'Utilities', icon: Icons.calculate,              color: kSlate,   description: 'Basic calculator',         route: AppConstants.routeUtilities),
    ToolModel(id: 'unit-conv',    name: 'Unit Converter',     category: 'Utilities', icon: Icons.swap_horiz,             color: kSlateDk, description: 'Convert units',            route: AppConstants.routeUtilities),
    // Document Tools — 8 tools
    ToolModel(id: 'doc-aadhaar',  name: 'Aadhaar Tools',      category: 'Document Tools', icon: Icons.credit_card,        color: kOrange,  description: 'Crop, layout & print Aadhaar cards',  route: AppConstants.routeDocAadhaar),
    ToolModel(id: 'doc-pan',      name: 'PAN Card Tools',      category: 'Document Tools', icon: Icons.payment,            color: kCyan,    description: 'Crop, print-layout PAN card copies',  route: AppConstants.routeDocPan),
    ToolModel(id: 'doc-voter',    name: 'Voter ID Tools',      category: 'Document Tools', icon: Icons.how_to_vote,        color: kGreen,   description: 'Front/Back crop & print ready',       route: AppConstants.routeDocVoterId),
    ToolModel(id: 'doc-driving',  name: 'Driving License',     category: 'Document Tools', icon: Icons.drive_eta,          color: kBlue,    description: 'Front/Back detection & print',        route: AppConstants.routeDocDrivingLicense),
    ToolModel(id: 'doc-passport', name: 'Passport Tools',      category: 'Document Tools', icon: Icons.book_outlined,      color: kIndigo,  description: 'Passport crop, sizes & PDF export',   route: AppConstants.routeDocPassport),
    ToolModel(id: 'doc-sig',      name: 'Signature Tools',     category: 'Document Tools', icon: Icons.draw,               color: kPink,    description: 'Remove bg, transparent PNG export',   route: AppConstants.routeDocSignature),
    ToolModel(id: 'doc-stamp',    name: 'Stamp Maker',         category: 'Document Tools', icon: Icons.verified,           color: kRed,     description: 'Round & square official stamps',      route: AppConstants.routeDocStampMaker),
    ToolModel(id: 'doc-idcard',   name: 'ID Card Generator',   category: 'Document Tools', icon: Icons.badge_outlined,     color: kPurple,  description: 'Student, Employee & Visitor ID cards', route: AppConstants.routeDocIdCard),
  ];

  // ── All Categories ──────────────────────────────────────────────────────────
  static final List<CategoryModel> allCategories = [
    CategoryModel(id: 'photo',     name: 'Photo Tools',          icon: Icons.photo_library,          color: kGreen,  gradient: [kGreen, kGreenDk],     count: 16, route: AppConstants.routePhotoTools),
    CategoryModel(id: 'advanced',  name: 'Advanced Photo Tools', icon: Icons.auto_awesome,           color: kPurple, gradient: [kPurple, kPurpleDk],   count: 10, route: AppConstants.routeAdvancedPhotoTools),
    CategoryModel(id: 'aadhaar',   name: 'Aadhaar Tools',    icon: Icons.credit_card,            color: kOrange, gradient: [kOrange, kOrangeDk],  count: 3,  route: AppConstants.routeAadhaar),
    CategoryModel(id: 'pan',       name: 'PAN Tools',        icon: Icons.payment,                color: kCyan,   gradient: [kCyan, kCyanDk],     count: 3,  route: AppConstants.routePan),
    CategoryModel(id: 'pdf',       name: 'PDF Tools',        icon: Icons.picture_as_pdf,         color: kRed,    gradient: [kRed, kRedDk],       count: 9,  route: AppConstants.routePdfTools),
    CategoryModel(id: 'qr',        name: 'QR & Barcode',     icon: Icons.qr_code_scanner,        color: kPurple, gradient: [kPurple, kPurpleDk], count: 4,  route: AppConstants.routeQrTools),
    CategoryModel(id: 'signature', name: 'Signature Tools',  icon: Icons.draw,                   color: kPink,   gradient: [kPink, kPinkDk],     count: 2,  route: AppConstants.routeSignature),
    CategoryModel(id: 'print',     name: 'Print Tools',      icon: Icons.print,                  color: kIndigo, gradient: [kIndigo, kIndigoDk], count: 3,  route: AppConstants.routePrint),
    CategoryModel(id: 'utilities', name: 'Utilities',        icon: Icons.build,                  color: kSlate,  gradient: [kSlate, kSlateDk],   count: 7,  route: AppConstants.routeUtilities),
    CategoryModel(id: 'documents', name: 'Document Tools',   icon: Icons.description_outlined,   color: kOrange, gradient: [kOrange, kOrangeDk], count: 8,  route: AppConstants.routeDocumentTools),
  ];

  AppProvider() {
    _init();
  }

  Future<void> _init() async {
    _loading = true;
    await Future.wait([
      _loadFavorites(),
      _loadRecent(),
    ]);
    _loading = false;
    notifyListeners();
  }

  Future<void> _loadFavorites() async {
    _favoriteIds = await DatabaseService.instance.getFavoriteIds();
  }

  Future<void> _loadRecent() async {
    _recentFiles = await DatabaseService.instance.getRecentFiles();
  }

  bool isFavorite(String toolId) => _favoriteIds.contains(toolId);

  Future<void> toggleFavorite(String toolId) async {
    if (_favoriteIds.contains(toolId)) {
      _favoriteIds.remove(toolId);
      await DatabaseService.instance.removeFavorite(toolId);
    } else {
      _favoriteIds.add(toolId);
      await DatabaseService.instance.addFavorite(toolId);
    }
    notifyListeners();
  }

  Future<void> addRecentFile(RecentFileModel file) async {
    await DatabaseService.instance.addRecentFile(file);
    _recentFiles = await DatabaseService.instance.getRecentFiles();
    notifyListeners();
  }

  Future<void> clearRecent() async {
    await DatabaseService.instance.clearRecentFiles();
    _recentFiles = [];
    notifyListeners();
  }

  List<ToolModel> get favoriteTools =>
      allTools.where((t) => _favoriteIds.contains(t.id)).toList();

  List<ToolModel> toolsForCategory(String categoryId) =>
      allTools.where((t) => t.category == allCategories.firstWhere((c) => c.id == categoryId).name).toList();

  Map<String, int> get stats => {
    'totalTools': allTools.length,
    'recentFiles': _recentFiles.length,
    'favorites': _favoriteIds.length,
  };

  List<ToolModel> search(String query) {
    if (query.isEmpty) return [];
    final q = query.toLowerCase();
    return allTools.where((t) =>
        t.name.toLowerCase().contains(q) ||
        t.category.toLowerCase().contains(q) ||
        t.description.toLowerCase().contains(q)).toList();
  }
}
