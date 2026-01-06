import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:permission_handler/permission_handler.dart';

class ARPage extends StatefulWidget {
  final String? modelUrl;

  const ARPage({
    Key? key,
    this.modelUrl,
  }) : super(key: key);

  @override
  State<ARPage> createState() => _ARPageState();
}

class _ARPageState extends State<ARPage> {
  late InAppWebViewController _controller;
  bool _isLoading = true;

  // 8th Wall URL
  final String _8thWallUrl = 'https://eucliwoodyhugo.8thwall.app/kubophhhh/';

  @override
  void initState() {
    super.initState();
    _initializeAR();
  }

  Future<void> _initializeAR() async {
    // Show system UI temporarily for permission dialogs
    await SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: [SystemUiOverlay.top, SystemUiOverlay.bottom],
    );

    // Request camera permission
    final cameraStatus = await Permission.camera.request();
    
    if (cameraStatus.isGranted) {
      print('✅ Camera permission granted');
    } else if (cameraStatus.isDenied) {
      print('❌ Camera permission denied');
      if (mounted) {
        _showPermissionDialog();
      }
      return;
    } else if (cameraStatus.isPermanentlyDenied) {
      print('❌ Camera permission permanently denied');
      if (mounted) {
        _showPermissionDialog(permanent: true);
      }
      return;
    }

    // Request location permission (REQUIRED for 8th Wall AR tracking)
    final locationStatus = await Permission.location.request();
    
    if (locationStatus.isGranted) {
      print('✅ Location permission granted');
    } else if (locationStatus.isDenied) {
      print('❌ Location permission denied');
      if (mounted) {
        _showPermissionDialog(isLocation: true);
      }
      return;
    } else if (locationStatus.isPermanentlyDenied) {
      print('❌ Location permission permanently denied');
      if (mounted) {
        _showPermissionDialog(permanent: true, isLocation: true);
      }
      return;
    }

    // Give OS time to finalize permissions
    await Future.delayed(const Duration(milliseconds: 1000));
    
    // Hide system UI again
    await SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: [],
    );
  }

  void _showPermissionDialog({bool permanent = false, bool isLocation = false}) {
    final permissionType = isLocation ? 'Location' : 'Camera';
    final icon = isLocation ? '📍' : '📷';
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text('$icon $permissionType Access Required'),
        content: Text(
          permanent
              ? '$permissionType permission was permanently denied. Please enable it in Settings to use AR features.'
              : 'This app needs $permissionType access for 8th Wall AR to work properly. Please grant permission.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Close AR page
            },
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context); // Close dialog
              if (permanent) {
                await openAppSettings();
              } else {
                // Retry permission request
                setState(() {
                  _isLoading = true;
                });
                await _initializeAR();
              }
            },
            child: Text(permanent ? 'Open Settings' : 'Retry'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    // Restore system UI when leaving AR
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: [],
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            InAppWebView(
              initialUrlRequest: URLRequest(
                url: WebUri(_8thWallUrl),
              ),
              initialSettings: InAppWebViewSettings(
                // Camera & Media
                mediaPlaybackRequiresUserGesture: false,
                allowsInlineMediaPlayback: true,
                
                // JavaScript
                javaScriptEnabled: true,
                javaScriptCanOpenWindowsAutomatically: true,
                
                // Storage
                domStorageEnabled: true,
                databaseEnabled: true,
                
                // Performance & Rendering
                useHybridComposition: true,
                hardwareAcceleration: true,
                
                // Access
                allowFileAccess: true,
                allowContentAccess: true,
                allowFileAccessFromFileURLs: true,
                allowUniversalAccessFromFileURLs: true,
                
                // Security
                mixedContentMode: MixedContentMode.MIXED_CONTENT_ALWAYS_ALLOW,
                
                // Cache - DISABLE for testing
                cacheEnabled: false,
                clearCache: true,
                
                // Cookies
                thirdPartyCookiesEnabled: true,
                
                // User Agent - Use real Chrome mobile
                userAgent: 'Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
                
                // Viewport
                useWideViewPort: true,
                loadWithOverviewMode: true,
                
                // Allow background running
                disableContextMenu: false,
                
                // Geolocation (8th Wall might need this)
                geolocationEnabled: true,
              ),

              // Camera permission (Android)
              androidOnPermissionRequest: (controller, origin, resources) async {
                return PermissionRequestResponse(
                  resources: resources,
                  action: PermissionRequestResponseAction.GRANT,
                );
              },

              onLoadStart: (controller, url) {
                print('🔄 Loading started: $url');
                setState(() {
                  _isLoading = true;
                });
              },

              onLoadStop: (controller, url) async {
                print('✅ Loading completed: $url');
                
                // Give 8th Wall extra time to initialize
                await Future.delayed(const Duration(seconds: 2));
                
                setState(() {
                  _isLoading = false;
                });
                
                // Check if page loaded correctly
                final html = await controller.evaluateJavascript(source: '''
                  document.body.innerHTML.length > 0 ? 'loaded' : 'empty'
                ''');
                print('📄 Page content status: $html');
              },

              onProgressChanged: (controller, progress) {
                print('📊 Loading progress: $progress%');
              },

              onWebViewCreated: (controller) async {
                _controller = controller;
                
                // Wait for permission to be ready
                await Future.delayed(const Duration(milliseconds: 500));
                
                // Inject JavaScript to handle camera access
                await controller.evaluateJavascript(source: '''
                  console.log('🎬 Initializing camera access...');
                  
                  // Override getUserMedia to log requests
                  const originalGetUserMedia = navigator.mediaDevices.getUserMedia.bind(navigator.mediaDevices);
                  navigator.mediaDevices.getUserMedia = async function(constraints) {
                    console.log('📹 Camera requested with constraints:', JSON.stringify(constraints));
                    try {
                      const stream = await originalGetUserMedia(constraints);
                      console.log('✅ Camera stream obtained successfully');
                      return stream;
                    } catch (error) {
                      console.error('❌ Camera access error:', error.name, error.message);
                      throw error;
                    }
                  };
                  
                  // Pre-request camera to warm it up
                  setTimeout(async () => {
                    try {
                      const stream = await navigator.mediaDevices.getUserMedia({ 
                        video: { 
                          facingMode: 'environment',
                          width: { ideal: 1280 },
                          height: { ideal: 720 }
                        } 
                      });
                      console.log('✅ Camera pre-warmed successfully');
                      // Keep stream alive for 8th Wall to use
                      window.preWarmedStream = stream;
                    } catch (error) {
                      console.error('❌ Camera pre-warm failed:', error.name, error.message);
                    }
                  }, 1000);
                ''');
              },

              onConsoleMessage: (controller, consoleMessage) {
                // Log all console messages from WebView
                final msg = consoleMessage.message;
                print("🌐 WebView Console [${consoleMessage.messageLevel}]: $msg");
                
                // Show critical errors to user
                if (msg.contains('Camera') && msg.contains('denied')) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Camera access was denied in WebView. Please check permissions.'),
                          backgroundColor: Colors.red,
                          duration: Duration(seconds: 5),
                        ),
                      );
                    }
                  });
                }
              },

              onPermissionRequest: (controller, request) async {
                return PermissionResponse(
                  resources: request.resources,
                  action: PermissionResponseAction.GRANT,
                );
              },

              onLoadError: (controller, url, code, message) {
                print("❌ Load error: $message (Code: $code)");
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Failed to load AR: $message'),
                      backgroundColor: Colors.red,
                      action: SnackBarAction(
                        label: 'Retry',
                        textColor: Colors.white,
                        onPressed: () {
                          _controller.reload();
                        },
                      ),
                    ),
                  );
                }
              },

              onLoadHttpError: (controller, url, statusCode, description) {
                print("❌ HTTP error: $statusCode - $description");
              },

              onReceivedError: (controller, request, error) {
                print("❌ Received error: ${error.description}");
              },
            ),

            // Loading indicator
            if (_isLoading)
              Container(
                color: Colors.black,
                child: const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                      SizedBox(height: 16),
                      Text(
                        'Loading 8th Wall AR Experience...',
                        style: TextStyle(color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ),

            // Close AR button
            Positioned(
              top: 16,
              right: 16,
              child: FloatingActionButton(
                mini: true,
                backgroundColor: Colors.black.withOpacity(0.6),
                onPressed: () => Navigator.pop(context),
                child: const Icon(Icons.close, color: Colors.white),
              ),
            ),

            // Info button
            Positioned(
              top: 16,
              left: 16,
              child: FloatingActionButton(
                mini: true,
                backgroundColor: Colors.black.withOpacity(0.6),
                onPressed: () {
                  _showARInstructions();
                },
                child: const Icon(Icons.info_outline, color: Colors.white),
              ),
            ),

            // Reload button
            Positioned(
              bottom: 16,
              right: 16,
              child: FloatingActionButton(
                mini: true,
                backgroundColor: Colors.blue.withOpacity(0.8),
                onPressed: () {
                  print('🔄 Reloading WebView...');
                  setState(() {
                    _isLoading = true;
                  });
                  _controller.reload();
                },
                child: const Icon(Icons.refresh, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showARInstructions() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('AR Instructions'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('📱 Point your camera at a surface'),
            SizedBox(height: 8),
            Text('👆 Tap to interact with AR objects'),
            SizedBox(height: 8),
            Text('🔄 Move your device to explore'),
            SizedBox(height: 12),
            Text(
              'Powered by 8th Wall',
              style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }
}