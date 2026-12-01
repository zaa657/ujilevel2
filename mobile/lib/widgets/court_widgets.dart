import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/api_config.dart';
import '../core/app_theme.dart';
import '../models/lapangan_model.dart';

class SportCategoryHelper {
  static IconData iconFor(String jenisOlahraga) {
    final lower = jenisOlahraga.toLowerCase();
    if (lower.contains('futsal') ||
        lower.contains('sepak') ||
        lower.contains('football') ||
        lower.contains('soccer')) {
      return Icons.sports_soccer_rounded;
    }
    if (lower.contains('voli') || lower.contains('volley')) {
      return Icons.sports_volleyball_rounded;
    }
    if (lower.contains('padel') ||
        lower.contains('pickle') ||
        lower.contains('tenis') ||
        lower.contains('tennis') ||
        lower.contains('badminton') ||
        lower.contains('bulu')) {
      return Icons.sports_tennis_rounded;
    }
    if (lower.contains('basket')) return Icons.sports_basketball_rounded;
    if (lower.contains('golf')) return Icons.sports_golf_rounded;
    if (lower.contains('baseball') || lower.contains('softball')) {
      return Icons.sports_baseball_rounded;
    }
    if (lower.contains('hockey') || lower.contains('hoki')) {
      return Icons.sports_hockey_rounded;
    }
    if (lower.contains('rugby')) return Icons.sports_rugby_rounded;
    if (lower.contains('handball')) return Icons.sports_handball_rounded;
    if (lower.contains('renang') || lower.contains('swim') || lower.contains('kolam')) {
      return Icons.pool_rounded;
    }
    if (lower.contains('mma') ||
        lower.contains('tinju') ||
        lower.contains('boxing') ||
        lower.contains('silat') ||
        lower.contains('karate')) {
      return Icons.sports_mma_rounded;
    }
    return Icons.stadium_rounded;
  }

  static Widget buildIcon(
    String jenisOlahraga, {
    double size = 22,
    Color color = AppColors.courtInk,
  }) {
    final lower = jenisOlahraga.toLowerCase();
    if (lower.contains('padel') || lower.contains('pickle')) {
      return SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _PadelRacketIconPainter(color: color)),
      );
    }
    if (lower.contains('badminton') || lower.contains('bulu')) {
      return SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _ShuttlecockIconPainter(color: color)),
      );
    }
    return Icon(iconFor(jenisOlahraga), size: size, color: color);
  }

  static Color accentBgFor(String jenisOlahraga) {
    final lower = jenisOlahraga.toLowerCase();
    if (lower.contains('padel') || lower.contains('pickle')) {
      return const Color(0xFFDBEAFE);
    }
    if (lower.contains('voli') || lower.contains('volley')) {
      return const Color(0xFFFEF3C7);
    }
    if (lower.contains('basket')) return const Color(0xFFFFEDD5);
    if (lower.contains('badminton') || lower.contains('bulu')) {
      return const Color(0xFFDCFCE7);
    }
    if (lower.contains('tenis') || lower.contains('tennis')) {
      return const Color(0xFFE0F2FE);
    }
    return const Color(0xFFECFDF5);
  }
}

class _PadelRacketIconPainter extends CustomPainter {
  final Color color;
  const _PadelRacketIconPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.085
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    canvas.save();
    canvas.translate(s * 0.46, s * 0.46);
    canvas.rotate(-math.pi / 4);

    // Solid perforated Padel paddle head
    final headRect = RRect.fromRectAndCorners(
      Rect.fromCenter(center: Offset(0, -s * 0.08), width: s * 0.54, height: s * 0.62),
      topLeft: Radius.circular(s * 0.27),
      topRight: Radius.circular(s * 0.27),
      bottomLeft: Radius.circular(s * 0.18),
      bottomRight: Radius.circular(s * 0.18),
    );
    canvas.drawRRect(headRect, stroke);

    // Characteristic Padel racket holes
    final holeRadius = s * 0.032;
    for (final dy in [-s * 0.20, -s * 0.08, s * 0.04]) {
      for (final dx in [-s * 0.10, 0.0, s * 0.10]) {
        if ((dy - (-s * 0.20)).abs() < 0.01 && dx != 0.0 && dx.abs() > s * 0.09) {
          continue;
        }
        canvas.drawCircle(Offset(dx, dy), holeRadius, fill);
      }
    }

    // Throat & handle
    canvas.drawLine(Offset(-s * 0.07, s * 0.22), Offset(-s * 0.04, s * 0.44), stroke);
    canvas.drawLine(Offset(s * 0.07, s * 0.22), Offset(s * 0.04, s * 0.44), stroke);
    canvas.drawLine(Offset(-s * 0.06, s * 0.44), Offset(s * 0.06, s * 0.44), stroke);
    canvas.restore();

    // Padel ball
    canvas.drawCircle(Offset(s * 0.80, s * 0.76), s * 0.10, stroke);
  }

  @override
  bool shouldRepaint(covariant _PadelRacketIconPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _ShuttlecockIconPainter extends CustomPainter {
  final Color color;
  const _ShuttlecockIconPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.082
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.save();
    canvas.translate(s * 0.5, s * 0.52);
    canvas.rotate(math.pi / 5);

    // Cork base (rounded bottom)
    canvas.drawArc(
      Rect.fromCenter(center: Offset(0, s * 0.22), width: s * 0.26, height: s * 0.26),
      0,
      math.pi,
      false,
      stroke,
    );
    canvas.drawLine(Offset(-s * 0.13, s * 0.20), Offset(s * 0.13, s * 0.20), stroke);

    // Feathered skirt
    final skirt = Path()
      ..moveTo(-s * 0.13, s * 0.20)
      ..lineTo(-s * 0.28, -s * 0.30)
      ..lineTo(-s * 0.10, -s * 0.22)
      ..lineTo(0, -s * 0.32)
      ..lineTo(s * 0.10, -s * 0.22)
      ..lineTo(s * 0.28, -s * 0.30)
      ..lineTo(s * 0.13, s * 0.20);
    canvas.drawPath(skirt, stroke);
    canvas.drawLine(Offset(0, s * 0.20), Offset(0, -s * 0.30), stroke);
    canvas.drawLine(Offset(-s * 0.20, -s * 0.04), Offset(s * 0.20, -s * 0.04), stroke);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ShuttlecockIconPainter oldDelegate) =>
      oldDelegate.color != color;
}

class CourtPhotoDisplay extends StatelessWidget {
  final String? imageUrl;
  final String jenisOlahraga;

  const CourtPhotoDisplay({
    super.key,
    required this.imageUrl,
    required this.jenisOlahraga,
  });

  @override
  Widget build(BuildContext context) {
    if (imageUrl != null && imageUrl!.isNotEmpty) {
      return Image.network(
        imageUrl!,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _CourtFallbackBanner(jenisOlahraga: jenisOlahraga),
      );
    }
    return _CourtFallbackBanner(jenisOlahraga: jenisOlahraga);
  }
}

class _CourtFallbackBanner extends StatelessWidget {
  final String jenisOlahraga;
  const _CourtFallbackBanner({required this.jenisOlahraga});

  @override
  Widget build(BuildContext context) {
    final lower = jenisOlahraga.toLowerCase();
    final surfaceColor = (lower.contains('padel') || lower.contains('pickle'))
        ? const Color(0xFF1D4ED8)
        : (lower.contains('voli') || lower.contains('volley'))
            ? const Color(0xFFC2410C)
            : (lower.contains('badminton') || lower.contains('bulu'))
                ? const Color(0xFF0F766E)
                : lower.contains('basket')
                    ? const Color(0xFF1E3A8A)
                    : (lower.contains('tenis') || lower.contains('tennis'))
                        ? const Color(0xFF0369A1)
                        : const Color(0xFF15803D);

    return CustomPaint(
      painter: _CourtMarkingsPainter(surfaceColor: surfaceColor),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 110) {
            return Center(
              child: SportCategoryHelper.buildIcon(
                jenisOlahraga,
                color: AppColors.pureWhite,
                size: 22,
              ),
            );
          }
          return Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.courtInk.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SportCategoryHelper.buildIcon(
                    jenisOlahraga,
                    color: AppColors.turfGreen,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      jenisOlahraga,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.pureWhite),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CourtMarkingsPainter extends CustomPainter {
  final Color surfaceColor;
  const _CourtMarkingsPainter({required this.surfaceColor});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..color = surfaceColor);

    final linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;

    canvas.drawRect(Rect.fromLTRB(w * 0.08, h * 0.12, w * 0.92, h * 0.88), linePaint);
    canvas.drawLine(Offset(w * 0.5, h * 0.12), Offset(w * 0.5, h * 0.88), linePaint);
    canvas.drawCircle(Offset(w * 0.5, h * 0.5), h * 0.18, linePaint);
    canvas.drawRect(Rect.fromLTRB(w * 0.08, h * 0.30, w * 0.22, h * 0.70), linePaint);
    canvas.drawRect(Rect.fromLTRB(w * 0.78, h * 0.30, w * 0.92, h * 0.70), linePaint);
  }

  @override
  bool shouldRepaint(covariant _CourtMarkingsPainter oldDelegate) =>
      oldDelegate.surfaceColor != surfaceColor;
}

class QuickSelectChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const QuickSelectChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? AppColors.turfGreen : AppColors.fieldMist,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected ? AppColors.courtInk : AppColors.borderSubtle,
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
              color: AppColors.courtInk,
            ),
          ),
        ),
      ),
    );
  }
}

class CategoryCircleItem extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Widget? customIcon;
  final Color bgColor;
  final bool isSelected;
  final VoidCallback onTap;

  const CategoryCircleItem({
    super.key,
    required this.label,
    this.icon,
    this.customIcon,
    required this.bgColor,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: isSelected ? AppColors.turfGreen : bgColor,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? AppColors.courtInk : AppColors.borderSubtle,
                  width: isSelected ? 2.2 : 1.0,
                ),
              ),
              child: Center(
                child: customIcon ??
                    Icon(
                      icon ?? Icons.stadium_rounded,
                      size: 25,
                      color: AppColors.courtInk,
                    ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                color: AppColors.courtInk,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class LapanganCatalogCard extends StatelessWidget {
  final LapanganModel lapangan;
  final VoidCallback onTap;

  const LapanganCatalogCard({
    super.key,
    required this.lapangan,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.pureWhite,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(17)),
                child: SizedBox(
                  width: double.infinity,
                  height: 172,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CourtPhotoDisplay(
                        imageUrl: lapangan.fullFotoUrl,
                        jenisOlahraga: lapangan.jenisOlahraga,
                      ),
                      Positioned(
                        right: 12,
                        bottom: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(color: AppColors.courtInk, borderRadius: BorderRadius.circular(12)),
                          child: Text(
                            '${ApiConfig.formatRupiah(lapangan.hargaPerJam)}/jam',
                            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppColors.turfGreen),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lapangan.namaLapangan,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: AppColors.courtInk),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      lapangan.deskripsi.isNotEmpty ? lapangan.deskripsi : 'Lapangan olahraga standar kompetisi.',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, height: 1.4, color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                          decoration: BoxDecoration(
                            color: SportCategoryHelper.accentBgFor(lapangan.jenisOlahraga),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            lapangan.jenisOlahraga,
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.courtInk),
                          ),
                        ),
                        const Text(
                          'Pilih & Booking',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.turfGreenDark),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class BottomNavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const BottomNavItem({
    super.key,
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 62,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 22, color: isActive ? AppColors.turfGreenDark : AppColors.textMuted),
              const SizedBox(height: 3),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
                  color: isActive ? AppColors.courtInk : AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
