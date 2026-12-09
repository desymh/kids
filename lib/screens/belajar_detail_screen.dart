import 'package:flutter/material.dart';

import '../core/storage_service.dart';
import '../data/materi_data.dart';

const _emerald = Color(0xFF10B981);
const _wood = Color(0xFFD97706);
const _ink = Color(0xFF194D3B);
const _cream = Color(0xFFFFFDF5);
const _pointColors = [
  Color(0xFFFFB86B),
  Color(0xFF6EC5F5),
  Color(0xFFB39DF5),
  Color(0xFFFF8FA3),
  Color(0xFF62D2A2),
  Color(0xFFF4CE5C),
];

class BelajarDetailScreen extends StatefulWidget {
  final int babIndex;
  final Map<String, dynamic> bab;
  final int itemIndex;
  final String subId;

  const BelajarDetailScreen({
    super.key,
    required this.babIndex,
    required this.bab,
    this.itemIndex = 0,
    this.subId = '',
  });

  @override
  State<BelajarDetailScreen> createState() => _BelajarDetailScreenState();
}

class _BelajarDetailScreenState extends State<BelajarDetailScreen> {
  final StorageService _storage = StorageService();
  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _completing = false;
  bool _claimed = false;

  @override
  void initState() {
    super.initState();
    _checkClaimStatus();
  }

  Future<void> _checkClaimStatus() async {
    if (widget.subId.isEmpty) return;
    final claimed = await _storage.isSubMateriClaimed(widget.subId);
    if (mounted) setState(() => _claimed = claimed);
  }

  List<Map<String, dynamic>> get _items =>
      (widget.bab['items'] as List? ?? const [])
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

  Map<String, dynamic>? get _item {
    final items = _items;
    if (widget.itemIndex < 0 || widget.itemIndex >= items.length) return null;
    return items[widget.itemIndex];
  }

  List<Map<String, dynamic>> get _points {
    final item = _item;
    return item == null ? const [] : MateriData.getPoinPenjelasan(item);
  }

  int get _slideCount => 1 + _points.length;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_completing || _currentPage >= _slideCount - 1) return;
    _pageController.nextPage(
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeInOutCubic,
    );
  }

  void _previousPage() {
    if (_completing || _currentPage <= 0) return;
    _pageController.previousPage(
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeInOutCubic,
    );
  }

  Future<void> _completeMaterial() async {
    if (_completing || _item == null || _currentPage != _slideCount - 1) {
      return;
    }

    setState(() => _completing = true);
    try {
      final subId = widget.subId;
      final success = await _storage.claimSubMateriReward(subId);
      if (!success) {
        if (!mounted) return;
        setState(() => _completing = false);
        setState(() => _claimed = true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Hadiah untuk sub-materi ini sudah pernah diklaim.'),
            duration: Duration(seconds: 2),
          ),
        );
        return;
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _completing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Hadiah belum bisa disimpan. Coba lagi sebentar lagi.'),
        ),
      );
      return;
    }

    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final item = _item;
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/bg_menu_utama.png',
            key: const ValueKey('materi-detail-background'),
            fit: BoxFit.cover,
          ),
          SafeArea(
            child: item == null
                ? const Center(child: Text('Materi belum tersedia.'))
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final compact = constraints.maxWidth < 640;
                      final arrowSize = compact ? 44.0 : 62.0;
                      final gap = compact ? 4.0 : 14.0;
                      final boardPadding = compact ? 10.0 : 22.0;

                      return Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: compact ? 4 : 24,
                            vertical: 4,
                          ),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1120),
                            child: Row(
                              children: [
                                _ArrowButton(
                                  key: const ValueKey(
                                    'previous-material-button',
                                  ),
                                  icon: Icons.arrow_back_ios_new_rounded,
                                  color: _emerald,
                                  tooltip: 'Kartu sebelumnya',
                                  enabled:
                                      _currentPage > 0 && !_completing,
                                  onTap: _previousPage,
                                  size: arrowSize,
                                ),
                                SizedBox(width: gap),
                                Expanded(
                                  child: Container(
                                    key: const ValueKey('materi-detail-board'),
                                    margin: EdgeInsets.only(
                                      bottom: compact ? 6 : 12,
                                    ),
                                    padding: EdgeInsets.all(boardPadding),
                                    decoration: BoxDecoration(
                                      color: _cream,
                                      borderRadius: BorderRadius.circular(32),
                                      border: Border.all(
                                        color: _emerald,
                                        width: 5,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(0xFF7A5A20)
                                              .withValues(alpha: 0.30),
                                          offset: Offset(
                                            0,
                                            compact ? 6 : 10,
                                          ),
                                          blurRadius: 0,
                                        ),
                                        BoxShadow(
                                          color: const Color(0xFF173F32)
                                              .withValues(alpha: 0.20),
                                          offset: Offset(0, 16),
                                          blurRadius: 22,
                                        ),
                                      ],
                                    ),
                                    child: Column(
                                      children: [
                                        Expanded(
                                          child: PageView.builder(
                                            key: const ValueKey(
                                              'materi-page-view',
                                            ),
                                            controller: _pageController,
                                            onPageChanged: (index) {
                                              setState(() => _currentPage = index);
                                            },
                                            itemCount: _slideCount,
                                            itemBuilder: (context, slideIndex) {
                                              if (slideIndex == 0) {
                                                return _IntroductionSlide(
                                                  key: const ValueKey(
                                                    'materi-intro-slide',
                                                  ),
                                                  item: item,
                                                  compact: compact,
                                                );
                                              }
                                              final pointIndex = slideIndex - 1;
                                              return _PointSlide(
                                                key: ValueKey(
                                                  'materi-point-slide-$pointIndex',
                                                ),
                                                point: _points[pointIndex],
                                                index: pointIndex,
                                                compact: compact,
                                              );
                                            },
                                          ),
                                        ),
                                        if (_currentPage == _slideCount - 1) ...[
                                          SizedBox(
                                            height: compact ? 8 : 12,
                                          ),
                                          _BoardFooter(
                                            completing: _completing,
                                            claimed: _claimed,
                                            onComplete: _completeMaterial,
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                                SizedBox(width: gap),
                                _ArrowButton(
                                  key: const ValueKey('next-material-button'),
                                  icon: Icons.arrow_forward_ios_rounded,
                                  color: _wood,
                                  tooltip: 'Kartu berikutnya',
                                  enabled: _currentPage < _slideCount - 1 &&
                                      !_completing,
                                  onTap: _nextPage,
                                  size: arrowSize,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          Positioned(
            top: 0,
            left: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.only(top: 4, left: 4),
                child: _ArrowButton(
                  key: const ValueKey('materi-detail-back-button'),
                  icon: Icons.arrow_back_rounded,
                  color: _emerald,
                  tooltip: 'Kembali ke daftar materi',
                  enabled: true,
                  onTap: () => Navigator.pop(context),
                  size: 44,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BoardFooter extends StatelessWidget {
  final bool completing;
  final bool claimed;
  final VoidCallback onComplete;

  const _BoardFooter({
    required this.completing,
    required this.claimed,
    required this.onComplete,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: ElevatedButton(
        key: const ValueKey('complete-material-button'),
        onPressed: completing || claimed ? null : onComplete,
        style: ElevatedButton.styleFrom(
          backgroundColor: claimed ? const Color(0xFF9CB7AA) : _emerald,
          foregroundColor: Colors.white,
          elevation: 5,
          shadowColor: const Color(0xFF087A43),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        child: completing
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2.5,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_circle_rounded, size: 23),
                  SizedBox(width: 9),
                  Flexible(
                    child: Text(
                      claimed ? 'Sudah Diklaim ✅' : 'Klaim Hadiah (+2 ❤️ Nyawa)',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _ArrowButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String tooltip;
  final bool enabled;
  final VoidCallback onTap;
  final double size;

  const _ArrowButton({
    super.key,
    required this.icon,
    required this.color,
    required this.tooltip,
    required this.enabled,
    required this.onTap,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Material(
        color: enabled ? color : const Color(0xFF9CB7AA),
        shape: const CircleBorder(),
        elevation: enabled ? 8 : 0,
        shadowColor: color.withValues(alpha: 0.55),
        child: IconButton(
          tooltip: tooltip,
          onPressed: enabled ? onTap : null,
          padding: EdgeInsets.zero,
          icon: Icon(
            icon,
            color: Colors.white,
            size: size * 0.42,
          ),
        ),
      ),
    );
  }
}

class _IntroductionSlide extends StatelessWidget {
  final Map<String, dynamic> item;
  final bool compact;

  const _IntroductionSlide({
    super.key,
    required this.item,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    final title = _materiDisplayTitle(item['judulKartu']?.toString() ?? 'Materi');
    final arabic = item['teksArab']?.toString() ?? '';
    final meaning = item['arti']?.toString() ?? '';

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth > 520 &&
            constraints.maxWidth > constraints.maxHeight * 1.05;

        if (!wide) {
          return SingleChildScrollView(
            padding: EdgeInsets.all(compact ? 4 : 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _SlideTitle(title: title, compact: compact),
                SizedBox(height: compact ? 8 : 12),
                _ArabicCard(text: arabic, compact: compact),
                SizedBox(height: compact ? 8 : 12),
                _InfoCard(
                  label: 'Artinya',
                  text: meaning,
                  color: const Color(0xFF62D2A2),
                  compact: compact,
                ),
              ],
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SlideTitle(title: title, compact: false),
            const SizedBox(height: 10),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 5,
                    child: _ArabicCard(text: arabic, compact: false),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 4,
                    child: SingleChildScrollView(
                      child: _InfoCard(
                        label: 'Artinya',
                        text: meaning,
                        color: const Color(0xFF62D2A2),
                        compact: false,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SlideTitle extends StatelessWidget {
  final String title;
  final bool compact;

  const _SlideTitle({required this.title, required this.compact});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.center,
      style: TextStyle(
        color: _ink,
        fontSize: compact ? 16 : 22,
        fontWeight: FontWeight.w900,
        height: 1.15,
      ),
    );
  }
}

class _ArabicCard extends StatelessWidget {
  final String text;
  final bool compact;

  const _ArabicCard({required this.text, required this.compact});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(compact ? 14 : 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: const Color(0xFFCDEBDD),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF194D3B).withValues(alpha: 0.08),
            offset: const Offset(0, 5),
            blurRadius: 12,
          ),
        ],
      ),
      child: Center(
        child: SingleChildScrollView(
          child: Text(
            text,
            textAlign: TextAlign.center,
            textDirection: TextDirection.rtl,
            style: TextStyle(
              color: const Color(0xFF173F32),
              fontSize: compact ? 23 : 30,
              fontWeight: FontWeight.w700,
              height: 1.85,
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final String label;
  final String text;
  final Color color;
  final bool compact;

  const _InfoCard({
    required this.label,
    required this.text,
    required this.color,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(compact ? 12 : 15),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.55), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: _ink,
              fontSize: compact ? 10 : 12,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.3,
            ),
          ),
          SizedBox(height: compact ? 4 : 6),
          Text(
            text,
            style: TextStyle(
              color: const Color(0xFF375A4D),
              fontSize: compact ? 13 : 16,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _PointSlide extends StatelessWidget {
  final Map<String, dynamic> point;
  final int index;
  final bool compact;

  const _PointSlide({
    super.key,
    required this.point,
    required this.index,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    final color = _pointColors[index % _pointColors.length];
    final title = _pointDisplayTitle(
      point['judulPoin']?.toString() ?? 'Poin ${index + 1}',
    );
    final explanation = point['isiPenjelasan']?.toString() ?? '';
    final imagePath = point['gambarGerakan']?.toString() ?? '';
    final rawGallery = point['galeriGerakan'];
    final gallery = rawGallery is List
        ? rawGallery
            .whereType<String>()
            .where((path) => path.isNotEmpty)
            .toList()
        : const <String>[];
    final movementType = point['jenisGerakan']?.toString().trim() ?? '';
    final reading = point['bacaanArab']?.toString() ?? '';
    final readingMeaning = point['artiBacaan']?.toString() ?? '';
    final readingNote = point['keteranganBacaan']?.toString() ?? '';
    final hasImage = imagePath.isNotEmpty;
    final hasGallery = gallery.isNotEmpty;
    final hasReading = reading.isNotEmpty;
    final hasVisualAids = hasImage || hasGallery || hasReading;

    final titleRow = Row(
      children: [
        Container(
          width: compact ? 34 : 44,
          height: compact ? 34 : 44,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.45),
                offset: const Offset(0, 4),
                blurRadius: 0,
              ),
            ],
          ),
          child: Center(
            child: Text(
              '${index + 1}',
              style: TextStyle(
                color: _ink,
                fontSize: compact ? 15 : 19,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
        SizedBox(width: compact ? 8 : 12),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: _ink,
                  fontSize: compact ? 15 : 21,
                  fontWeight: FontWeight.w900,
                  height: 1.2,
                ),
              ),
              if (movementType.isNotEmpty) ...[
                SizedBox(height: compact ? 3 : 4),
                Container(
                  key: ValueKey('materi-point-type-$index'),
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? 7 : 9,
                    vertical: compact ? 2 : 3,
                  ),
                  decoration: BoxDecoration(
                    color: movementType.toLowerCase() == 'wajib'
                        ? const Color(0xFFD1FAE5)
                        : const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: movementType.toLowerCase() == 'wajib'
                          ? const Color(0xFF10B981)
                          : const Color(0xFFF59E0B),
                    ),
                  ),
                  child: Text(
                    movementType.toUpperCase(),
                    style: TextStyle(
                      color: movementType.toLowerCase() == 'wajib'
                          ? const Color(0xFF047857)
                          : const Color(0xFF92400E),
                      fontSize: compact ? 9 : 11,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );

    final explanationText = Text(
      explanation.isEmpty
          ? 'Penjelasan untuk poin ini belum tersedia.'
          : explanation,
      style: TextStyle(
        color: const Color(0xFF375A4D),
        fontSize: compact ? 15 : 18,
        height: 1.35,
        fontWeight: FontWeight.w600,
      ),
    );

    if (!hasVisualAids) {
      return Padding(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 4 : 12,
          vertical: compact ? 4 : 8,
        ),
        child: Column(
          children: [
            titleRow,
            SizedBox(height: compact ? 8 : 12),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  child: Text(
                    explanation.isEmpty
                        ? 'Penjelasan untuk poin ini belum tersedia.'
                        : explanation,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: const Color(0xFF375A4D),
                      fontSize: compact ? 16 : 22,
                      height: 1.45,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        explanationText,
        if (hasReading) ...[
          SizedBox(height: compact ? 12 : 16),
          Row(
            children: [
              Icon(
                Icons.menu_book_rounded,
                color: _emerald,
                size: compact ? 18 : 22,
              ),
              SizedBox(width: 6),
              Text(
                'Bacaan',
                style: TextStyle(
                  color: _emerald,
                  fontSize: compact ? 14 : 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          if (readingNote.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              readingNote,
              style: TextStyle(
                color: const Color(0xFF6B8177),
                fontSize: compact ? 12 : 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            reading,
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _ink,
              fontSize: compact ? 20 : 27,
              height: 1.75,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
        if (readingMeaning.isNotEmpty) ...[
          SizedBox(height: compact ? 8 : 10),
          Text(
            readingMeaning,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: const Color(0xFF587368),
              fontSize: compact ? 13 : 15,
              height: 1.35,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );

    Widget? movementVisual;
    if (hasImage) {
      movementVisual = Image.asset(
        imagePath,
        key: ValueKey('materi-point-image-$index'),
        width: compact ? 150 : 260,
        height: compact ? 150 : 260,
        fit: BoxFit.contain,
      );
    } else if (hasGallery) {
      movementVisual = Wrap(
        alignment: WrapAlignment.center,
        spacing: compact ? 4 : 6,
        runSpacing: compact ? 4 : 6,
        children: [
          for (var imageIndex = 0; imageIndex < gallery.length; imageIndex++)
            Image.asset(
              gallery[imageIndex],
              key: ValueKey('materi-point-gallery-$index-$imageIndex'),
              width: compact ? 48 : 86,
              height: compact ? 48 : 86,
              fit: BoxFit.contain,
            ),
        ],
      );
    }

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 4 : 12,
        vertical: compact ? 4 : 8,
      ),
      child: Column(
        children: [
          titleRow,
          SizedBox(height: compact ? 8 : 12),
          Expanded(
            child: compact
                ? SingleChildScrollView(
                    child: Column(
                      children: [
                        if (hasImage || hasGallery) ...[
                          movementVisual!,
                          const SizedBox(height: 8),
                        ],
                        content,
                      ],
                    ),
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (hasImage || hasGallery) ...[
                        Expanded(
                          flex: 4,
                          child: Center(child: movementVisual),
                        ),
                        const SizedBox(width: 20),
                      ],
                      Expanded(
                        flex: 6,
                        child: SingleChildScrollView(child: content),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

String _materiDisplayTitle(String title) {
  return title
      .replaceAll(
        RegExp(r'\s*\(\s*Safinatun\s*Najah\s*\)', caseSensitive: false),
        '',
      )
      .trim();
}

String _pointDisplayTitle(String title) {
  return _materiDisplayTitle(title)
      .replaceFirst(RegExp(r'^\s*\d+\s*[.)-]\s*'), '')
      .trim();
}
