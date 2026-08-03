import '../models/models.dart';

abstract final class SampleData {
  static const currentUser = CommunityMember(
    id: 'u0',
    name: 'فارس العتيبي',
    role: 'متعلم نشط',
    avatarLabel: 'ف',
    points: 1280,
  );

  static const members = <CommunityMember>[
    CommunityMember(
      id: 'u1',
      name: 'نورة السبيعي',
      role: 'معلّمة علوم',
      avatarLabel: 'ن',
      points: 3420,
    ),
    CommunityMember(
      id: 'u2',
      name: 'خالد المنصوري',
      role: 'طالب هندسة',
      avatarLabel: 'خ',
      points: 2180,
    ),
    CommunityMember(
      id: 'u3',
      name: 'سارة الحربي',
      role: 'مدرّبة تصميم',
      avatarLabel: 'س',
      points: 2890,
    ),
    CommunityMember(
      id: 'u4',
      name: 'أحمد القحطاني',
      role: 'مطور تطبيقات',
      avatarLabel: 'أ',
      points: 4100,
    ),
  ];

  static const courses = <Course>[
    Course(
      id: 'c1',
      title: 'أساسيات البرمجة بلغة Dart',
      subtitle: 'ابنِ تطبيقات تفاعلية من الصفر مع تمارين عملية أسبوعية.',
      category: 'تقنية',
      instructor: 'أحمد القحطاني',
      lessons: 18,
      durationHours: 12,
      learners: 1240,
      progress: 0.45,
      accent: 0xFF0F7A64,
    ),
    Course(
      id: 'c2',
      title: 'التفكير النقدي وحل المشكلات',
      subtitle: 'مهارات عقلية للتحليل واتخاذ القرار في المشاريع الجماعية.',
      category: 'مهارات',
      instructor: 'نورة السبيعي',
      lessons: 10,
      durationHours: 8,
      learners: 890,
      progress: 0.2,
      accent: 0xFF2F8F9D,
    ),
    Course(
      id: 'c3',
      title: 'تصميم تجربة التعلّم',
      subtitle: 'صمّم دروساً جذابة للمجتمعات التفاعلية والمنصات التعليمية.',
      category: 'تصميم',
      instructor: 'سارة الحربي',
      lessons: 14,
      durationHours: 10,
      learners: 670,
      progress: 0.0,
      accent: 0xFFE8A317,
    ),
    Course(
      id: 'c4',
      title: 'الرياضيات التطبيقية للمشاريع',
      subtitle: 'نماذج عملية تربط المفاهيم الرياضية بسيناريوهات واقعية.',
      category: 'علوم',
      instructor: 'خالد المنصوري',
      lessons: 16,
      durationHours: 14,
      learners: 1520,
      progress: 0.72,
      accent: 0xFFE05A45,
    ),
  ];

  static const lessons = <Lesson>[
    Lesson(id: 'l1', title: 'مرحباً بعالم Dart', minutes: 12, completed: true),
    Lesson(id: 'l2', title: 'المتغيرات والأنواع', minutes: 18, completed: true),
    Lesson(id: 'l3', title: 'الدوال وهياكل التحكم', minutes: 22, completed: true),
    Lesson(id: 'l4', title: 'الكائنات والمجموعات', minutes: 25, completed: false),
    Lesson(id: 'l5', title: 'مشروع تطبيقي صغير', minutes: 30, completed: false),
    Lesson(id: 'l6', title: 'اختبار ذاتي ومراجعة', minutes: 15, completed: false),
  ];

  static final posts = <FeedPost>[
    FeedPost(
      id: 'p1',
      author: members[0],
      content:
          'أطلقتُ تحدّياً أسبوعياً: شاركوا حل مسألة التفكير النقدي في مساحة النقاش، وسأراجع أفضل ثلاث إجابات يوم الخميس.',
      timeAgo: 'منذ ساعتين',
      likes: 48,
      comments: 12,
      tag: 'تحدّي',
    ),
    FeedPost(
      id: 'p2',
      author: members[3],
      content:
          'رفعتُ ملخص درس «أساسيات Dart» مع أمثلة تفاعلية. جرّبوا التمارين وأخبروني أين واجهتم صعوبة.',
      timeAgo: 'منذ 5 ساعات',
      likes: 76,
      comments: 21,
      tag: 'دورة',
    ),
    FeedPost(
      id: 'p3',
      author: members[2],
      content:
          'ورشة مباشرة غداً الساعة ٨ مساءً عن تصميم مسار تعلّم لمجتمعكم. سجّلوا من صفحة الدورات.',
      timeAgo: 'أمس',
      likes: 33,
      comments: 9,
      tag: 'ورشة',
    ),
    FeedPost(
      id: 'p4',
      author: members[1],
      content:
          'أنهيتُ مشروع الرياضيات التطبيقية! شكراً للمجتمع على الملاحظات. الملفات في قسم المناقشات.',
      timeAgo: 'أمس',
      likes: 91,
      comments: 17,
      tag: 'إنجاز',
    ),
  ];

  static final discussions = <DiscussionTopic>[
    DiscussionTopic(
      id: 'd1',
      title: 'كيف أنظّم جدول مراجعة أسبوعي فعّال؟',
      body:
          'أدرس ثلاث دورات حالياً وأشعر بالتشتت. ما أفضل طريقة لتقسيم الوقت بين الفيديوهات والتمارين؟',
      author: members[1],
      replies: 14,
      views: 210,
      category: 'تنظيم',
      timeAgo: 'منذ ساعة',
      answered: true,
    ),
    DiscussionTopic(
      id: 'd2',
      title: 'خطأ في تمرين المجموعات في درس Dart',
      body:
          'عند استخدام Map مع مفاتيح مكررة تظهر نتيجة غير متوقعة. هل يمكن توضيح السلوك المتوقع؟',
      author: currentUser,
      replies: 6,
      views: 98,
      category: 'تقنية',
      timeAgo: 'منذ 3 ساعات',
    ),
    DiscussionTopic(
      id: 'd3',
      title: 'اقتراح مشروع جماعي لتصميم تجربة تعلّم',
      body:
          'أبحث عن فريق من ٣ أشخاص لبناء نموذج مصغّر لمنصة صفوف تفاعلية. من يرغب بالمشاركة؟',
      author: members[2],
      replies: 11,
      views: 156,
      category: 'مشاريع',
      timeAgo: 'منذ يوم',
      answered: false,
    ),
    DiscussionTopic(
      id: 'd4',
      title: 'مصادر عربية إضافية للتفكير النقدي',
      body:
          'هل لديكم كتب أو حلقات بودكاست بالعربية تكمل محتوى الدورة؟ شاركوها هنا.',
      author: members[0],
      replies: 8,
      views: 134,
      category: 'موارد',
      timeAgo: 'منذ يومين',
      answered: true,
    ),
  ];

  static const categories = <String>[
    'الكل',
    'تقنية',
    'مهارات',
    'تصميم',
    'علوم',
  ];

  static const discussionFilters = <String>[
    'الكل',
    'تقنية',
    'تنظيم',
    'مشاريع',
    'موارد',
  ];
}
