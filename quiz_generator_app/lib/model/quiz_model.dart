class AutoGenerate {
  AutoGenerate({required this.quiz});
  late final List<Quiz> quiz;

  AutoGenerate.fromJson(Map<String, dynamic> json) {
    quiz = List.from(json['quiz']).map((e) => Quiz.fromJson(e)).toList();
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['quiz'] = quiz.map((e) => e.toJson()).toList();
    return data;
  }
}

class Quiz {
  Quiz({
    required this.question,
    required this.options,
    required this.correctIndex,
    this.explanation,
  });
  late final String question;
  late final List<String> options;
  late final int correctIndex;
  String? explanation;

  Quiz.fromJson(Map<String, dynamic> json) {
    question = json['question'] ?? '';
    options = List.castFrom<dynamic, String>(json['options'] ?? []);
    correctIndex = json['correctIndex'] ?? 0;
    explanation = json['explanation'];
  }

  Map<String, dynamic> toJson() {
    final data = <String, dynamic>{};
    data['question'] = question;
    data['options'] = options;
    data['correctIndex'] = correctIndex;
    if (explanation != null) {
      data['explanation'] = explanation;
    }
    return data;
  }
}

class SummarySection {
  final String heading;
  final List<String> points;

  SummarySection({required this.heading, required this.points});

  factory SummarySection.fromJson(Map<String, dynamic> json) {
    return SummarySection(
      heading: json['heading'] ?? '',
      points: List.castFrom<dynamic, String>(json['points'] ?? []),
    );
  }
}

class VideoSummary {
  final String title;
  final String overview;
  final List<String> keyTakeaways;
  final List<SummarySection> sections;

  VideoSummary({
    required this.title,
    required this.overview,
    required this.keyTakeaways,
    required this.sections,
  });

  factory VideoSummary.fromJson(Map<String, dynamic> json) {
    return VideoSummary(
      title: json['title'] ?? 'Video Summary',
      overview: json['overview'] ?? '',
      keyTakeaways: List.castFrom<dynamic, String>(json['key_takeaways'] ?? []),
      sections: (json['sections'] as List<dynamic>? ?? [])
          .map((e) => SummarySection.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class ProcessVideoResult {
  final String videoId;
  final bool cached;
  final VideoSummary summary;
  final List<Quiz> quiz;

  ProcessVideoResult({
    required this.videoId,
    required this.cached,
    required this.summary,
    required this.quiz,
  });

  factory ProcessVideoResult.fromJson(Map<String, dynamic> json) {
    return ProcessVideoResult(
      videoId: json['video_id'] ?? '',
      cached: json['cached'] ?? false,
      summary: VideoSummary.fromJson(
        (json['summary'] as Map<String, dynamic>?) ?? {},
      ),
      quiz: (json['quiz'] as List<dynamic>? ?? [])
          .map((e) => Quiz.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class DoubtAnswer {
  final String videoId;
  final String question;
  final String answer;
  final List<String> sources;

  DoubtAnswer({
    required this.videoId,
    required this.question,
    required this.answer,
    required this.sources,
  });

  factory DoubtAnswer.fromJson(Map<String, dynamic> json) {
    return DoubtAnswer(
      videoId: json['video_id'] ?? '',
      question: json['question'] ?? '',
      answer: json['answer'] ?? '',
      sources: List.castFrom<dynamic, String>(json['sources'] ?? []),
    );
  }
}
