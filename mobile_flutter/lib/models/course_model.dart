enum VideoType {
  cloudflare,
}

class VideoItem {
  final String id;
  final String title;
  final String url; // Cloudflare URL or YouTube ID/URL
  final VideoType type;
  final bool isFree;
  final bool isAccessible;
  final int durationSeconds;

  VideoItem({
    required this.id,
    required this.title,
    required this.url,
    this.type = VideoType.cloudflare,
    required this.isFree,
    this.isAccessible = false,
    required this.durationSeconds,
  });
}

class CourseModule {
  final String id;
  final String title;
  final String description;
  final List<VideoItem> videos;
  final List<CourseModule> children;
  final bool isCompleted;

  CourseModule({
    required this.id,
    required this.title,
    required this.description,
    required this.videos,
    this.children = const [],
    this.isCompleted = false,
  });
}

class Program {
  final String id;
  final String title; // e.g., "August 2025 Learning Program"
  final String monthName; // e.g., "August"
  final int year;
  final bool isLocked;
  final int progressPercentage;
  final int totalVideos;
  final int completedVideos;
  final String thumbnailUrl;
  
  // Loaded separately when expanded
  List<CourseModule>? modules;

  Program({
    required this.id,
    required this.title,
    required this.monthName,
    required this.year,
    required this.isLocked,
    this.progressPercentage = 0,
    this.totalVideos = 0,
    this.completedVideos = 0,
    this.thumbnailUrl = '',
    this.modules,
  });
}

// Deprecated Course class, keeping for backwards compatibility until fully replaced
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
