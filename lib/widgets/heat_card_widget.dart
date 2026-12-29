import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/heat_card.dart';
import '../theme/heat_theme.dart';

/// Visuel stylisé des cartes Heat fidèle à la charte du livret PDF (p. 2, 5, 7).
class HeatCardWidget extends StatelessWidget {
  const HeatCardWidget({
    super.key,
    required this.card,
    this.width = 76,
    this.height = 108,
    this.selected = false,
    this.enabled = true,
    this.onTap,
    this.cardColorKey = 'green',
  });

  final HeatCard card;
  final double width;
  final double height;
  final bool selected;
  final bool enabled;
  final VoidCallback? onTap;
  final String cardColorKey;

  @override
  Widget build(BuildContext context) {
    final assetPath = resolveCardImageAsset(card, colorKey: cardColorKey);
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        transform: Matrix4.translationValues(0, selected ? -8 : 0, 0),
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: selected
                ? HeatColors.heatGold
                : (enabled ? const Color(0xFFD8D0C0) : Colors.black26),
            width: selected ? 3 : 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: selected
                  ? HeatColors.heatOrange.withValues(alpha: 0.45)
                  : Colors.black.withValues(alpha: 0.25),
              blurRadius: selected ? 10 : 4,
              offset: Offset(0, selected ? 6 : 2),
            ),
          ],
        ),
        padding: EdgeInsets.all(assetPath != null ? 2.0 : 3.5),
        child: Opacity(
          opacity: enabled || selected ? 1.0 : 0.52,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: assetPath != null
                ? _buildPhotoCard(assetPath)
                : CustomPaint(
                    painter: _HeatCardArtPainter(card: card),
                    child: _buildCardOverlay(),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildPhotoCard(String assetPath) {
    final fallback = CustomPaint(
      painter: _HeatCardArtPainter(card: card),
      child: _buildCardOverlay(),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          assetPath,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.medium,
          errorBuilder: (context, error, stackTrace) => fallback,
        ),
        if (width <= 44 && !card.isHeat)
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              margin: const EdgeInsets.only(bottom: 2),
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0.5),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                card.shortLabel,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  height: 1.05,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildCardOverlay() {
    switch (card.type) {
      case HeatCardType.basic:
        return _buildSpeedOverlay(isBasic: true);
      case HeatCardType.upgradeSpeed:
        return _buildSpeedOverlay(isBasic: false);
      case HeatCardType.bonus:
        return _buildBonusOverlay();
      case HeatCardType.sponsor:
        return _buildSponsorOverlay();
      case HeatCardType.stress:
        return _buildStressOverlay();
      case HeatCardType.heat:
        return _buildHeatOverlay();
    }
  }

  Widget _buildSponsorOverlay() {
    final value = '${card.speedValue ?? 0}';
    final compact = width < 64;

    return Stack(
      children: [
        Positioned(
          top: 3,
          left: 4,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: Colors.black, width: 1.3),
            ),
            child: Text(
              value,
              style: TextStyle(
                color: Colors.black,
                fontSize: compact ? 12 : 15,
                fontWeight: FontWeight.w900,
                height: 1.05,
              ),
            ),
          ),
        ),
        Positioned(
          top: 3,
          right: 4,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: Colors.black, width: 1.3),
            ),
            child: Text(
              value,
              style: TextStyle(
                color: Colors.black,
                fontSize: compact ? 12 : 15,
                fontWeight: FontWeight.w900,
                height: 1.05,
              ),
            ),
          ),
        ),
        Positioned(
          bottom: 3,
          left: 4,
          right: 4,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: HeatColors.heatGold,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                'SPONSOR',
                style: TextStyle(
                  color: HeatColors.navyHeader,
                  fontSize: compact ? 6.5 : 7.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ),
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 12),
                if (card.subtitle != null)
                  Text(
                    card.subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: HeatColors.navyHeader,
                      fontSize: compact ? 6.5 : 8,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                if (card.superCoolValue > 0)
                  Text(
                    '🟣 SC ${card.superCoolValue}',
                    style: TextStyle(
                      color: const Color(0xFF6A1B9A),
                      fontSize: compact ? 7.5 : 9,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                if (card.draftValue > 0)
                  Text(
                    '⬆️ DRAFT ${card.draftValue}',
                    style: TextStyle(
                      color: const Color(0xFF1565C0),
                      fontSize: compact ? 7.5 : 9,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                if (card.cooldownValue > 0)
                  Text(
                    '❄️ +${card.cooldownValue}',
                    style: TextStyle(
                      color: HeatColors.cooldownBlue,
                      fontSize: compact ? 7.5 : 9,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                if (card.slipstreamBonus > 0)
                  Text(
                    '+${card.slipstreamBonus} ASP',
                    style: TextStyle(
                      color: const Color(0xFF1B5E20),
                      fontSize: compact ? 7.5 : 9,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                if (card.boostCount > 0)
                  Text(
                    '⚡ BOOST',
                    style: TextStyle(
                      color: HeatColors.heatRed,
                      fontSize: compact ? 7.5 : 9,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBonusOverlay() {
    final value = '${card.speedValue ?? 1}';
    final mini = width <= 54;
    final compact = width < 64;

    if (mini) {
      return Stack(
        children: [
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.black, width: 1.6),
              ),
              child: Text(
                value,
                style: TextStyle(
                  fontSize: (width * 0.48).clamp(16.0, 24.0),
                  fontWeight: FontWeight.w900,
                  color: Colors.black,
                  height: 1.05,
                ),
              ),
            ),
          ),
          if (card.slipstreamBonus > 0)
            Positioned(
              bottom: 2,
              left: 0,
              right: 0,
              child: Center(
                child: Text(
                  '+${card.slipstreamBonus} ASP',
                  style: const TextStyle(
                    fontSize: 7,
                    fontWeight: FontWeight.w900,
                    color: Colors.black,
                  ),
                ),
              ),
            ),
        ],
      );
    }

    return Stack(
      children: [
        // Chiffre noir en haut à gauche et en haut à droite sur fond blanc
        Positioned(
          top: 3,
          left: 4,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: Colors.black, width: 1.3),
            ),
            child: Text(
              value,
              style: TextStyle(
                color: Colors.black,
                fontSize: compact ? 13 : 16,
                fontWeight: FontWeight.w900,
                height: 1.05,
              ),
            ),
          ),
        ),
        if (card.heatCost > 0)
          Positioned(
            top: 3,
            right: 4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
              decoration: BoxDecoration(
                color: HeatColors.heatRed,
                borderRadius: BorderRadius.circular(5),
              ),
              child: Text(
                '-${card.heatCost}🔥',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: compact ? 8 : 9,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        if (card.slipstreamBonus > 0)
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 10),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: HeatColors.trackGreen,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.white, width: 1),
              ),
              child: Text(
                '⏩ +${card.slipstreamBonus}',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: compact ? 9 : 10.5,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        Positioned(
          bottom: 3,
          left: 0,
          right: 0,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'BONUS',
                style: TextStyle(
                  fontSize: compact ? 6.5 : 7.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.7,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSpeedOverlay({required bool isBasic}) {
    final value = '${card.speedValue ?? 0}';
    final compact = width < 64;
    final mini = width <= 54;

    if (mini) {
      return Stack(
        children: [
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: HeatColors.navyHeader.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isBasic ? Colors.white : HeatColors.heatGold,
                  width: 1.4,
                ),
              ),
              child: Text(
                value,
                style: TextStyle(
                  fontSize: (width * 0.48).clamp(16.0, 24.0),
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  height: 1.05,
                ),
              ),
            ),
          ),
          if (!isBasic)
            const Positioned(
              bottom: 2,
              left: 0,
              right: 0,
              child: Center(
                child: Text(
                  'UPG',
                  style: TextStyle(
                    fontSize: 7,
                    fontWeight: FontWeight.w900,
                    color: HeatColors.heatGold,
                  ),
                ),
              ),
            ),
        ],
      );
    }

    return Stack(
      children: [
        // Coins supérieurs avec le chiffre de vitesse
        Positioned(
          top: 3,
          left: 4,
          child: _CornerNumberBadge(
            text: value,
            color: const Color(0xFF155B96),
            fontSize: compact ? 13 : 16,
          ),
        ),
        Positioned(
          top: 3,
          right: 4,
          child: _CornerNumberBadge(
            text: value,
            color: const Color(0xFF155B96),
            fontSize: compact ? 13 : 16,
          ),
        ),
        // Symbole tachymètre (Basic) au centre haut
        if (isBasic)
          Positioned(
            top: 4,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                width: compact ? 16 : 20,
                height: compact ? 16 : 20,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.9),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: HeatColors.navyHeader,
                    width: 1.2,
                  ),
                ),
                child: Icon(
                  Icons.speed,
                  size: compact ? 11 : 13,
                  color: HeatColors.heatRed,
                ),
              ),
            ),
          ),
        // Grand chiffre discret en bas
        Positioned(
          bottom: 3,
          left: 0,
          right: 0,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: HeatColors.navyHeader.withValues(alpha: 0.8),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                isBasic ? 'BASIC' : 'UPGRADE',
                style: TextStyle(
                  fontSize: compact ? 6.5 : 7.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.6,
                  color: isBasic ? Colors.white : HeatColors.heatGold,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStressOverlay() {
    final compact = width < 64;
    final mini = width <= 54;
    if (mini) {
      return Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: HeatColors.stressPurple.withValues(alpha: 0.95),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.white, width: 1.3),
          ),
          child: Text(
            '+',
            style: TextStyle(
              fontSize: (width * 0.48).clamp(16.0, 22.0),
              fontWeight: FontWeight.w900,
              color: Colors.white,
              height: 1.0,
            ),
          ),
        ),
      );
    }
    return Stack(
      children: [
        Positioned(
          top: 3,
          left: 4,
          child: _CornerNumberBadge(
            text: '+',
            color: HeatColors.stressPurple,
            fontSize: compact ? 14 : 17,
          ),
        ),
        Positioned(
          top: 3,
          right: 4,
          child: _CornerNumberBadge(
            text: '+',
            color: HeatColors.stressPurple,
            fontSize: compact ? 14 : 17,
          ),
        ),
        // Symbole "Ne peut pas être défaussée"
        Positioned(
          top: compact ? 22 : 26,
          right: 4,
          child: _NoDiscardIcon(size: compact ? 13 : 16),
        ),
        Positioned(
          bottom: 4,
          left: 0,
          right: 0,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: HeatColors.stressPurple.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                'STRESS',
                style: TextStyle(
                  fontSize: compact ? 7 : 8,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.7,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeatOverlay() {
    final compact = width < 64;
    return Stack(
      children: [
        Positioned(
          top: 4,
          left: 4,
          child: _NoDiscardIcon(size: compact ? 13 : 16),
        ),
        Positioned(
          top: 4,
          right: 4,
          child: _NoDiscardIcon(size: compact ? 13 : 16),
        ),
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.local_fire_department,
                size: compact ? 26 : 34,
                color: const Color(0xFFFFE066),
                shadows: const [
                  Shadow(
                    color: Colors.black54,
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
            ],
          ),
        ),
        Positioned(
          bottom: 4,
          left: 0,
          right: 0,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
              decoration: BoxDecoration(
                color: const Color(0xFF7D110A).withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: HeatColors.heatGold.withValues(alpha: 0.7),
                  width: 0.8,
                ),
              ),
              child: Text(
                'HEAT',
                style: TextStyle(
                  fontSize: compact ? 7.5 : 8.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.9,
                  color: const Color(0xFFFFDF70),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Dos de carte damier noir et blanc (comme sur les plateaux joueurs p. 3 & 5).
class HeatCardBackWidget extends StatelessWidget {
  const HeatCardBackWidget({
    super.key,
    this.width = 64,
    this.height = 90,
    this.count,
    this.onTap,
  });

  final double width;
  final double height;
  final int? count;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: HeatColors.navyHeader, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.28),
              blurRadius: 5,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        padding: const EdgeInsets.all(3),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(painter: _CheckeredBackPainter()),
              if (count != null)
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: HeatColors.navyHeader.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: HeatColors.heatGold, width: 1.5),
                    ),
                    child: Text(
                      '$count',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CornerNumberBadge extends StatelessWidget {
  const _CornerNumberBadge({
    required this.text,
    required this.color,
    required this.fontSize,
  });

  final String text;
  final Color color;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: Colors.white,
          fontSize: fontSize,
          fontWeight: FontWeight.w900,
          height: 1.05,
        ),
      ),
    );
  }
}

class _NoDiscardIcon extends StatelessWidget {
  const _NoDiscardIcon({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFF8C1410),
        borderRadius: BorderRadius.circular(3),
        border: Border.all(color: Colors.white70, width: 0.8),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(Icons.delete_outline, size: size * 0.72, color: Colors.white70),
          Icon(Icons.close, size: size * 0.82, color: const Color(0xFFFF5252)),
        ],
      ),
    );
  }
}

class _HeatCardArtPainter extends CustomPainter {
  const _HeatCardArtPainter({required this.card});

  final HeatCard card;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    if (card.isHeat) {
      _paintHeatBackground(canvas, w, h);
    } else if (card.isStress) {
      _paintStressBackground(canvas, w, h);
    } else if (card.isBonus) {
      _paintWhiteBonusBackground(canvas, w, h);
    } else if (card.isSponsor) {
      _paintSponsorBackground(canvas, w, h);
    } else {
      _paintSpeedBackground(canvas, w, h, card.speedValue ?? 1);
    }

    // Chevrons jaunes sur les côtés pour les cartes Amélioration de départ (p. 2 & 7)
    if (card.isStartingUpgrade) {
      _paintUpgradeChevrons(canvas, w, h);
    }
  }

  void _paintSponsorBackground(Canvas canvas, double w, double h) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFFF8E1),
            Color(0xFFFFECB3),
            Color(0xFFFFE082),
          ],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h * 0.24),
      Paint()..color = const Color(0xFF1B5E20),
    );
  }

  void _paintWhiteBonusBackground(Canvas canvas, double w, double h) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFFFFFFF),
            Color(0xFFF2F4F7),
            Color(0xFFE4E8EE),
          ],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    // Double bande racing grise / noire discrète
    canvas.drawRect(
      Rect.fromLTWH(w * 0.41, 0, w * 0.06, h),
      Paint()..color = const Color(0xFFD0D5DD),
    );
    canvas.drawRect(
      Rect.fromLTWH(w * 0.53, 0, w * 0.06, h),
      Paint()..color = const Color(0xFFD0D5DD),
    );

    // Cadre noir fin
    canvas.drawRect(
      Rect.fromLTWH(0.5, 0.5, w - 1, h - 1),
      Paint()
        ..color = Colors.black87
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  void _paintSpeedBackground(Canvas canvas, double w, double h, int value) {
    // Ciel d'été vintage -> herbe -> piste asphalte
    final skyColors = switch (value) {
      0 => [const Color(0xFF9AC5DC), const Color(0xFFE7DFB8)],
      1 => [const Color(0xFF7CB6D4), const Color(0xFFD6E4D2)],
      2 => [const Color(0xFF5FA6D1), const Color(0xFFD8DFB7)],
      3 => [const Color(0xFF3E8DC7), const Color(0xFFF0D49B)],
      4 => [const Color(0xFF2873B8), const Color(0xFFF2BE7A)],
      _ => [const Color(0xFF1A5A9E), const Color(0xFFF6A55D)],
    };

    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h * 0.56),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: skyColors,
        ).createShader(Rect.fromLTWH(0, 0, w, h * 0.56)),
    );

    // Colline / verdure vintage
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.48, w, h * 0.16),
      Paint()..color = const Color(0xFF6B8E4E),
    );

    // Piste asphalte en perspective
    final roadPath = Path()
      ..moveTo(w * 0.34, h * 0.52)
      ..lineTo(w * 0.66, h * 0.52)
      ..lineTo(w * 1.05, h)
      ..lineTo(-w * 0.05, h)
      ..close();
    canvas.drawPath(roadPath, Paint()..color = const Color(0xFF474E56));

    // Ligne blanche centrale
    canvas.drawLine(
      Offset(w * 0.5, h * 0.54),
      Offset(w * 0.5, h * 0.96),
      Paint()
        ..color = Colors.white54
        ..strokeWidth = 1.4,
    );

    // Silhouette de voiture de course vintage (plus proche quand la vitesse est haute)
    final carScale = (0.45 + value * 0.11).clamp(0.45, 0.95);
    final carW = w * 0.58 * carScale;
    final carH = h * 0.20 * carScale;
    final cx = w * 0.5;
    final cy = h * 0.69;

    // Pneus
    final tirePaint = Paint()..color = const Color(0xFF1A1D21);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx - carW * 0.44, cy + carH * 0.1),
          width: carW * 0.22,
          height: carH * 0.72,
        ),
        const Radius.circular(3),
      ),
      tirePaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx + carW * 0.44, cy + carH * 0.1),
          width: carW * 0.22,
          height: carH * 0.72,
        ),
        const Radius.circular(3),
      ),
      tirePaint,
    );

    // Carrosserie bleu & bande blanche racing
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(cx, cy), width: carW * 0.66, height: carH),
      Radius.circular(carH * 0.45),
    );
    canvas.drawRRect(bodyRect, Paint()..color = const Color(0xFF1A6AB3));
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(cx, cy),
        width: carW * 0.14,
        height: carH * 0.95,
      ),
      Paint()..color = Colors.white,
    );
  }

  void _paintStressBackground(Canvas canvas, double w, double h) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF473373),
            Color(0xFFC5CEB0),
            Color(0xFF3E3A47),
          ],
          stops: [0.0, 0.46, 1.0],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    // Rayons de vitesse floutés
    final rayPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.22)
      ..strokeWidth = 2;
    for (var i = -2; i <= 2; i++) {
      canvas.drawLine(
        Offset(w * 0.5, h * 0.34),
        Offset(w * (0.5 + i * 0.28), h),
        rayPaint,
      );
    }

    // Volant de course au centre bas
    final wheelCenter = Offset(w * 0.5, h * 0.66);
    final wheelRadius = w * 0.26;
    canvas.drawCircle(
      wheelCenter,
      wheelRadius,
      Paint()
        ..color = const Color(0xFF231F26)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    canvas.drawLine(
      Offset(wheelCenter.dx - wheelRadius, wheelCenter.dy),
      Offset(wheelCenter.dx + wheelRadius, wheelCenter.dy),
      Paint()
        ..color = const Color(0xFF9EA4B0)
        ..strokeWidth = 2.5,
    );
    canvas.drawLine(
      wheelCenter,
      Offset(wheelCenter.dx, wheelCenter.dy + wheelRadius),
      Paint()
        ..color = const Color(0xFF9EA4B0)
        ..strokeWidth = 2.5,
    );
  }

  void _paintHeatBackground(Canvas canvas, double w, double h) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0, -0.1),
          radius: 0.95,
          colors: [
            Color(0xFFFFC12B),
            Color(0xFFF25C19),
            Color(0xFFB71B15),
            Color(0xFF5D0D0A),
          ],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    // Cylindres / moteur stylisé en arrière-plan
    final enginePaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (var i = 0; i < 3; i++) {
      final y = h * (0.28 + i * 0.16);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(w * 0.5, y), width: w * 0.55, height: 10),
          const Radius.circular(3),
        ),
        enginePaint,
      );
    }
  }

  void _paintUpgradeChevrons(Canvas canvas, double w, double h) {
    final paint = Paint()
      ..color = HeatColors.heatGold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < 3; i++) {
      final y = h * (0.34 + i * 0.10);
      // Gauche
      final left = Path()
        ..moveTo(2, y + 4)
        ..lineTo(6.5, y)
        ..lineTo(11, y + 4);
      canvas.drawPath(left, paint);
      // Droite
      final right = Path()
        ..moveTo(w - 11, y + 4)
        ..lineTo(w - 6.5, y)
        ..lineTo(w - 2, y + 4);
      canvas.drawPath(right, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _HeatCardArtPainter oldDelegate) =>
      oldDelegate.card.id != card.id;
}

class _CheckeredBackPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const cols = 4;
    const rows = 6;
    final cellW = size.width / cols;
    final cellH = size.height / rows;

    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final isDark = (r + c).isEven;
        // Légère distorsion de perspective façon drapeau
        final rect = Rect.fromLTWH(c * cellW, r * cellH, cellW + 0.5, cellH + 0.5);
        canvas.drawRect(
          rect,
          Paint()
            ..color = isDark
                ? const Color(0xFF1A1E24)
                : const Color(0xFFF5F1E6),
        );
      }
    }

    // Subtil reflet diagonal
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.14),
            Colors.transparent,
            Colors.black.withValues(alpha: math.pi * 0.05),
          ],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Ouvre une fenêtre affichant toutes les cartes présentes dans une défausse
/// (la pioche et la main adverse restent strictement cachées).
Future<void> showDiscardPileDialog(
  BuildContext context, {
  required String ownerName,
  required Color ownerColor,
  required List<HeatCard> cards,
}) async {
  // Compte récapitulatif par type / valeur
  final counts = <String, int>{};
  for (final c in cards) {
    final key = c.displayName;
    counts[key] = (counts[key] ?? 0) + 1;
  }

  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: HeatColors.paperCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: ownerColor, width: 2),
      ),
      title: Row(
        children: [
          CircleAvatar(
            radius: 10,
            backgroundColor: ownerColor,
            child: const Icon(
              Icons.delete_outline,
              size: 13,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Défausse — $ownerName (${cards.length})',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w900,
                color: HeatColors.navyHeader,
              ),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 420,
        child: cards.isEmpty
            ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  'La défausse est actuellement vide.',
                  style: TextStyle(color: HeatColors.inkMuted),
                ),
              )
            : SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: counts.entries
                          .map(
                            (e) => Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: HeatColors.paperCream,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: HeatColors.paperBorder),
                              ),
                              child: Text(
                                '${e.value}× ${e.key}',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: HeatColors.navyHeader,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Cartes (de la plus récente à la plus ancienne) :',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: HeatColors.inkMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 8,
                      children: cards.reversed
                          .map(
                            (c) => HeatCardWidget(
                              card: c,
                              width: 58,
                              height: 84,
                              enabled: true,
                              cardColorKey: cardColorKeyFromColor(ownerColor),
                              onTap: c.isUpgradeOrSpecial
                                  ? () => showCardRuleInfoDialog(
                                        ctx,
                                        c,
                                        cardColorKey:
                                            cardColorKeyFromColor(ownerColor),
                                      )
                                  : null,
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
              ),
      ),
      actions: [
        ElevatedButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Fermer'),
        ),
      ],
    ),
  );
}

/// Fiche détaillée d'une carte Amélioration / Bonus / Sponsor en lien avec les Règles Avancées.
Future<void> showCardRuleInfoDialog(
  BuildContext context,
  HeatCard card, {
  String cardColorKey = 'green',
  String? actionLabel,
  VoidCallback? onAction,
  Color? actionColor,
  String? statusHint,
}) {
  final info = card.ruleExplanation;
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: HeatColors.paperCard,
      contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      titlePadding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: HeatColors.navyHeader,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: HeatColors.heatGold, width: 1.2),
            ),
            child: Text(
              info.categoryName.toUpperCase(),
              style: const TextStyle(
                color: HeatColors.heatGold,
                fontSize: 10,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.7,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              info.title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w900,
                color: HeatColors.navyHeader,
              ),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Aperçu grand format + Résumé catégorie & vitesse
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  HeatCardWidget(
                    card: card,
                    width: 96,
                    height: 140,
                    enabled: true,
                    cardColorKey: cardColorKey,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: HeatColors.navyHeader.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: HeatColors.navyHeader.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '🏁 ${info.speedSummary}',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w900,
                                  color: HeatColors.navyHeader,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                info.speedRuleDetail,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: HeatColors.inkDark,
                                  height: 1.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          info.categoryDescription,
                          style: const TextStyle(
                            fontSize: 11,
                            fontStyle: FontStyle.italic,
                            color: HeatColors.inkMuted,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              if (info.mandatorySymbols.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Text(
                  'SYMBOLES OBLIGATOIRES (!)',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
                    color: HeatColors.heatRed,
                  ),
                ),
                const SizedBox(height: 6),
                ...info.mandatorySymbols.map(
                  (sym) => _CardRuleSymbolTile(symbol: sym),
                ),
              ],

              if (info.optionalSymbols.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Text(
                  'SYMBOLES OPTIONNELS (ÉTAPE RÉACTION / ASPIRATION)',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
                    color: HeatColors.cooldownBlue,
                  ),
                ),
                const SizedBox(height: 6),
                ...info.optionalSymbols.map(
                  (sym) => _CardRuleSymbolTile(symbol: sym),
                ),
              ],

              if (info.mandatorySymbols.isEmpty &&
                  info.optionalSymbols.isEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: HeatColors.paperCream,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: HeatColors.paperBorder),
                  ),
                  child: const Text(
                    'Aucun symbole supplémentaire : seul son effet de vitesse s\'applique pendant l\'étape 3 (Révélation et déplacement).',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: HeatColors.inkMuted,
                    ),
                  ),
                ),
              ],

              if (statusHint != null) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: HeatColors.heatOrange.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: HeatColors.heatOrange),
                  ),
                  child: Text(
                    statusHint,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: HeatColors.inkDark,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Fermer'),
        ),
        if (actionLabel != null && onAction != null)
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              onAction();
            },
            style: actionColor != null
                ? ElevatedButton.styleFrom(backgroundColor: actionColor)
                : null,
            child: Text(actionLabel),
          ),
      ],
    ),
  );
}

class _CardRuleSymbolTile extends StatelessWidget {
  const _CardRuleSymbolTile({required this.symbol});

  final CardRuleSymbol symbol;

  @override
  Widget build(BuildContext context) {
    final accent =
        symbol.isMandatory ? HeatColors.heatRed : HeatColors.cooldownBlue;
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: accent.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  symbol.badge,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  symbol.name,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: accent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            symbol.description,
            style: const TextStyle(
              fontSize: 11.5,
              color: HeatColors.inkDark,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}
