import 'package:material_ui/material_ui.dart';
import '../models/novel.dart';

class BookCover extends StatelessWidget {
  const BookCover({
    super.key,
    required this.novel,
    this.width,
    this.height,
    this.borderRadius = 12,
    this.showProgress = false,
    this.showStackEffect = false,
    this.stackCount = 1,
  });

  final Novel novel;
  final double? width;
  final double? height;
  final double borderRadius;
  final bool showProgress;
  final bool showStackEffect;
  final int stackCount;

  @override
  Widget build(BuildContext context) {
    final cover = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        color: Color(novel.coverColorHex),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (novel.coverAsset != null)
            Image.asset(
              novel.coverAsset!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _EditorialFallback(novel: novel),
            )
          else if (novel.coverUrl != null && novel.coverUrl!.isNotEmpty)
            Image.network(
              novel.coverUrl!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _EditorialFallback(novel: novel),
            )
          else
            _EditorialFallback(novel: novel),
          // Subtle bottom gradient vignette for legibility
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 54,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.65),
                  ],
                ),
              ),
            ),
          ),
          // Top-left format/stack badge
          if (showStackEffect && stackCount > 1)
            Positioned(
              top: 8,
              left: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '$stackCount vols',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            )
          else if (novel.format != BookFormat.webNovel)
            Positioned(
              top: 8,
              left: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.68),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  novel.format.name.toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
            ),
          // Reading progress bar on bottom edge
          if (showProgress && novel.progress > 0)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: LinearProgressIndicator(
                value: novel.progress,
                minHeight: 3.5,
                backgroundColor: Colors.black.withValues(alpha: 0.35),
                valueColor: const AlwaysStoppedAnimation(Color(0xFFE5A955)),
              ),
            ),
        ],
      ),
    );

    if (!showStackEffect || stackCount <= 1) return cover;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 6,
          right: -6,
          top: -5,
          bottom: 5,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(borderRadius),
              color: Color(novel.coverColorHex).withValues(alpha: 0.55),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.16),
                width: 0.8,
              ),
            ),
          ),
        ),
        cover,
      ],
    );
  }
}

class _EditorialFallback extends StatelessWidget {
  const _EditorialFallback({required this.novel});
  final Novel novel;

  @override
  Widget build(BuildContext context) {
    final base = Color(novel.coverColorHex);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            base,
            Color.lerp(base, Colors.black, 0.38)!,
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            width: 28,
            height: 2,
            color: const Color(0xFFE5A955),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                novel.displayTitle,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFFF5EFE3),
                  fontFamily: 'Georgia',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                novel.author,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: const Color(0xFFF5EFE3).withValues(alpha: 0.72),
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
