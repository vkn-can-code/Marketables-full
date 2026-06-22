enum VideoType {
  cloudflare,
  youtube,
}

class VideoItem {
  final String id;
  final String title;
  final String url; // Cloudflare URL or YouTube ID/URL
  final VideoType type;
  final bool isFree;
  final int durationSeconds;
  final bool hasQuiz;

  VideoItem({
    required this.id,
    required this.title,
    required this.url,
    this.type = VideoType.cloudflare,
    required this.isFree,
    required this.durationSeconds,
    this.hasQuiz = false,
  });
}

class CourseModule {
  final String id;
  final String title;
  final String description;
  final List<VideoItem> videos;
  final List<CourseModule> children;

  CourseModule({
    required this.id,
    required this.title,
    required this.description,
    required this.videos,
    this.children = const [],
  });
}

class Course {
  final String id;
  final String title;
  final List<CourseModule> modules;

  Course({
    required this.id,
    required this.title,
    required this.modules,
  });
}
