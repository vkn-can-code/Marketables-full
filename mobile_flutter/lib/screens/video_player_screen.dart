import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';
import 'package:mobile_flutter/models/course_model.dart';
import 'package:mobile_flutter/providers/app_state.dart';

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
  YoutubePlayerController? _youtubeController;
  bool _showPremiumLock = false;
  int _freeVideosConsumed = 0;

  @override
  void initState() {
    super.initState();
    _initializePlayer();
  }

  void _initializePlayer() {
    if (widget.video.type == VideoType.youtube) {
      _youtubeController = YoutubePlayerController(
        params: const YoutubePlayerParams(
          showControls: true,
          mute: false,
          showFullscreenButton: true,
          loop: false,
        ),
      );
      
      // If it's a full URL, try to extract the ID, otherwise assume it's already an ID
      String videoId = widget.video.url;
      if (videoId.contains('http')) {
         videoId = YoutubePlayerController.convertUrlToId(videoId) ?? videoId;
      }
      
      _youtubeController!.loadVideoById(videoId: videoId);
      
      _youtubeController!.listen((event) async {
        _checkPremiumLock();
        if (widget.video.id != null) {
          final position = await _youtubeController!.currentTime;
          final duration = await _youtubeController!.duration;
          if (!mounted) return;
          if (duration > 0) {
            Provider.of<AppState>(context, listen: false).updateVideoProgress(widget.video.id, position / duration);
          }
        }
      });
    } else {
      _cloudflareController = VideoPlayerController.networkUrl(Uri.parse(widget.video.url))
        ..initialize().then((_) {
          setState(() {});
          _cloudflareController!.play();
        });
      _cloudflareController!.addListener(_onCloudflareListener);
    }
  }

  void _onCloudflareListener() {
    _checkPremiumLock();
    if (widget.video.id != null && _cloudflareController!.value.isInitialized) {
      final progress = _cloudflareController!.value.position.inMilliseconds / _cloudflareController!.value.duration.inMilliseconds;
      Provider.of<AppState>(context, listen: false).updateVideoProgress(widget.video.id, progress);
    }
  }

  void _checkPremiumLock() {
    if (!widget.video.isFree && _freeVideosConsumed >= 3) {
      if (!_showPremiumLock) {
        setState(() {
          _showPremiumLock = true;
          _cloudflareController?.pause();
          _youtubeController?.pauseVideo();
        });
      }
    }
  }

  Future<void> _launchUpgradeWebPortal() async {
    final String userId = 'guest'; // Placeholder for actual user id
    final Uri url = Uri.parse('http://10.0.2.2:5173/checkout/$userId');
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      throw Exception('Could not launch $url');
    }
  }

  @override
  void dispose() {
    if (!_showPremiumLock) {
      _cloudflareController?.dispose();
      _youtubeController?.close();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B132B), // appDarkBlue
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
      body: _showPremiumLock 
          ? _buildUpgradeOverlay()
          : SingleChildScrollView(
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
                          color: const Color(0xFFE2F835).withOpacity(0.1),
                          blurRadius: 30,
                          spreadRadius: -5,
                        ),
                      ],
                    ),
                    child: SafeArea(
                      bottom: false,
                      child: widget.video.type == VideoType.youtube
                          ? YoutubePlayer(
                              controller: _youtubeController!,
                              aspectRatio: 16 / 9,
                            )
                          : _cloudflareController?.value.isInitialized == true
                              ? AspectRatio(
                                  aspectRatio: _cloudflareController!.value.aspectRatio,
                                  child: VideoPlayer(_cloudflareController!),
                                )
                              : const SizedBox(
                                  height: 250, 
                                  child: Center(
                                    child: CircularProgressIndicator(color: Color(0xFFE2F835)),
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
                                color: const Color(0xFFE2F835).withOpacity(0.1),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: const Color(0xFFE2F835).withOpacity(0.3)),
                              ),
                              child: const Text(
                                'Module Video',
                                style: TextStyle(
                                  color: Color(0xFFE2F835), 
                                  fontSize: 12, 
                                  fontWeight: FontWeight.bold, 
                                  letterSpacing: 1.1,
                                ),
                              ),
                            ),
                            const Icon(Icons.more_horiz, color: Colors.white54),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Text(
                          widget.video.title,
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          widget.module?.description ?? 'Learn the fundamentals of market movements, chart reading, and how to spot lucrative setups in real-time.',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.white60,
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
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildPremiumActionButton(
                                Icons.quiz_rounded, 
                                'Take Quiz', 
                                () => context.push('/quiz', extra: 'module_1'), 
                                isPrimary: true,
                              ),
                            ),
                          ],
                        ),
                        
                        const SizedBox(height: 40),
                        
                        // Instructor Section
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Colors.white.withOpacity(0.05), Colors.white.withOpacity(0.02)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.white.withOpacity(0.05)),
                          ),
                          child: Row(
                            children: [
                              const CircleAvatar(
                                radius: 24,
                                backgroundColor: Color(0xFF131B36),
                                child: Icon(Icons.person, color: Color(0xFFE2F835)),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: const [
                                    Text('Instructor', style: TextStyle(color: Colors.white54, fontSize: 12)),
                                    SizedBox(height: 4),
                                    Text('Faculty Member', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              ),
                              const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white24, size: 16),
                            ],
                          ),
                        ),
                        const SizedBox(height: 40),
                        
                        if (widget.module != null && widget.module!.videos.length > 1) ...[
                          const Text('Other Videos in this Module', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 16),
                          ...widget.module!.videos.map((v) {
                            final isCurrent = v.id == widget.video.id;
                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              child: ListTile(
                                tileColor: isCurrent ? Colors.white.withOpacity(0.1) : Colors.white.withOpacity(0.02),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                leading: Icon(Icons.play_circle_fill, color: isCurrent ? const Color(0xFFE2F835) : Colors.white54),
                                title: Text(v.title, style: TextStyle(color: isCurrent ? Colors.white : Colors.white70, fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal)),
                                trailing: isCurrent ? const Text('Playing', style: TextStyle(color: Color(0xFFE2F835), fontSize: 12)) : null,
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
          color: isPrimary ? const Color(0xFFE2F835) : Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isPrimary ? Colors.transparent : Colors.white.withOpacity(0.1)),
          boxShadow: isPrimary 
              ? [BoxShadow(color: const Color(0xFFE2F835).withOpacity(0.3), blurRadius: 12, spreadRadius: -4)] 
              : [],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: isPrimary ? const Color(0xFF0B132B) : Colors.white),
            const SizedBox(height: 8),
            Text(
              label, 
              style: TextStyle(
                color: isPrimary ? const Color(0xFF0B132B) : Colors.white, 
                fontSize: 12, 
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUpgradeOverlay() {
    return Container(
      padding: EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.lock, size: 64, color: Color(0xFFE2F835)),
          SizedBox(height: 16),
          Text(
            'Premium Content',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
          ),
          SizedBox(height: 8),
          Text(
            'You have consumed your 3 free videos. Upgrade to Premium to unlock the rest of the course.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70),
          ),
          SizedBox(height: 32),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Color(0xFFE2F835),
              foregroundColor: Color(0xFF0B132B),
              padding: EdgeInsets.symmetric(horizontal: 48, vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30))
            ),
            onPressed: _launchUpgradeWebPortal,
            child: Text('Upgrade Now', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          )
        ],
      ),
    );
  }
}
