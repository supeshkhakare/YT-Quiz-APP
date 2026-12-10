import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:quiz_generator_app/Provider/theme_provider.dart';
import 'package:quiz_generator_app/Widgets/custom_drawer.dart';
import 'package:quiz_generator_app/screens/loading.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with TickerProviderStateMixin {
  final TextEditingController _linkController = TextEditingController();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  late final AnimationController _auroraController;
  late final AnimationController _entranceController;
  late final AnimationController _borderGlowController;
  bool _isAnalyzeHovered = false;

  static const List<({String label, String url})> _sampleVideos = [
    (
      label: 'Try: Neural Networks',
      url: 'https://www.youtube.com/watch?v=aircAruvnKk',
    ),
    (
      label: 'Try: System Design',
      url: 'https://www.youtube.com/watch?v=i53Gi_K3o7I',
    ),
    (
      label: 'Try: Transformer Architecture',
      url: 'https://www.youtube.com/watch?v=wjZofJX0v4M',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _auroraController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 16),
    )..repeat();

    _borderGlowController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    )..forward();
  }

  @override
  void dispose() {
    _linkController.dispose();
    _auroraController.dispose();
    _borderGlowController.dispose();
    _entranceController.dispose();
    super.dispose();
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (text.isNotEmpty) {
      setState(() {
        _linkController.text = text;
        _linkController.selection = TextSelection.fromPosition(
          TextPosition(offset: text.length),
        );
      });
    }
  }

  void _analyzeVideo() {
    final link = _linkController.text.trim();
    if (link.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: Color(0xFFEF4444),
          content: Text('Please paste a YouTube video link first.'),
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LoadingScreen(youtubeLink: link),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final isDark = themeProvider.isDarkMode;
    final size = MediaQuery.sizeOf(context);
    final isDesktop = size.width >= 760;

    final bgColor = isDark ? const Color(0xFF070B14) : const Color(0xFFF3F6FC);
    final primaryText = isDark ? Colors.white : const Color(0xFF0F172A);
    final secondaryText =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: bgColor,
      drawer: CustomDrawer(),
      body: Stack(
        children: [
          // Animated ambient aurora blobs
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _auroraController,
              builder: (context, _) {
                final t = _auroraController.value;
                return CustomPaint(
                  painter: _AuroraPainter(progress: t, isDark: isDark),
                );
              },
            ),
          ),

          // Main scrollable responsive content
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: isDesktop ? 32 : 18,
                    vertical: 16,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - 32,
                    ),
                    child: IntrinsicHeight(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 980),
                          child: Column(
                            children: [
                              _buildTopNav(
                                isDark: isDark,
                                primaryText: primaryText,
                              ),
                              const Spacer(flex: 2),
                              _StaggeredFadeSlide(
                                animation: _entranceController,
                                start: 0.0,
                                end: 0.45,
                                child: _buildHeroSection(
                                  isDark: isDark,
                                  isDesktop: isDesktop,
                                  primaryText: primaryText,
                                  secondaryText: secondaryText,
                                ),
                              ),
                              SizedBox(height: isDesktop ? 30 : 24),
                              _StaggeredFadeSlide(
                                animation: _entranceController,
                                start: 0.15,
                                end: 0.65,
                                child: _buildSearchBar(
                                  isDark: isDark,
                                  isDesktop: isDesktop,
                                  primaryText: primaryText,
                                  secondaryText: secondaryText,
                                ),
                              ),
                              const SizedBox(height: 14),
                              _StaggeredFadeSlide(
                                animation: _entranceController,
                                start: 0.25,
                                end: 0.75,
                                child: _buildSampleChips(
                                  isDark: isDark,
                                  isDesktop: isDesktop,
                                  secondaryText: secondaryText,
                                ),
                              ),
                              SizedBox(height: isDesktop ? 40 : 28),
                              _StaggeredFadeSlide(
                                animation: _entranceController,
                                start: 0.35,
                                end: 1.0,
                                child: _buildBentoCards(
                                  isDark: isDark,
                                  isDesktop: isDesktop,
                                  primaryText: primaryText,
                                  secondaryText: secondaryText,
                                ),
                              ),
                              const Spacer(flex: 3),
                              Padding(
                                padding: const EdgeInsets.only(top: 24, bottom: 8),
                                child: Text(
                                  'Built for instant YouTube learning',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 12,
                                    color: secondaryText.withValues(alpha: 0.7),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopNav({
    required bool isDark,
    required Color primaryText,
  }) {
    final pillBg = isDark
        ? Colors.white.withValues(alpha: 0.07)
        : Colors.white.withValues(alpha: 0.85);
    final pillBorder = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : Colors.black.withValues(alpha: 0.08);

    return Row(
      children: [
        // Brand Logo
        Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(11),
                gradient: const LinearGradient(
                  colors: [Color(0xFF6366F1), Color(0xFF9333EA)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF8B5CF6).withValues(alpha: 0.45),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(Icons.bolt_rounded, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 10),
            Text(
              'TubeIQ',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: primaryText,
                letterSpacing: -0.4,
              ),
            ),
          ],
        ),
        const Spacer(),
        // History / Menu pill
        _GlassIconPill(
          background: pillBg,
          borderColor: pillBorder,
          tooltip: 'Menu & History',
          onTap: () => _scaffoldKey.currentState?.openDrawer(),
          child: Icon(
            Icons.history_rounded,
            size: 18,
            color: isDark ? Colors.white70 : Colors.black87,
          ),
        ),
        const SizedBox(width: 8),
        // Profile Avatar pill
        GestureDetector(
          onTap: () => _scaffoldKey.currentState?.openDrawer(),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [Color(0xFF6366F1), Color(0xFFEC4899)],
              ),
              border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
            ),
            alignment: Alignment.center,
            child: Text(
              'IQ',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeroSection({
    required bool isDark,
    required bool isDesktop,
    required Color primaryText,
    required Color secondaryText,
  }) {
    return Column(
      children: [
        // Studio pill badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: isDark
                ? const Color(0xFF1E1B4B).withValues(alpha: 0.75)
                : const Color(0xFFE0E7FF),
            border: Border.all(
              color: const Color(0xFF6366F1).withValues(alpha: 0.35),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.bolt_rounded,
                size: 14,
                color: Color(0xFF22D3EE),
              ),
              const SizedBox(width: 6),
              Text(
                'AI-Powered YouTube Study Studio',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isDark
                      ? const Color(0xFFE0E7FF)
                      : const Color(0xFF3730A3),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        // Main Headline
        Text.rich(
          TextSpan(
            style: GoogleFonts.plusJakartaSans(
              fontSize: isDesktop ? 46 : 30,
              fontWeight: FontWeight.w800,
              height: 1.15,
              letterSpacing: -0.8,
              color: primaryText,
            ),
            children: const [
              TextSpan(text: 'Turn Any YouTube Video\ninto '),
              TextSpan(
                text: 'Instant Mastery',
                style: TextStyle(color: Color(0xFF22D3EE)),
              ),
            ],
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 14),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Text(
            'Paste a link to generate smart PDF notes, a 10-MCQ quiz, and a RAG-powered doubt assistant in seconds.',
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: isDesktop ? 15.5 : 14,
              height: 1.55,
              color: secondaryText,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchBar({
    required bool isDark,
    required bool isDesktop,
    required Color primaryText,
    required Color secondaryText,
  }) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 680),
      child: AnimatedBuilder(
        animation: _borderGlowController,
        builder: (context, child) {
          final angle = _borderGlowController.value * 2 * math.pi;
          return Container(
            padding: const EdgeInsets.all(1.6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              gradient: SweepGradient(
                transform: GradientRotation(angle),
                colors: const [
                  Color(0xFF22D3EE),
                  Color(0xFF6366F1),
                  Color(0xFFA855F7),
                  Color(0xFFEC4899),
                  Color(0xFF22D3EE),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF6366F1).withValues(alpha: 0.25),
                  blurRadius: 28,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: child,
          );
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF0D1322).withValues(alpha: 0.92)
                    : Colors.white.withValues(alpha: 0.95),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                children: [
                  const SizedBox(width: 4),
                  // Glowing YouTube play badge
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFFEF4444).withValues(alpha: 0.16),
                    ),
                    child: const Icon(
                      Icons.play_arrow_rounded,
                      color: Color(0xFFF43F5E),
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _linkController,
                      style: GoogleFonts.plusJakartaSans(
                        color: primaryText,
                        fontSize: 14.5,
                      ),
                      onSubmitted: (_) => _analyzeVideo(),
                      decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        hintText: isDesktop
                            ? 'Paste YouTube video link here...'
                            : 'Paste YouTube link...',
                        hintStyle: GoogleFonts.plusJakartaSans(
                          color: secondaryText.withValues(alpha: 0.8),
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Paste from clipboard',
                    onPressed: _pasteFromClipboard,
                    icon: Icon(
                      Icons.content_paste_rounded,
                      size: 18,
                      color: secondaryText,
                    ),
                  ),
                  MouseRegion(
                    onEnter: (_) => setState(() => _isAnalyzeHovered = true),
                    onExit: (_) => setState(() => _isAnalyzeHovered = false),
                    child: AnimatedScale(
                      scale: _isAnalyzeHovered ? 1.04 : 1.0,
                      duration: const Duration(milliseconds: 160),
                      child: GestureDetector(
                        onTap: _analyzeVideo,
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: isDesktop ? 22 : 16,
                            vertical: 11,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            gradient: const LinearGradient(
                              colors: [Color(0xFF6366F1), Color(0xFF9333EA)],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF8B5CF6).withValues(
                                  alpha: _isAnalyzeHovered ? 0.65 : 0.4,
                                ),
                                blurRadius: _isAnalyzeHovered ? 18 : 12,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.bolt_rounded,
                                color: Colors.white,
                                size: 17,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Analyze',
                                style: GoogleFonts.plusJakartaSans(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSampleChips({
    required bool isDark,
    required bool isDesktop,
    required Color secondaryText,
  }) {
    final visibleSamples =
        isDesktop ? _sampleVideos : _sampleVideos.take(2).toList();

    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: visibleSamples.map((sample) {
        return InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: () {
            setState(() {
              _linkController.text = sample.url;
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              color: isDark
                  ? Colors.white.withValues(alpha: 0.05)
                  : Colors.white.withValues(alpha: 0.8),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.1)
                    : Colors.black.withValues(alpha: 0.08),
              ),
            ),
            child: Text(
              sample.label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                color: secondaryText,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildBentoCards({
    required bool isDark,
    required bool isDesktop,
    required Color primaryText,
    required Color secondaryText,
  }) {
    final cards = [
      _ServiceBentoCard(
        isDark: isDark,
        isDesktop: isDesktop,
        accentColor: const Color(0xFF06B6D4),
        icon: Icons.description_outlined,
        title: 'AI Summary & PDF',
        description: 'Structured key takeaways & 1-click PDF export.',
        primaryText: primaryText,
        secondaryText: secondaryText,
      ),
      _ServiceBentoCard(
        isDark: isDark,
        isDesktop: isDesktop,
        accentColor: const Color(0xFFA855F7),
        icon: Icons.bolt_rounded,
        title: '10-MCQ Quiz',
        description: 'Instant interactive test with AI explanations.',
        primaryText: primaryText,
        secondaryText: secondaryText,
      ),
      _ServiceBentoCard(
        isDark: isDark,
        isDesktop: isDesktop,
        accentColor: const Color(0xFF10B981),
        icon: Icons.auto_awesome_rounded,
        title: 'Doubt AI (RAG)',
        description: 'Ask anything, grounded in the exact transcript.',
        primaryText: primaryText,
        secondaryText: secondaryText,
      ),
    ];

    if (isDesktop) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: cards[0]),
          const SizedBox(width: 16),
          Expanded(child: cards[1]),
          const SizedBox(width: 16),
          Expanded(child: cards[2]),
        ],
      );
    }

    return Column(
      children: [
        cards[0],
        const SizedBox(height: 12),
        cards[1],
        const SizedBox(height: 12),
        cards[2],
      ],
    );
  }
}

class _ServiceBentoCard extends StatefulWidget {
  final bool isDark;
  final bool isDesktop;
  final Color accentColor;
  final IconData icon;
  final String title;
  final String description;
  final Color primaryText;
  final Color secondaryText;

  const _ServiceBentoCard({
    required this.isDark,
    required this.isDesktop,
    required this.accentColor,
    required this.icon,
    required this.title,
    required this.description,
    required this.primaryText,
    required this.secondaryText,
  });

  @override
  State<_ServiceBentoCard> createState() => _ServiceBentoCardState();
}

class _ServiceBentoCardState extends State<_ServiceBentoCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final iconBadge = Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(11),
        color: widget.accentColor.withValues(alpha: 0.16),
        border: Border.all(
          color: widget.accentColor.withValues(alpha: 0.35),
        ),
      ),
      child: Icon(widget.icon, color: widget.accentColor, size: 20),
    );

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        transform: Matrix4.translationValues(0, _hovered ? -4 : 0, 0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: widget.accentColor.withValues(
                alpha: _hovered ? 0.28 : 0.12,
              ),
              blurRadius: _hovered ? 26 : 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                color: widget.isDark
                    ? Colors.white.withValues(alpha: 0.05)
                    : Colors.white.withValues(alpha: 0.85),
                border: Border.all(
                  color: _hovered
                      ? widget.accentColor.withValues(alpha: 0.55)
                      : widget.accentColor.withValues(alpha: 0.22),
                ),
              ),
              child: widget.isDesktop
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            iconBadge,
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                widget.title,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: widget.primaryText,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          widget.description,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            height: 1.45,
                            color: widget.secondaryText,
                          ),
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        iconBadge,
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.title,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: widget.primaryText,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                widget.description,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 12.5,
                                  height: 1.4,
                                  color: widget.secondaryText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassIconPill extends StatelessWidget {
  final Color background;
  final Color borderColor;
  final String tooltip;
  final VoidCallback onTap;
  final Widget child;

  const _GlassIconPill({
    required this.background,
    required this.borderColor,
    required this.tooltip,
    required this.onTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: background,
            border: Border.all(color: borderColor),
          ),
          alignment: Alignment.center,
          child: child,
        ),
      ),
    );
  }
}

class _StaggeredFadeSlide extends StatelessWidget {
  final Animation<double> animation;
  final double start;
  final double end;
  final Widget child;

  const _StaggeredFadeSlide({
    required this.animation,
    required this.start,
    required this.end,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.08),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}

class _AuroraPainter extends CustomPainter {
  final double progress;
  final bool isDark;

  _AuroraPainter({required this.progress, required this.isDark});

  Color _cycleColor(List<Color> palette, double phase) {
    final t = (phase % 1.0 + 1.0) % 1.0;
    final scaled = t * palette.length;
    final idx = scaled.floor() % palette.length;
    final nextIdx = (idx + 1) % palette.length;
    final localT = scaled - scaled.floor();
    return Color.lerp(palette[idx], palette[nextIdx], localT)!;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final opacityScale = isDark ? 1.0 : 0.45;
    final angle = progress * 2 * math.pi;

    // Subtle shifting base gradient
    final baseTop = _cycleColor(
      const [Color(0xFF070B14), Color(0xFF0B1026), Color(0xFF07131E)],
      progress,
    );
    final baseBottom = _cycleColor(
      const [Color(0xFF090D18), Color(0xFF120B24), Color(0xFF08161C)],
      progress + 0.35,
    );
    final basePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment(math.cos(angle) * 0.6, -1.0),
        end: Alignment(-math.cos(angle) * 0.6, 1.0),
        colors: [baseTop, baseBottom],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, basePaint);

    final paletteA = const [
      Color(0xFF4F46E5),
      Color(0xFF06B6D4),
      Color(0xFF9333EA),
      Color(0xFFEC4899),
    ];
    final paletteB = const [
      Color(0xFF9333EA),
      Color(0xFFEC4899),
      Color(0xFF10B981),
      Color(0xFF6366F1),
    ];
    final paletteC = const [
      Color(0xFF06B6D4),
      Color(0xFF10B981),
      Color(0xFF6366F1),
      Color(0xFFA855F7),
    ];
    final paletteD = const [
      Color(0xFFEC4899),
      Color(0xFF8B5CF6),
      Color(0xFF22D3EE),
      Color(0xFF4F46E5),
    ];

    final blobs = [
      (
        center: Offset(
          size.width * (0.25 + 0.18 * math.sin(angle)),
          size.height * (0.20 + 0.12 * math.cos(angle)),
        ),
        radius: size.shortestSide * 0.52,
        color: _cycleColor(paletteA, progress).withValues(alpha: 0.28 * opacityScale),
      ),
      (
        center: Offset(
          size.width * (0.78 + 0.16 * math.cos(angle + 1.2)),
          size.height * (0.24 + 0.14 * math.sin(angle + 1.2)),
        ),
        radius: size.shortestSide * 0.48,
        color: _cycleColor(paletteB, progress + 0.25)
            .withValues(alpha: 0.26 * opacityScale),
      ),
      (
        center: Offset(
          size.width * (0.28 + 0.18 * math.cos(angle + 2.4)),
          size.height * (0.78 + 0.12 * math.sin(angle * 2)),
        ),
        radius: size.shortestSide * 0.46,
        color: _cycleColor(paletteC, progress + 0.5)
            .withValues(alpha: 0.22 * opacityScale),
      ),
      (
        center: Offset(
          size.width * (0.74 + 0.16 * math.sin(angle + 3.6)),
          size.height * (0.76 + 0.13 * math.cos(angle + 0.8)),
        ),
        radius: size.shortestSide * 0.44,
        color: _cycleColor(paletteD, progress + 0.75)
            .withValues(alpha: 0.22 * opacityScale),
      ),
    ];

    for (final blob in blobs) {
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [blob.color, blob.color.withValues(alpha: 0)],
        ).createShader(
          Rect.fromCircle(center: blob.center, radius: blob.radius),
        );
      canvas.drawCircle(blob.center, blob.radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _AuroraPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.isDark != isDark;
  }
}
