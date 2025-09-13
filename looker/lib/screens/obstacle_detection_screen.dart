
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:io' show Platform;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'dart:developer' as developer;
import '../services/logging_service.dart';
import 'dart:ui';
import 'dart:math';

/// Stateful widget for real-time obstacle detection and environmental awareness
/// 
/// Combines camera functionality with AI-powered computer vision to provide
/// accessible navigation assistance through audio obstacle announcements.
class ObstacleDetectionScreen extends StatefulWidget {
  const ObstacleDetectionScreen({super.key});

  @override
  ObstacleDetectionScreenState createState() => ObstacleDetectionScreenState();
}

/// State management for obstacle detection with camera and AI processing
class ObstacleDetectionScreenState extends State<ObstacleDetectionScreen> with TickerProviderStateMixin {
  // Camera system for real-time image capture
  CameraController? _cameraController;
  
  // Animation controller for visual feedback during processing
  late AnimationController _waveController;
  
  // Permission and system state management
  bool _isCameraPermissionGranted = false; // Camera access permission status
  
  // Audio feedback system for accessibility
  final FlutterTts _tts = FlutterTts();
  bool _ttsInitialized = false; // TTS system initialization status
  
  // Detection and processing state
  List<Map<String, dynamic>> _detections = []; // Current obstacle detection results
  Timer? _detectionTimer; // Timer for periodic detection processing
  bool _isProcessing = false; // Processing state to prevent overlapping requests
  
  // Backend service URLs for AI processing
  late String _backendUrl; // Primary backend endpoint for obstacle detection
  late String _fallbackBackendUrl; // Fallback endpoint for reliability

  @override
  void initState() {
    super.initState();
    
    // Initialize wave animation for visual processing feedback
    // Provides visual indication of active detection processing
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat()
     ..addListener(() => setState(() {}));
    
    // Configure backend service URLs from environment variables
    final backendIp = dotenv.env['BACKEND_IP'];
    final backendPort = dotenv.env['BACKEND_PORT'];
    final fallbackIp = dotenv.env['BACKEND_FALLBACK_IP'];
    final fallbackPort = dotenv.env['BACKEND_FALLBACK_PORT'];
    
    // Validate required environment configuration
    if (backendIp == null || backendPort == null || fallbackIp == null || fallbackPort == null) {
      throw Exception('Missing BACKEND_IP, BACKEND_PORT, BACKEND_FALLBACK_IP, or BACKEND_FALLBACK_PORT in .env file');
    }
    
    // Construct backend service endpoints for obstacle detection AI
    _backendUrl = 'http://$backendIp:$backendPort/obstacle_detection';
    _fallbackBackendUrl = 'http://$fallbackIp:$fallbackPort/obstacle_detection';
    _requestCameraPermission();
    _initializeTts();
  }

  Future<void> _initializeTts() async {
    if (!_ttsInitialized) {
      if (Platform.isAndroid || Platform.isIOS) {
        await _tts.setLanguage('en-US');
        await _tts.setSpeechRate(0.5);
        await _tts.setVolume(1.0);
        await _tts.setPitch(1.0);
        _ttsInitialized = true;
      }
    }
  }

  /// Generates spatial awareness message with distance and directional guidance for blind users
  String _generateSpatialAwarenessMessage(List<Map<String, dynamic>> detections) {
    if (detections.isEmpty) {
      return 'No obstacles detected.';
    }

    // Sort by distance (closest first) for priority-based announcements
    List<Map<String, dynamic>> sortedDetections = List.from(detections);
    sortedDetections.sort((a, b) {
      double distanceA = a['distance_meters']?.toDouble() ?? double.infinity;
      double distanceB = b['distance_meters']?.toDouble() ?? double.infinity;
      return distanceA.compareTo(distanceB);
    });

    List<String> messages = [];
    
    for (var detection in sortedDetections.take(2)) { // Limit to 2 closest obstacles
      String className = detection['class'] ?? 'Unknown object';
      double distance = detection['distance_meters']?.toDouble() ?? 0.0;
      String avoidanceInstruction = detection['avoidance_instruction'] ?? '';
      
      // Format distance message
      String distanceText;
      if (distance < 1.0) {
        distanceText = '${(distance * 100).round()} centimeters';
      } else {
        distanceText = '${distance.toStringAsFixed(1)} meters';
      }
      
      String obstacleMessage = '$className $distanceText away';
      if (avoidanceInstruction.isNotEmpty) {
        obstacleMessage += ', $avoidanceInstruction';
      }
      
      messages.add(obstacleMessage);
    }

    String prefix = detections.length == 1 
        ? 'Obstacle detected: ' 
        : 'Multiple obstacles detected: ';
    
    return prefix + messages.join('. ') + '.';
  }

  /// Generates concise visual summary for the bottom display card
  String _generateVisualSummary(List<Map<String, dynamic>> detections) {
    if (detections.isEmpty) {
      return 'No obstacles detected';
    }

    // Show closest obstacle with distance
    var closestObstacle = detections.reduce((curr, next) {
      double currDistance = curr['distance_meters']?.toDouble() ?? double.infinity;
      double nextDistance = next['distance_meters']?.toDouble() ?? double.infinity;
      return currDistance < nextDistance ? curr : next;
    });

    String className = closestObstacle['class'] ?? 'Unknown';
    double distance = closestObstacle['distance_meters']?.toDouble() ?? 0.0;
    double confidence = closestObstacle['confidence']?.toDouble() ?? 0.0;
    
    String distanceText = distance < 1.0 
        ? '${(distance * 100).round()}cm' 
        : '${distance.toStringAsFixed(1)}m';
    
    if (detections.length == 1) {
      return '$className at $distanceText (${(confidence * 100).toStringAsFixed(1)}%)';
    } else {
      return '$className at $distanceText (+${detections.length - 1} more)';
    }
  }

  Future<void> _speak(String text) async {
    if (_ttsInitialized) {
      await _tts.speak(text);
    } else {
      developer.log('TTS not initialized: $text');
    }
  }

  Future<void> _requestCameraPermission() async {
    var status = await Permission.camera.status;
    if (!status.isGranted) {
      status = await Permission.camera.request();
    }
    if (status.isGranted) {
      setState(() => _isCameraPermissionGranted = true);
      _initializeCamera();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Camera permission denied')),
      );
      await _speak('Camera permission denied. Please enable it in settings.');
    }
  }

  Future<void> _initializeCamera() async {
    try {
      final cameras = await availableCameras();
      final rearCamera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      _cameraController = CameraController(
        rearCamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await _cameraController!.initialize();
      if (mounted) {
        setState(() {});
        _startDetection();
      }
    } catch (e) {
      developer.log('Camera initialization error: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to initialize camera')),
      );
      await _speak('Failed to initialize camera.');
    }
  }

  void _startDetection() {
    _detectionTimer = Timer.periodic(const Duration(seconds: 4), (timer) async {
      if (!_isProcessing && _cameraController != null && _cameraController!.value.isInitialized) {
        _isProcessing = true;
        try {
          final image = await _cameraController!.takePicture();
          final bytes = await image.readAsBytes();
          await _sendImageToBackend(bytes);
        } catch (e) {
          developer.log('Error capturing image: $e');
          await _speak('Error capturing image.');
        } finally {
          _isProcessing = false;
        }
      }
    });
  }

  Future<void> _sendImageToBackend(Uint8List imageBytes) async {
    // Log obstacle detection usage
    LoggingService.logFeatureUsage(
      feature: 'obstacle_detection',
      action: 'image_capture',
      featureData: {
        'image_size_bytes': imageBytes.length,
      },
    );
    
    try {
      final request = http.MultipartRequest('POST', Uri.parse(_backendUrl))
        ..files.add(http.MultipartFile.fromBytes('image', imageBytes, filename: 'image.jpg'))
        ..fields['image_width'] = _cameraController!.value.previewSize!.width.toString();

      final response = await request.send().timeout(const Duration(seconds: 10), onTimeout: () async {
        developer.log('Request to $_backendUrl timed out, trying fallback: $_fallbackBackendUrl');
        final fallbackRequest = http.MultipartRequest('POST', Uri.parse(_fallbackBackendUrl))
          ..files.add(http.MultipartFile.fromBytes('image', imageBytes, filename: 'image.jpg'))
          ..fields['image_width'] = _cameraController!.value.previewSize!.width.toString();
        return await fallbackRequest.send().timeout(const Duration(seconds: 10));
      });

      final responseBody = await response.stream.bytesToString();
      developer.log('Backend response status: ${response.statusCode}, body: $responseBody');
      if (response.statusCode == 200) {
        final data = jsonDecode(responseBody);
        if (data['status'] == 'success') {
          setState(() {
            _detections = List<Map<String, dynamic>>.from(data['obstacles']);
          });
          if (_detections.isNotEmpty) {
            // Generate enhanced spatial awareness message with distance and direction
            String spatialMessage = _generateSpatialAwarenessMessage(_detections);
            
            // Log successful obstacle detection with spatial data
            LoggingService.logFeatureUsage(
              feature: 'obstacle_detection',
              action: 'obstacles_detected',
              featureData: {
                'obstacle_count': _detections.length,
                'obstacles': _detections.map((d) => d['class']).join(', '),
                'spatial_message': spatialMessage,
                'distances': _detections.map((d) => d['distance_meters']).toList(),
                'directions': _detections.map((d) => d['avoidance_instruction']).toList(),
              },
            );
            
            await _speak(spatialMessage);
          } else {
            // Log no obstacles detected
            LoggingService.logFeatureUsage(
              feature: 'obstacle_detection',
              action: 'no_obstacles',
              featureData: {
                'obstacle_count': 0,
              },
            );
            
            await _speak('No obstacles detected.');
          }
        } else {
          developer.log('Backend error: ${data['message']}');
          
          // Log backend error
          LoggingService.logError(
            error: 'Obstacle detection backend error: ${data['message']}',
            context: 'ObstacleDetectionScreen._sendImageToBackend',
            additionalData: {'backend_response': data},
          );
          
          await _speak('Error detecting obstacles: ${data['message']}');
        }
      } else {
        developer.log('Backend error: $responseBody');
        
        // Log HTTP error
        LoggingService.logError(
          error: 'Obstacle detection HTTP error: ${response.statusCode}',
          context: 'ObstacleDetectionScreen._sendImageToBackend',
          additionalData: {
            'status_code': response.statusCode,
            'response_body': responseBody,
          },
        );
        
        await _speak('Failed to connect to the server.');
      }
    } catch (e) {
      developer.log('Error sending to backend: $e');
      
      // Log exception
      LoggingService.logError(
        error: 'Obstacle detection exception: $e',
        context: 'ObstacleDetectionScreen._sendImageToBackend',
        additionalData: {
          'image_size': imageBytes.length,
        },
      );
      
      await _speak('Error communicating with the server.');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isCameraPermissionGranted) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Obstacle Detection'),
          centerTitle: true,
        ),
        body: const Center(child: Text('Waiting for camera permission...')),
      );
    }

    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Obstacle Detection'),
          centerTitle: true,
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Obstacle Detection'),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          CameraPreview(_cameraController!),
          // Overlay detected object labels/bubbles on camera preview
          Positioned.fill(
            child: CustomPaint(
              painter: BoundingBoxPainter(
                _detections,
                _cameraController!.value.previewSize!,
                Theme.of(context).colorScheme.error,
                Theme.of(context).textTheme.bodyLarge!,
              ),
            ),
          ),
          // Siri-style assistant orb overlay
          Positioned.fill(
            child: CustomPaint(
              painter: SiriAssistantPainter(
                progress: _waveController.value,
                labels: _detections.map((d) => d['class'] as String).toList(),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                  child: Card(
                    elevation: 10,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                    color: Colors.white.withOpacity(0.75),
                    shadowColor: Theme.of(context).colorScheme.primary.withOpacity(0.15),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 22.0, vertical: 16.0),
                      child: Text(
                        _detections.isEmpty
                            ? 'No obstacles detected'
                            : _generateVisualSummary(_detections),
                        style: Theme.of(context).textTheme.bodyLarge!.copyWith(
                          color: Theme.of(context).colorScheme.error,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _detectionTimer?.cancel();
    _cameraController?.dispose();
    _waveController.dispose();
    _tts.stop();
    super.dispose();
  }
}

class BoundingBoxPainter extends CustomPainter {
  final List<Map<String, dynamic>> detections;
  final Size previewSize;
  final Color boxColor;
  final TextStyle textStyle;

  BoundingBoxPainter(
    this.detections,
    this.previewSize,
    this.boxColor,
    this.textStyle,
  );

  @override
  void paint(Canvas canvas, Size size) {
    final textPainter = TextPainter(textDirection: TextDirection.ltr);
    const bubblePadding = 8.0;
    const offsetY = 10.0;

    for (var detection in detections) {
      final bbox = detection['bbox'];
      final xMin = (bbox['x_min'] / previewSize.width) * size.width;
      final yMin = (bbox['y_min'] / previewSize.height) * size.height;

      // Label text with distance information
      double distance = detection['distance_meters']?.toDouble() ?? 0.0;
      String distanceText = distance < 1.0 
          ? '${(distance * 100).round()}cm' 
          : '${distance.toStringAsFixed(1)}m';
      
      final label = '${detection['class']} - $distanceText (${(detection['confidence'] * 100).toStringAsFixed(1)}%)';
      textPainter.text = TextSpan(text: label, style: textStyle.copyWith(color: boxColor));
      textPainter.layout();

      // Bubble dimensions
      final bubbleWidth = textPainter.width + bubblePadding * 2;
      final bubbleHeight = textPainter.height + bubblePadding * 2;
      var bubbleX = xMin;
      var bubbleY = yMin - bubbleHeight - offsetY;
      if (bubbleY < 0) bubbleY = yMin + offsetY;

      // Draw bubble
      final bubbleRect = Rect.fromLTWH(bubbleX, bubbleY, bubbleWidth, bubbleHeight);
      final bubbleRRect = RRect.fromRectAndRadius(bubbleRect, Radius.circular(bubbleHeight / 2));
      final bubblePaint = Paint()..color = boxColor.withOpacity(0.2);
      final borderPaint = Paint()
        ..color = boxColor.withOpacity(0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5;
      canvas.drawRRect(bubbleRRect, bubblePaint);
      canvas.drawRRect(bubbleRRect, borderPaint);

      // Draw label
      textPainter.paint(canvas, Offset(bubbleX + bubblePadding, bubbleY + bubblePadding));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// Draws a Siri-like assistant orb with animated wave and detected object labels.
class SiriAssistantPainter extends CustomPainter {
  final double progress;
  final List<String> labels;
  SiriAssistantPainter({required this.progress, required this.labels});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height - 100);
    const orbRadius = 60.0;

    // Orb glowing background
    final orbBgPaint = Paint()
      ..shader = RadialGradient(
        colors: [Colors.white.withOpacity(0.2), Colors.transparent],
      ).createShader(Rect.fromCircle(center: center, radius: orbRadius));
    canvas.drawCircle(center, orbRadius, orbBgPaint);

    // Gradient ring
    final ringPaint = Paint()
      ..shader = SweepGradient(
        colors: [Color(0xFF4F00BC), Color(0xFF29ABE2), Color(0xFF4F00BC)],
        stops: [0.0, 0.5, 1.0],
        transform: GradientRotation(progress * 2 * pi),
      ).createShader(Rect.fromCircle(center: center, radius: orbRadius));
    ringPaint
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0;
    canvas.drawCircle(center, orbRadius, ringPaint);

    // Clip inner wave
    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: center, radius: orbRadius - 4)));
    final wavePaint = Paint()
      ..color = Color(0xFF29ABE2).withOpacity(0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    final path = Path();
    const waveAmp = 20.0;
    const waveLength = orbRadius * 1.8;
    final startX = center.dx - waveLength / 2;
    for (double x = 0; x <= waveLength; x++) {
      final t = x / waveLength;
      final y = center.dy + sin(t * 2 * pi + progress * 2 * pi) * waveAmp;
      final px = startX + x;
      if (x == 0) path.moveTo(px, y);
      else path.lineTo(px, y);
    }
    canvas.drawPath(path, wavePaint);
    canvas.restore();

    // Draw labels below orb
    final text = labels.isEmpty ? '' : labels.join(', ');
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 2,
      ellipsis: '...',
    )..layout(maxWidth: orbRadius * 2);
    tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy + orbRadius + 8));
  }

  @override
  bool shouldRepaint(covariant SiriAssistantPainter old) {
    return old.progress != progress || old.labels.join(',') != labels.join(',');
  }
}