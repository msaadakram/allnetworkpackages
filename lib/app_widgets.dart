import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'models.dart';
import 'premium_ui.dart';

class CategoryCard extends StatelessWidget {
  const CategoryCard({
    required this.category,
    required this.network,
    required this.onTap,
    super.key,
  });

  final OfferCategory category;
  final MobileNetwork network;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return NeumorphicSurface(
      radius: 22,
      depth: 5,
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Row(
        children: [
          NeumorphicInset(
            radius: 16,
            depth: 4,
            padding: const EdgeInsets.all(11),
            child: OfferIcon(
              iconName: category.iconName,
              color: AppColors.primary,
              size: 25,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  category.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 5),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: network.primaryDarkColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        'Explore offers',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: network.primaryDarkColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.textMuted,
            size: 21,
          ),
        ],
      ),
    );
  }
}

class OfferIcon extends StatelessWidget {
  const OfferIcon({
    required this.iconName,
    required this.color,
    this.size = 24,
    super.key,
  });

  final String iconName;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Icon(_iconFor(iconName), color: color, size: size);
  }

  static IconData _iconFor(String name) {
    return switch (name) {
      'call' => Icons.call_rounded,
      'sms' => Icons.sms_rounded,
      'net' => Icons.wifi_rounded,
      'location' => Icons.location_on_rounded,
      'fav' => Icons.favorite_rounded,
      'refresh' => Icons.refresh_rounded,
      _ => Icons.event_note_rounded,
    };
  }
}

class PackageCard extends StatelessWidget {
  const PackageCard({
    required this.network,
    required this.package,
    required this.onTap,
    required this.onSubscribe,
    super.key,
  });

  final MobileNetwork network;
  final NetworkPackage package;
  final VoidCallback onTap;
  final VoidCallback onSubscribe;

  @override
  Widget build(BuildContext context) {
    return NeumorphicSurface(
      margin: const EdgeInsets.fromLTRB(16, 7, 16, 9),
      radius: 24,
      depth: 5,
      color: AppColors.surfaceBright,
      padding: const EdgeInsets.fromLTRB(17, 17, 17, 16),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      package.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: [
                        _DataPill(
                          icon: Icons.schedule_rounded,
                          label: package.validityDisplay,
                          color: AppColors.validityRed,
                        ),
                        _DataPill(
                          icon: Icons.payments_rounded,
                          label: package.price == null
                              ? 'Price --'
                              : 'Rs. ${package.price}',
                          color: AppColors.packageGreen,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _PackagePicture(picture: package.picture),
            ],
          ),
          const SizedBox(height: 15),
          Container(
            height: 1,
            color: AppColors.outline.withValues(alpha: 0.42),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (package.onNet != null)
                _Allowance(
                  icon: Icons.call_rounded,
                  value: package.onNet!,
                  label: 'On-net mins',
                ),
              if (package.offNet != null)
                _Allowance(
                  icon: Icons.phone_forwarded_rounded,
                  value: package.offNet!,
                  label: 'Off-net mins',
                ),
              if (package.sms != null)
                _Allowance(
                  icon: Icons.sms_rounded,
                  value: package.sms!,
                  label: 'SMS',
                ),
              if (package.data != null)
                _Allowance(
                  icon: Icons.swap_vert_rounded,
                  value: package.data!,
                  label: 'MBs',
                ),
            ],
          ),
          const SizedBox(height: 16),
          GradientActionButton(
            label: 'Subscribe',
            icon: Icons.bolt_rounded,
            height: 48,
            compact: true,
            onPressed: onSubscribe,
          ),
        ],
      ),
    );
  }
}

class DetailCard extends StatelessWidget {
  const DetailCard({
    required this.label,
    required this.value,
    required this.network,
    super.key,
  });

  final String label;
  final String value;
  final MobileNetwork network;

  @override
  Widget build(BuildContext context) {
    return NeumorphicSurface(
      margin: const EdgeInsets.all(6),
      radius: 19,
      depth: 4,
      color: AppColors.surfaceBright,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label.toUpperCase(),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: network.primaryColor,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            value,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _DataPill extends StatelessWidget {
  const _DataPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 220),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Allowance extends StatelessWidget {
  const _Allowance({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 220),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.66)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.arrow_upward_rounded,
            color: AppColors.primary,
            size: 14,
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PackagePicture extends StatelessWidget {
  const _PackagePicture({required this.picture});

  final String? picture;

  @override
  Widget build(BuildContext context) {
    final asset = _assetFor(picture);
    return Container(
      width: 56,
      height: 56,
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.74),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow.withValues(alpha: 0.28),
            offset: const Offset(2, 3),
            blurRadius: 8,
          ),
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.9),
            offset: const Offset(-2, -2),
            blurRadius: 7,
          ),
        ],
      ),
      child: asset == null
          ? const Icon(
              Icons.local_offer_rounded,
              color: AppColors.primary,
              size: 25,
            )
          : Image.asset(asset, fit: BoxFit.contain),
    );
  }

  static String? _assetFor(String? picture) {
    if (picture == null || picture.isEmpty) return null;
    switch (picture) {
      case 'tpostpay':
        return 'assets/images/tpostpay.png';
      case 'tnetsim':
        return 'assets/images/tnetsim.png';
      default:
        return 'assets/images/$picture.webp';
    }
  }
}
