class CommunityMember {
  const CommunityMember({
    required this.id,
    required this.name,
    required this.role,
    required this.avatarLabel,
    this.points = 0,
  });

  final String id;
  final String name;
  final String role;
  final String avatarLabel;
  final int points;
}

class Course {
  const Course({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.category,
    required this.instructor,
    required this.lessons,
    required this.durationHours,
    required this.learners,
    required this.progress,
    required this.accent,
  });

  final String id;
  final String title;
  final String subtitle;
  final String category;
  final String instructor;
  final int lessons;
  final int durationHours;
  final int learners;
  final double progress;
  final int accent;
}

class Lesson {
  const Lesson({
    required this.id,
    required this.title,
    required this.minutes,
    required this.completed,
  });

  final String id;
  final String title;
  final int minutes;
  final bool completed;
}

class FeedPost {
  const FeedPost({
    required this.id,
    required this.author,
    required this.content,
    required this.timeAgo,
    required this.likes,
    required this.comments,
    required this.tag,
  });

  final String id;
  final CommunityMember author;
  final String content;
  final String timeAgo;
  final int likes;
  final int comments;
  final String tag;
}

class DiscussionTopic {
  const DiscussionTopic({
    required this.id,
    required this.title,
    required this.body,
    required this.author,
    required this.replies,
    required this.views,
    required this.category,
    required this.timeAgo,
    this.answered = false,
  });

  final String id;
  final String title;
  final String body;
  final CommunityMember author;
  final int replies;
  final int views;
  final String category;
  final String timeAgo;
  final bool answered;
}
