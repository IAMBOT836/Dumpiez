import 'dart:io'; // Needed to reference physical image files on disk
import 'package:camera/camera.dart'; // Official Flutter camera package
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart'; // Fetch local application storage directories
import 'package:dumpiez/gallery_screen.dart'; // Monthly calendar gallery screen

/// The entry point of the Flutter application.
void main() {
  runApp(const DumpiezApp());
}

/// The root widget of the Dumpiez application.
class DumpiezApp extends StatelessWidget {
  const DumpiezApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Dumpiez',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0C0E12),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFCCFF00), // Premium Neon Lime accent
          secondary: Color(0xFF1E222B), // Slate gray backgrounds
          surface: Color(0xFF161A22),
          onPrimary: Color(0xFF0C0E12),
          onSecondary: Colors.white,
        ),
        useMaterial3: true,
      ),
      home: const WelcomeScreen(),
    );
  }
}

/// The WelcomeScreen.
/// We converted this from a StatelessWidget to a StatefulWidget.
/// StatefulWidgets are necessary when a screen's visual state can mutate
/// dynamically (e.g. initializing a camera, streaming video, or displaying a snapped photo).
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  CameraController? _controller;
  List<CameraDescription> _cameras = [];
  bool _isCameraInitialized = false;
  String? _capturedImagePath;
  bool _isCapturing = false;

  // =========================================================================
  // LIFECYCLE METHOD 1: initState()
  // =========================================================================
  /// Called exactly once when this widget is first inserted into the widget tree.
  /// Excellent place to perform one-time setups like querying hardware and initializers.
  @override
  void initState() {
    super.initState();
    _initializeCamera(); // Initiates camera hardware setup on screen boot
  }

  /// Queries the available device hardware sensors and configures the camera feed.
  Future<void> _initializeCamera() async {
    try {
      // 1. Fetch list of all physical cameras (front, back, external)
      _cameras = await availableCameras();
      
      if (_cameras.isEmpty) {
        debugPrint("No physical cameras detected on this device.");
        return;
      }

      // 2. Locate the first available rear-facing camera sensor
      CameraDescription? rearCamera;
      for (var camera in _cameras) {
        if (camera.lensDirection == CameraLensDirection.back) {
          rearCamera = camera;
          break;
        }
      }

      // Fallback to the first available camera sensor (e.g. front camera) if no rear camera is found
      final selectedCamera = rearCamera ?? _cameras.first;

      // 3. Instantiate the CameraController
      // We set ResolutionPreset.medium to load a fast, memory-friendly stream
      // We set enableAudio to false to bypass prompting the user for mic permissions!
      _controller = CameraController(
        selectedCamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      // 4. Initialize hardware communication
      await _controller!.initialize();
      
      // If the widget was removed from the tree while we were awaiting initialization,
      // calling setState() would trigger an memory leak/error. We guard it using "mounted".
      if (mounted) {
        setState(() {
          _isCameraInitialized = true;
        });
      }
    } catch (e) {
      debugPrint("Failed to initialize camera: $e");
    }
  }

  // =========================================================================
  // LIFECYCLE METHOD 2: dispose()
  // =========================================================================
  /// Called when the widget is permanently removed from the widget tree.
  /// CRITICAL: Used to clean up memory, close streams, and release hardware hooks.
  @override
  void dispose() {
    // Release camera sensor resource back to the operating system.
    // If we skip this, the hardware camera engine stays active in the background,
    // causing severe processor drainage and draining the phone's battery!
    _controller?.dispose();
    super.dispose();
  }

  /// Snaps a picture from the live camera feed and freezes the viewport.
  Future<void> _takePhoto() async {
    if (_controller == null || !_controller!.value.isInitialized) {
      return;
    }

    if (_isCapturing) return;

    setState(() {
      _isCapturing = true;
    });

    try {
      // takePicture() triggers the shutter, saves the file in temporary storage,
      // and returns an XFile pointer representing its local path.
      final XFile file = await _controller!.takePicture();
      
      // Fetch permanent application documents directory
      final Directory appDocDir = await getApplicationDocumentsDirectory();
      
      // Create a unique filename based on the current date: dump_yyyy_MM_dd.jpg
      final DateTime now = DateTime.now();
      final String year = now.year.toString();
      final String month = now.month.toString().padLeft(2, '0');
      final String day = now.day.toString().padLeft(2, '0');
      final String fileName = 'dump_${year}_${month}_$day.jpg';
      final String permanentPath = '${appDocDir.path}/$fileName';
      
      // Copy the file to the permanent location
      await file.saveTo(permanentPath);
      
      setState(() {
        _capturedImagePath = permanentPath;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Photo saved for today!"),
            behavior: SnackBarBehavior.floating,
            backgroundColor: Color(0xFF1E222B),
          ),
        );
      }
    } catch (e) {
      debugPrint("Shutter capture failed: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Capture failed: $e"),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isCapturing = false;
        });
      }
    }
  }

  /// Resets the state to unfreeze the screen and start streaming the camera again.
  void _retakePhoto() {
    setState(() {
      _capturedImagePath = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              
              // ==========================================
              // PART 1: HEADER SECTION (Logo, Gallery Navigation, & Description)
              // ==========================================
              Column(
                children: [
                  const SizedBox(height: 20.0),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Spacer to perfectly center the logo
                      const SizedBox(width: 48.0),
                      
                      // Centered Logo
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'Dump',
                            style: TextStyle(
                              fontSize: 42.0,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -1.5,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            'iez',
                            style: TextStyle(
                              fontSize: 42.0,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -1.5,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                      
                      // Sleek Calendar/History Gallery Icon Button
                      IconButton(
                        icon: const Icon(
                          Icons.calendar_month_outlined,
                          size: 28.0,
                        ),
                        color: Colors.white.withValues(alpha: 0.85),
                        tooltip: 'View History Gallery',
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const GalleryScreen(),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 8.0),
                  Text(
                    'Your daily raw dump. No filters, no edits.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16.0,
                      color: Colors.grey[400],
                      fontWeight: FontWeight.w400,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),

              // ==========================================
              // PART 2: CENTRAL SECTION (Live Viewport or Picture)
              // ==========================================
              Center(
                child: Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(maxWidth: 320),
                  height: 320,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.secondary,
                    borderRadius: BorderRadius.circular(28.0),
                    border: Border.all(
                      color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.15),
                      width: 2.0,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.04),
                        blurRadius: 30,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  // ClipRRect crops any child widgets that exceed our 28.0 rounded corners.
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(26.0),
                    child: _buildCentralViewportContent(),
                  ),
                ),
              ),

              // ==========================================
              // PART 3: ACTION SECTION (The Button Controls)
              // ==========================================
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildActionButton(),
                  const SizedBox(height: 20.0),
                  Text(
                    'Dumpiez • Made with Flutter',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.0,
                      color: Colors.grey[600],
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 10.0),
                ],
              ),

            ],
          ),
        ),
      ),
    );
  }

  /// Helper widget to build the content of our central Polaroid viewport card
  Widget _buildCentralViewportContent() {
    // Case A: Image captured. Display the picture!
    if (_capturedImagePath != null) {
      return Image.file(
        File(_capturedImagePath!),
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
      );
    }

    // Case B: Camera initialized successfully. Stream the live feed!
    if (_isCameraInitialized && _controller != null && _controller!.value.isInitialized) {
      return SizedBox(
        width: double.infinity,
        height: double.infinity,
        // FittedBox + BoxFit.cover makes the camera feed crop perfectly into our square viewport 
        // without stretching or showing black bars!
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: _controller!.value.previewSize!.height,
            height: _controller!.value.previewSize!.width,
            child: CameraPreview(_controller!),
          ),
        ),
      );
    }

    // Case C: No cameras available at all (graceful degradation for simulator/tests)
    if (_cameras.isEmpty && !_isCameraInitialized) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20.0),
            decoration: BoxDecoration(
              color: const Color(0xFF13171F),
              shape: BoxShape.circle,
              border: Border.all(
                color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.3),
                width: 1.0,
              ),
            ),
            child: Icon(
              Icons.camera_alt_outlined,
              size: 48.0,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(height: 24.0),
          const Text(
            'No camera available',
            style: TextStyle(
              fontSize: 18.0,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8.0),
          Text(
            'Running on a simulator or test.\nTap button below to simulate snap!',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14.0,
              color: Colors.grey[500],
              height: 1.4,
            ),
          ),
        ],
      );
    }

    // Case D: Camera is found but currently initializing. Show clean premium loader!
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 20.0),
          Text(
            'Waking up camera...',
            style: TextStyle(
              fontSize: 14.0,
              color: Colors.grey[400],
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  /// Helper widget to build the action button based on our app's capture state
  Widget _buildActionButton() {
    final hasPhoto = _capturedImagePath != null;

    // Sub-State: Camera or photo captured is currently loading/snapping
    if (_isCapturing) {
      return ElevatedButton(
        onPressed: null, // Disables button interactions while snapping
        style: ElevatedButton.styleFrom(
          backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.5),
          padding: const EdgeInsets.symmetric(vertical: 18.0),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.0),
          ),
        ),
        child: SizedBox(
          height: 24,
          width: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: Theme.of(context).colorScheme.onPrimary,
          ),
        ),
      );
    }

    // Sub-State 1: A photo is currently frozen. Show Retake action!
    if (hasPhoto) {
      return ElevatedButton(
        onPressed: _retakePhoto,
        style: ElevatedButton.styleFrom(
          // Deep dark slate gray background for a secondary/retake action
          backgroundColor: const Color(0xFF1E222B),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 18.0),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.0),
            side: BorderSide(
              color: Colors.white.withValues(alpha: 0.1),
              width: 1.0,
            ),
          ),
          elevation: 2,
        ),
        child: const Text(
          'Retake Photo',
          style: TextStyle(
            fontSize: 18.0,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
          ),
        ),
      );
    }

    // Sub-State 2: Normal camera view. Show Take Photo action!
    return ElevatedButton(
      onPressed: () async {
        // If cameras list is empty, we are running in a simulator/test environment.
        // We simulate a capture to let the developer test layouts without crashing!
        if (_cameras.isEmpty) {
          try {
            // Write a dummy file so Image.file doesn't crash on layout load
            final Directory appDocDir = await getApplicationDocumentsDirectory();
            final DateTime now = DateTime.now();
            final String year = now.year.toString();
            final String month = now.month.toString().padLeft(2, '0');
            final String day = now.day.toString().padLeft(2, '0');
            final String fileName = 'dump_${year}_${month}_$day.jpg';
            final String permanentPath = '${appDocDir.path}/$fileName';
            
            final File dummyFile = File(permanentPath);
            await dummyFile.writeAsString("Simulated image data");

            setState(() {
              _capturedImagePath = permanentPath;
            });

            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Photo saved for today!'),
                  behavior: SnackBarBehavior.floating,
                  backgroundColor: Color(0xFF1E222B),
                ),
              );
            }
          } catch (e) {
            debugPrint("Simulated permanent saving failed: $e");
          }
        } else {
          _takePhoto();
        }
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: Theme.of(context).colorScheme.primary, // Neon Lime
        foregroundColor: Theme.of(context).colorScheme.onPrimary, // Black Text
        padding: const EdgeInsets.symmetric(vertical: 18.0),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.0),
        ),
        elevation: 8,
        shadowColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.4),
      ),
      child: const Text(
        'Take Today\'s Photo',
        style: TextStyle(
          fontSize: 18.0,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
