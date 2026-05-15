import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:vibration/vibration.dart';
import '../providers/scan_provider.dart';
import '../utils/constants.dart';
import '../utils/theme.dart';
import 'result_bottom_sheet.dart';
import 'history_screen.dart';

class HomeCameraScreen extends StatefulWidget {
  const HomeCameraScreen({super.key});

  @override
  State<HomeCameraScreen> createState() => _HomeCameraScreenState();
}

class _HomeCameraScreenState extends State<HomeCameraScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  CameraController? _cameraController;
  List<CameraDescription> _cameras = [];
  bool _isCameraReady = false;
  bool _isFlashOn = false;
  bool _isCapturing = false;

  // Laser scanning animation
  late AnimationController _laserController;
  late Animation<double> _laserPosition;
  bool _showLaser = false;

  // Shutter animation
  late AnimationController _shutterController;
  late Animation<double> _shutterScale;

  // Mode selector
  String _selectedMode = AppConstants.modeGeneral;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _laserController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _laserPosition = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _laserController, curve: Curves.easeInOut),
    );

    _shutterController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
    _shutterScale = Tween<double>(begin: 1.0, end: 0.85).animate(
      CurvedAnimation(parent: _shutterController, curve: Curves.easeInOut),
    );

    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) return;

      _cameraController = CameraController(
        _cameras.first,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );

      await _cameraController!.initialize();
      if (mounted) {
        setState(() => _isCameraReady = true);
      }
    } catch (e) {
      debugPrint('Camera error: $e');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }
    if (state == AppLifecycleState.inactive) {
      _cameraController?.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _initCamera();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cameraController?.dispose();
    _laserController.dispose();
    _shutterController.dispose();
    super.dispose();
  }

  Future<void> _toggleFlash() async {
    if (_cameraController == null) return;
    try {
      _isFlashOn = !_isFlashOn;
      await _cameraController!.setFlashMode(
        _isFlashOn ? FlashMode.torch : FlashMode.off,
      );
      setState(() {});
    } catch (e) {
      debugPrint('Flash error: $e');
    }
  }

  Future<void> _captureAndProcess() async {
    if (_isCapturing || _cameraController == null || !_isCameraReady) return;

    // Capture provider reference before async operations
    final scanProvider = context.read<ScanProvider>();

    setState(() => _isCapturing = true);

    // Haptic feedback
    HapticFeedback.mediumImpact();
    try {
      await Vibration.vibrate(duration: 50);
    } catch (_) {}

    // Shutter animation
    await _shutterController.forward();
    await _shutterController.reverse();

    // Start laser animation
    setState(() => _showLaser = true);
    _laserController.repeat(reverse: true);

    try {
      // Capture photo
      final XFile photo = await _cameraController!.takePicture();
      final Uint8List imageBytes = await photo.readAsBytes();

      // Process with scan provider
      scanProvider.setMode(_selectedMode);
      final result = await scanProvider.processImage(imageBytes);

      // Stop laser
      _laserController.stop();
      if (!mounted) return;
      setState(() => _showLaser = false);

      // Haptic on complete
      HapticFeedback.heavyImpact();

      // Show result bottom sheet
      if (result != null) {
        _showResultSheet(result.result, result.mode, result.imageUrl);
      } else if (scanProvider.state == ScanState.error) {
        _showErrorSnackbar(scanProvider.errorMessage);
      }
    } catch (e) {
      _laserController.stop();
      setState(() => _showLaser = false);
      _showErrorSnackbar('Failed to capture image: $e');
    } finally {
      setState(() => _isCapturing = false);
    }
  }

  void _showResultSheet(String result, String mode, String imageUrl) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) =>
          ResultBottomSheet(result: result, mode: mode, imageUrl: imageUrl),
    );
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.red.shade700,
      ),
    );
  }

  Color get _modeColor {
    switch (_selectedMode) {
      case AppConstants.modeGeneral:
        return LenzoTheme.generalColor;
      case AppConstants.modeNature:
        return LenzoTheme.natureColor;
      case AppConstants.modeFood:
        return LenzoTheme.foodColor;
      case AppConstants.modeBooks:
        return LenzoTheme.booksColor;
      case AppConstants.modeNotes:
        return LenzoTheme.notesColor;
      default:
        return LenzoTheme.primaryCyan;
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            // ── Camera Preview ──
            if (_isCameraReady && _cameraController != null)
              Positioned.fill(
                child: ClipRRect(child: CameraPreview(_cameraController!)),
              )
            else
              const Center(
                child: CircularProgressIndicator(color: LenzoTheme.primaryCyan),
              ),

            // ── Viewfinder overlay ──
            if (_isCameraReady) _buildViewfinder(size),

            // ── Laser scan line ──
            if (_showLaser) _buildLaserLine(size),

            // ── Top bar ──
            _buildTopBar(),

            // ── Processing overlay ──
            _buildProcessingOverlay(),

            // ── Bottom controls ──
            _buildBottomControls(size),
          ],
        ),
      ),
    );
  }

  Widget _buildViewfinder(Size size) {
    final viewfinderSize = size.width * 0.75;
    return Center(
      child: Container(
        width: viewfinderSize,
        height: viewfinderSize,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(LenzoTheme.radiusLg),
          border: Border.all(
            color: _modeColor.withValues(alpha: 0.5),
            width: 2,
          ),
        ),
        child: Stack(
          children: [
            // Corner brackets
            ..._buildCornerBrackets(viewfinderSize),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildCornerBrackets(double size) {
    const bracketLength = 30.0;
    const bracketWidth = 3.0;
    final color = _modeColor;

    return [
      // Top-left
      Positioned(
        top: -1,
        left: -1,
        child: _cornerBracket(color, bracketLength, bracketWidth, true, true),
      ),
      // Top-right
      Positioned(
        top: -1,
        right: -1,
        child: _cornerBracket(color, bracketLength, bracketWidth, true, false),
      ),
      // Bottom-left
      Positioned(
        bottom: -1,
        left: -1,
        child: _cornerBracket(color, bracketLength, bracketWidth, false, true),
      ),
      // Bottom-right
      Positioned(
        bottom: -1,
        right: -1,
        child: _cornerBracket(color, bracketLength, bracketWidth, false, false),
      ),
    ];
  }

  Widget _cornerBracket(
    Color color,
    double length,
    double width,
    bool isTop,
    bool isLeft,
  ) {
    return SizedBox(
      width: length,
      height: length,
      child: CustomPaint(
        painter: _CornerBracketPainter(
          color: color,
          strokeWidth: width,
          isTop: isTop,
          isLeft: isLeft,
        ),
      ),
    );
  }

  Widget _buildLaserLine(Size size) {
    final viewfinderSize = size.width * 0.75;
    final viewfinderTop = (size.height - viewfinderSize) / 2;

    return AnimatedBuilder(
      animation: _laserPosition,
      builder: (context, child) {
        final yPos = viewfinderTop + (_laserPosition.value * viewfinderSize);
        return Positioned(
          top: yPos,
          left: (size.width - viewfinderSize) / 2,
          child: Container(
            width: viewfinderSize,
            height: 3,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.transparent,
                  _modeColor.withValues(alpha: 0.8),
                  _modeColor,
                  _modeColor.withValues(alpha: 0.8),
                  Colors.transparent,
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: _modeColor.withValues(alpha: 0.6),
                  blurRadius: 12,
                  spreadRadius: 4,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTopBar() {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Flash toggle
            _glassButton(
              icon: _isFlashOn
                  ? Icons.flash_on_rounded
                  : Icons.flash_off_rounded,
              color: _isFlashOn ? LenzoTheme.accentOrange : Colors.white,
              onTap: _toggleFlash,
              semanticLabel: _isFlashOn ? 'Turn off flash' : 'Turn on flash',
            ),

             // Logo
             ShaderMask(
               shaderCallback: (bounds) =>
                   LenzoTheme.primaryGradient.createShader(bounds),
               child: Text(
                 'LENZO',
                 style: LenzoTheme.headingSmall.copyWith(
                   color: Colors.white,
                   letterSpacing: 4,
                 ),
               ),
             ),
          ],
        ),
      ),
    );
  }

  Widget _glassButton({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    String? semanticLabel,
  }) {
    return Semantics(
      label: semanticLabel,
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.black.withValues(alpha: 0.35),
            border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
      ),
    );
  }

  Widget _buildProcessingOverlay() {
    return Consumer<ScanProvider>(
      builder: (context, scanProvider, child) {
        if (!scanProvider.isProcessing) return const SizedBox.shrink();

        return Positioned.fill(
          child: Container(
            color: Colors.black.withValues(alpha: 0.6),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 56,
                    height: 56,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      valueColor: AlwaysStoppedAnimation<Color>(_modeColor),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    scanProvider.stateMessage,
                    style: LenzoTheme.bodyMedium.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBottomControls(Size size) {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.transparent,
              Colors.black.withValues(alpha: 0.7),
              Colors.black.withValues(alpha: 0.9),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Mode selector ──
            _buildModeSelector(),
            const SizedBox(height: 24),

            // ── Shutter row ──
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                // History
                _glassButton(
                  icon: Icons.history_rounded,
                  color: Colors.white,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const HistoryScreen()),
                    );
                  },
                  semanticLabel: 'View scan history',
                ),

                // Shutter button
                _buildShutterButton(),

                // Gallery pick
                _glassButton(
                  icon: Icons.photo_library_outlined,
                  color: Colors.white,
                  onTap: _pickFromGallery,
                  semanticLabel: 'Pick from gallery',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModeSelector() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(LenzoTheme.radiusRound),
        color: Colors.black.withValues(alpha: 0.4),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Row(
        children: [
          _modeChip(
            label: 'General',
            mode: AppConstants.modeGeneral,
            color: LenzoTheme.generalColor,
          ),
          _modeChip(
            label: 'Food',
            mode: AppConstants.modeFood,
            color: LenzoTheme.foodColor,
          ),
          _modeChip(
            label: '🌿 Nature',
            mode: AppConstants.modeNature,
            color: LenzoTheme.natureColor,
          ),
          _modeChip(
            label: '📖 Books',
            mode: AppConstants.modeBooks,
            color: LenzoTheme.booksColor,
          ),
          _modeChip(
            label: '📋 Notes',
            mode: AppConstants.modeNotes,
            color: LenzoTheme.notesColor,
          ),
        ],
      ),
    );
  }

  Widget _modeChip({
    required String label,
    required String mode,
    required Color color,
  }) {
    final isSelected = _selectedMode == mode;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          context.read<ScanProvider>().setMode(mode);
          setState(() => _selectedMode = mode);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(LenzoTheme.radiusRound),
            color: isSelected
                ? color.withValues(alpha: 0.2)
                : Colors.transparent,
            border: Border.all(
              color: isSelected ? color : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: LenzoTheme.labelMedium.copyWith(
                color: isSelected ? color : Colors.white70,
                fontSize: 12,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildShutterButton() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _isCapturing ? null : _captureAndProcess,
      child: AnimatedBuilder(
        animation: _shutterScale,
        builder: (context, child) {
          return Transform.scale(
            scale: _shutterScale.value,
            child: Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 4),
                boxShadow: [
                  BoxShadow(
                    color: _modeColor.withValues(alpha: 0.4),
                    blurRadius: 20,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Container(
                margin: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LenzoTheme.scanModeGradient(_selectedMode),
                ),
                child: _isCapturing
                    ? const Padding(
                        padding: EdgeInsets.all(18),
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          valueColor: AlwaysStoppedAnimation(Colors.white),
                        ),
                      )
                    : const Icon(
                        Icons.center_focus_strong_rounded,
                        color: Colors.white,
                        size: 32,
                      ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _pickFromGallery() async {
    if (_isCapturing) return;

    final scanProvider = context.read<ScanProvider>();
    var processingStarted = false;

    try {
      final ImagePicker imagePicker = ImagePicker();
      final XFile? picker = await imagePicker.pickImage(
        source: ImageSource.gallery,
      );
      if (picker != null) {
        final bytes = await picker.readAsBytes();
        scanProvider.setMode(_selectedMode);

        if (!mounted) return;
        setState(() {
          _showLaser = true;
          _isCapturing = true;
        });
        _laserController.repeat(reverse: true);
        processingStarted = true;

        final result = await scanProvider.processImage(bytes);

        if (result != null) {
          if (!mounted) return;
          _showResultSheet(result.result, result.mode, result.imageUrl);
        } else if (scanProvider.state == ScanState.error) {
          if (!mounted) return;
          _showErrorSnackbar(scanProvider.errorMessage);
        }
      }
    } catch (e) {
      if (!mounted) return;
      _showErrorSnackbar('Gallery pick failed: $e');
    } finally {
      if (processingStarted) {
        _laserController.stop();
        if (mounted) {
          setState(() {
            _showLaser = false;
            _isCapturing = false;
          });
        }
      }
    }
  }
}

// ─── Corner Bracket Painter ─────────────────────────────
class _CornerBracketPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final bool isTop;
  final bool isLeft;

  _CornerBracketPainter({
    required this.color,
    required this.strokeWidth,
    required this.isTop,
    required this.isLeft,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path();

    if (isTop && isLeft) {
      path.moveTo(0, size.height);
      path.lineTo(0, 0);
      path.lineTo(size.width, 0);
    } else if (isTop && !isLeft) {
      path.moveTo(size.width, size.height);
      path.lineTo(size.width, 0);
      path.lineTo(0, 0);
    } else if (!isTop && isLeft) {
      path.moveTo(0, 0);
      path.lineTo(0, size.height);
      path.lineTo(size.width, size.height);
    } else {
      path.moveTo(size.width, 0);
      path.lineTo(size.width, size.height);
      path.lineTo(0, size.height);
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
