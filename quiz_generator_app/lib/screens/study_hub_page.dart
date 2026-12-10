import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:quiz_generator_app/Provider/theme_provider.dart';
import 'package:quiz_generator_app/Widgets/responsive_container.dart';

import '../model/quiz_model.dart';
import '../services/api_service.dart';
import '../services/pdf_downloader.dart';
import 'quiz_page.dart';

class StudyHubPage extends StatefulWidget {
  final ProcessVideoResult result;
  const StudyHubPage({super.key, required this.result});

  @override
  State<StudyHubPage> createState() => _StudyHubPageState();
}

class _StudyHubPageState extends State<StudyHubPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final TextEditingController _doubtController = TextEditingController();
  final List<_ChatMessage> _messages = [];
  bool _isAskingDoubt = false;
  bool _isDownloadingPdf = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _doubtController.dispose();
    super.dispose();
  }

  Future<void> _downloadPdf() async {
    if (_isDownloadingPdf) return;
    setState(() => _isDownloadingPdf = true);

    try {
      final bytes = await ApiService.downloadSummaryPdf(widget.result.videoId);
      final statusMsg = await savePdfBytes(
        bytes,
        'tubeiq_${widget.result.videoId}_summary.pdf',
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.green,
          content: Text(
            '$statusMsg (${(bytes.length / 1024).toStringAsFixed(1)} KB)',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.red,
          content: Text('PDF download failed: $e'),
        ),
      );
    } finally {
      if (mounted) setState(() => _isDownloadingPdf = false);
    }
  }

  Future<void> _sendDoubt() async {
    final question = _doubtController.text.trim();
    if (question.isEmpty || _isAskingDoubt) return;

    _doubtController.clear();
    setState(() {
      _messages.add(_ChatMessage(isUser: true, text: question));
      _isAskingDoubt = true;
    });

    try {
      final response = await ApiService.askDoubt(
        videoId: widget.result.videoId,
        question: question,
      );
      if (!mounted) return;
      setState(() {
        _messages.add(
          _ChatMessage(
            isUser: false,
            text: response.answer,
            sources: response.sources,
          ),
        );
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _messages.add(
          _ChatMessage(
            isUser: false,
            text: 'Error: $e',
          ),
        );
      });
    } finally {
      if (mounted) setState(() => _isAskingDoubt = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDarkMode;
    final bgColor = isDark ? const Color(0xff000000) : const Color(0xfff8f9fc);
    final cardColor = isDark ? const Color(0xff141414) : Colors.white;
    final textColor = isDark ? Colors.white : Colors.black87;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        iconTheme: IconThemeData(color: textColor),
        title: Text(
          widget.result.summary.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: textColor, fontWeight: FontWeight.w600),
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.purple,
          unselectedLabelColor: Colors.grey,
          indicatorColor: Colors.purple,
          tabs: const [
            Tab(icon: Icon(Icons.summarize_outlined), text: 'Summary'),
            Tab(icon: Icon(Icons.quiz_outlined), text: 'Quiz'),
            Tab(icon: Icon(Icons.chat_bubble_outline), text: 'Doubt AI'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          ResponsiveContainer(
            maxWidth: 920,
            child: _buildSummaryTab(cardColor, textColor),
          ),
          ResponsiveContainer(
            maxWidth: 680,
            child: _buildQuizTab(cardColor, textColor),
          ),
          ResponsiveContainer(
            maxWidth: 860,
            child: _buildDoubtTab(cardColor, textColor),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryTab(Color cardColor, Color textColor) {
    final summary = widget.result.summary;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Chip(
              label: Text(
                widget.result.cached ? 'Cached' : 'Freshly Generated',
                style: const TextStyle(fontSize: 12),
              ),
              backgroundColor: Colors.purple.withValues(alpha: 0.12),
            ),
            const Spacer(),
            ElevatedButton.icon(
              onPressed: _isDownloadingPdf ? null : _downloadPdf,
              icon: _isDownloadingPdf
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.picture_as_pdf),
              label: const Text('Download PDF'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.purple,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _SectionCard(
          cardColor: cardColor,
          title: 'Overview',
          child: Text(
            summary.overview,
            style: TextStyle(color: textColor, height: 1.5),
          ),
        ),
        const SizedBox(height: 12),
        _SectionCard(
          cardColor: cardColor,
          title: 'Key Takeaways',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: summary.keyTakeaways
                .map(
                  (point) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      '• $point',
                      style: TextStyle(color: textColor, height: 1.4),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        const SizedBox(height: 12),
        ...summary.sections.map(
          (section) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _SectionCard(
              cardColor: cardColor,
              title: section.heading,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: section.points
                    .map(
                      (pt) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          '• $pt',
                          style: TextStyle(color: textColor, height: 1.4),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuizTab(Color cardColor, Color textColor) {
    final count = widget.result.quiz.length;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.quiz, size: 56, color: Colors.purple),
              const SizedBox(height: 16),
              Text(
                '$count Multiple-Choice Questions Ready',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: textColor,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Test your understanding of "${widget.result.summary.title}".',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade600),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: count == 0
                      ? null
                      : () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  QuizPage(questions: widget.result.quiz),
                            ),
                          );
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.purple,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('Start Quiz'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDoubtTab(Color cardColor, Color textColor) {
    return Column(
      children: [
        Expanded(
          child: _messages.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Ask any doubt about this video. Answers are grounded in the video transcript using RAG.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _messages.length,
                  itemBuilder: (context, index) {
                    final msg = _messages[index];
                    return Align(
                      alignment: msg.isUser
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(12),
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.sizeOf(context).width > 700
                              ? 560
                              : MediaQuery.sizeOf(context).width * 0.8,
                        ),
                        decoration: BoxDecoration(
                          color: msg.isUser
                              ? Colors.purple
                              : cardColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              msg.text,
                              style: TextStyle(
                                color: msg.isUser ? Colors.white : textColor,
                                height: 1.4,
                              ),
                            ),
                            if (msg.sources.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                'Grounded in ${msg.sources.length} transcript excerpts',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey.shade500,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        if (_isAskingDoubt)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: LinearProgressIndicator(color: Colors.purple),
          ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _doubtController,
                    style: TextStyle(color: textColor),
                    decoration: InputDecoration(
                      hintText: 'Ask a doubt about this video...',
                      filled: true,
                      fillColor: cardColor,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                    onSubmitted: (_) => _sendDoubt(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _isAskingDoubt ? null : _sendDoubt,
                  style: IconButton.styleFrom(backgroundColor: Colors.purple),
                  icon: const Icon(Icons.send, color: Colors.white),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  final Color cardColor;
  final String title;
  final Widget child;

  const _SectionCard({
    required this.cardColor,
    required this.title,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.purple,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}

class _ChatMessage {
  final bool isUser;
  final String text;
  final List<String> sources;

  _ChatMessage({
    required this.isUser,
    required this.text,
    this.sources = const [],
  });
}
