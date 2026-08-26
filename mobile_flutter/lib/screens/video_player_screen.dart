import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_flutter/models/course_model.dart';
import 'package:mobile_flutter/providers/app_state.dart';
import 'package:mobile_flutter/main.dart'; // For colors
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:chewie/chewie.dart';

class VideoPlayerScreen extends StatefulWidget {
  final VideoItem video;
  final CourseModule? module;

  const VideoPlayerScreen({
    Key? key,
    required this.video,
    this.module,
  }) : super(key: key);

  @override
  _VideoPlayerScreenState createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  VideoPlayerController? _cloudflareController;
  ChewieController? _chewieController;

  @override
  void initState() {
    super.initState();
    if (widget.video.isAccessible) {
      _initializePlayer();
    }
  }

  void _initializePlayer() {
    String finalUrl = widget.video.url;
    // If the URL is just a 32-character Cloudflare video ID (or doesn't start with http), construct the HLS manifest URL
    if (!finalUrl.startsWith('http')) {
      finalUrl = 'https://videodelivery.net/$finalUrl/manifest/video.m3u8';
    }
    
    _cloudflareController = VideoPlayerController.networkUrl(Uri.parse(finalUrl))
      ..initialize().then((_) {
        _chewieController = ChewieController(
          videoPlayerController: _cloudflareController!,
          autoPlay: true,
          looping: false,
          aspectRatio: _cloudflareController!.value.aspectRatio,
          materialProgressColors: ChewieProgressColors(
            playedColor: appPrimary,
            handleColor: appPrimary,
            backgroundColor: Colors.grey,
            bufferedColor: Colors.white,
          ),
        );
        setState(() {});
      });
    _cloudflareController!.addListener(_onCloudflareListener);
  }

  void _onCloudflareListener() {
    if (widget.video.id != null && _cloudflareController!.value.isInitialized) {
      final progress = _cloudflareController!.value.position.inMilliseconds / _cloudflareController!.value.duration.inMilliseconds;
      Provider.of<AppState>(context, listen: false).updateVideoProgress(widget.video.id, progress);
    }
  }

  Future<void> _launchUpgradeWebPortal() async {
    final storage = const FlutterSecureStorage();
    final token = await storage.read(key: 'jwt_token') ?? '';
    final String programId = widget.module?.id ?? 'default'; // In a real app we'd pass programId down, using module ID or fixed for demo
    // Use the backend URL you configure. If local use 10.0.2.2. If remote, use the actual URL.
    final String baseUrl = kIsWeb ? 'http://127.0.0.1:3000' : 'http://10.0.2.2:3000'; // Assuming backend runs on 3000
    // Actually, in the rest of the app, backend baseUrl is usually the same. Let's use the actual store for now, or demo.
    final Uri url = Uri.parse('https://themarketablestore.com/api/demo/checkout/$programId?token=$token');
    
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      throw Exception('Could not launch $url');
    }
  }

  @override
  void dispose() {
    _cloudflareController?.dispose();
    _chewieController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appBackground,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
              color: Colors.black45,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
          ),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Video Player Section
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.black,
                      boxShadow: [
                        BoxShadow(
                          color: appPrimary.withOpacity(0.1),
                          blurRadius: 30,
                          spreadRadius: -5,
                        ),
                      ],
                    ),
                    child: SafeArea(
                      bottom: false,
                      child: !widget.video.isAccessible 
                              ? SizedBox(
                                  height: 250,
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.lock_outline, size: 48, color: Colors.white70),
                                      const SizedBox(height: 16),
                                      const Text('Premium Content', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                                      const SizedBox(height: 8),
                                      const Text('Upgrade to watch this video', style: TextStyle(color: Colors.white70, fontSize: 14)),
                                      const SizedBox(height: 16),
                                      ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: appPrimary,
                                          foregroundColor: Colors.white,
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                        ),
                                        onPressed: _launchUpgradeWebPortal,
                                        child: const Text('Upgrade Now'),
                                      )
                                    ],
                                  ),
                                )
                              : (_cloudflareController?.value.isInitialized == true && _chewieController != null)
                                  ? AspectRatio(
                                      aspectRatio: _cloudflareController!.value.aspectRatio,
                                      child: Chewie(controller: _chewieController!),
                                    )
                                  : const SizedBox(
                                      height: 250, 
                                      child: Center(
                                        child: CircularProgressIndicator(color: appPrimary),
                                      ),
                                    ),
                    ),
                  ),
                  
                  // Metadata Section
                  Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: appPrimary.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: appPrimary.withOpacity(0.3)),
                              ),
                              child: const Text(
                                'Module Video',
                                style: TextStyle(
                                  color: appPrimary, 
                                  fontSize: 12, 
                                  fontWeight: FontWeight.bold, 
                                  letterSpacing: 1.1,
                                ),
                              ),
                            ),
                            Icon(Icons.more_horiz, color: appText.withOpacity(0.7)),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Text(
                          widget.video.title,
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                            color: appText,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          widget.module?.description ?? 'Learn the fundamentals of market movements, chart reading, and how to spot lucrative setups in real-time.',
                          style: TextStyle(
                            fontSize: 14,
                            color: appText.withOpacity(0.8),
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 32),
                        
                        // Actions
                        Row(
                          children: [
                            Expanded(
                              child: _buildPremiumActionButton(
                                Icons.note_add_rounded, 
                                'Notes', 
                                () => context.push('/notes', extra: widget.video.id),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildPremiumActionButton(
                                Icons.bookmark_add_rounded, 
                                'Bookmark', 
                                () async {
                                  final timestamp = await context.push('/bookmarks', extra: widget.video.id);
                                  if (timestamp != null && timestamp is String) {
                                    debugPrint('Jump to $timestamp');
                                  }
                                },
                              ),
                            ),

                          ],
                        ),
                        
                        const SizedBox(height: 40),
                        
                        // Instructor Section
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: appSurface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.grey[300]!),
                          ),
                          child: Row(
                            children: [
                              const CircleAvatar(
                                radius: 24,
                                backgroundColor: appBackground,
                                child: Icon(Icons.person, color: appPrimary),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Instructor', style: TextStyle(color: appText.withOpacity(0.7), fontSize: 12)),
                                    const SizedBox(height: 4),
                                    const Text('Instructor', style: TextStyle(color: appText, fontSize: 16, fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              ),
                              Icon(Icons.arrow_forward_ios_rounded, color: Colors.grey[600], size: 16),
                            ],
                          ),
                        ),
                        const SizedBox(height: 40),
                        
                        if (widget.module != null && widget.module!.videos.length > 1) ...[
                          const Text('Other Videos in this Module', style: TextStyle(color: appText, fontSize: 18, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 16),
                          ...widget.module!.videos.map((v) {
                            final isCurrent = v.id == widget.video.id;
                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              child: ListTile(
                                tileColor: isCurrent ? appPrimary.withOpacity(0.05) : appSurface,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  side: BorderSide(color: isCurrent ? appPrimary.withOpacity(0.2) : Colors.grey[300]!)
                                ),
                                leading: Icon(Icons.play_circle_fill, color: isCurrent ? appPrimary : Colors.grey[700]),
                                title: Text(v.title, style: TextStyle(color: isCurrent ? appPrimary : appText, fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal)),
                                trailing: isCurrent ? const Text('Playing', style: TextStyle(color: appPrimary, fontSize: 12, fontWeight: FontWeight.bold)) : null,
                                onTap: isCurrent ? null : () {
                                  context.pushReplacement('/video', extra: {'video': v, 'module': widget.module});
                                },
                              ),
                            );
                          }).toList(),
                          const SizedBox(height: 40),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildPremiumActionButton(IconData icon, String label, VoidCallback onTap, {bool isPrimary = false}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: isPrimary ? appPrimary : appSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isPrimary ? Colors.transparent : Colors.grey[800]!),
          boxShadow: isPrimary 
              ? [BoxShadow(color: appPrimary.withOpacity(0.3), blurRadius: 12, spreadRadius: -4)] 
              : [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 4, spreadRadius: 1)],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: isPrimary ? appBackground : appPrimary),
            const SizedBox(height: 8),
            Text(
              label, 
              style: TextStyle(
                color: isPrimary ? appBackground : Colors.white, 
                fontSize: 12, 
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
