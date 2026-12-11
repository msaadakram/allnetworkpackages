import 'package:flutter/material.dart';

enum OfferCategoryKind { package, favorite }

class MobileNetwork {
  const MobileNetwork({
    required this.packageNetworkId,
    required this.name,
    required this.flowTitle,
    required this.shareTitle,
    required this.primaryColor,
    required this.primaryDarkColor,
    required this.backgroundColor,
    required this.accentColor,
    required this.headerAsset,
    required this.cardAsset,
    required this.bannerAsset,
    required List<String> serviceCodes,
    this.tagline = '',
    this.officialPackagesUrl = '',
  }) : _defaultServiceCodes = serviceCodes;

  final int packageNetworkId;
  final String name;
  final String flowTitle;
  final String shareTitle;
  final Color primaryColor;
  final Color primaryDarkColor;
  final Color backgroundColor;
  final Color accentColor;
  final String headerAsset;
  final String cardAsset;
  final String bannerAsset;
  final List<String> _defaultServiceCodes;

  /// One-line description shown on the company card (e.g. in the home
  /// companies grid). Empty for networks without copy yet.
  final String tagline;

  /// Official packages/offers page for this network, opened in the
  /// in-app WebView from the network screen. Empty hides the option.
  final String officialPackagesUrl;

  /// Server-synced service codes (admin-managed via the backend Packages
  /// system), keyed by [packageNetworkId]. Falls back to the bundled
  /// defaults until the first successful catalog sync.
  static final Map<int, List<String>> _serviceCodeOverrides = {};

  static void applyServiceCodeOverrides(Map<int, List<String>> overrides) {
    _serviceCodeOverrides
      ..clear()
      ..addAll(overrides);
  }

  List<String> get serviceCodes =>
      _serviceCodeOverrides[packageNetworkId] ?? _defaultServiceCodes;

  static List<String> serviceCodesFor(int networkId) =>
      _serviceCodeOverrides[networkId] ??
      forPackageNetwork(networkId)._defaultServiceCodes;

  static const _jazzServiceCodes = <String>[
    '*111#',
    '*110#',
    '*110#',
    '*110#',
    '*123*',
    '*112#',
    '*99#',
    '*100*',
  ];

  static const jazz = MobileNetwork(
    packageNetworkId: 1,
    name: 'Jazz',
    officialPackagesUrl: 'https://www.jazz.com.pk/packages',
    tagline: 'Pakistan\'s largest network — prepaid & postpaid bundles.',
    flowTitle: 'Jazz',
    shareTitle: 'Jazz or Warid',
    primaryColor: Color(0xFF610407),
    primaryDarkColor: Color(0xFF610407),
    backgroundColor: Color(0xFF89060B),
    accentColor: Color(0xFF89060B),
    headerAsset: 'assets/images/header_jazz.webp',
    cardAsset: 'assets/images/sim_jazz.webp',
    bannerAsset: 'assets/images/banner_jazz.webp',
    serviceCodes: _jazzServiceCodes,
  );

  static const warid = MobileNetwork(
    packageNetworkId: 1,
    name: 'Warid',
    officialPackagesUrl: 'https://www.jazz.com.pk/packages',
    tagline: 'Jazz/Warid prepaid bundles, devices & SIM offers.',
    flowTitle: 'Jazz',
    shareTitle: 'Jazz or Warid',
    primaryColor: Color(0xFF610407),
    primaryDarkColor: Color(0xFF610407),
    backgroundColor: Color(0xFF89060B),
    accentColor: Color(0xFF89060B),
    headerAsset: 'assets/images/header_jazz.webp',
    cardAsset: 'assets/images/sim_warid.webp',
    bannerAsset: 'assets/images/banner_jazz.webp',
    serviceCodes: _jazzServiceCodes,
  );

  static const ufone = MobileNetwork(
    packageNetworkId: 2,
    name: 'Ufone',
    officialPackagesUrl: 'https://www.ufone.com/prepaid',
    tagline: 'Prepaid & postpaid offers with nationwide coverage.',
    flowTitle: 'Ufone',
    shareTitle: 'Ufone',
    primaryColor: Color(0xFFFB6E00),
    primaryDarkColor: Color(0xFF8F3B00),
    backgroundColor: Color(0xFFFB6E00),
    accentColor: Color(0xFFFB6E00),
    headerAsset: 'assets/images/header_ufone.webp',
    cardAsset: 'assets/images/sim_ufone.webp',
    bannerAsset: 'assets/images/banner_ufone.webp',
    serviceCodes: [
      '*124#',
      '606',
      '*707#',
      '*706#',
      '*123*',
      '*456#',
      '*888#',
      '828',
    ],
  );

  static const telenor = MobileNetwork(
    packageNetworkId: 3,
    name: 'Telenor',
    officialPackagesUrl: 'https://www.telenor.com.pk/packages',
    tagline: 'Everyday call, SMS and internet packages.',
    flowTitle: 'Telenor',
    shareTitle: 'Telenor',
    primaryColor: Color(0xFF00A4F0),
    primaryDarkColor: Color(0xFF00658F),
    backgroundColor: Color(0xFF00B8F0),
    accentColor: Color(0xFF00B8F0),
    headerAsset: 'assets/images/header_telenor.webp',
    cardAsset: 'assets/images/sim_telenor.webp',
    bannerAsset: 'assets/images/banner_telenor.webp',
    serviceCodes: [
      '*444#',
      '*111#',
      '*222#',
      '*999#',
      '*555#',
      '*0#',
      '*8888#',
      '*1*1*',
    ],
  );

  static const zong = MobileNetwork(
    packageNetworkId: 4,
    name: 'Zong',
    officialPackagesUrl: 'https://www.zong.com.pk/packages',
    tagline: '4G internet, hybrid offers & device bundles.',
    flowTitle: 'Zong',
    shareTitle: 'Zong',
    primaryColor: Color(0xFF73AB28),
    primaryDarkColor: Color(0xFF3D6900),
    backgroundColor: Color(0xFF8DC63F),
    accentColor: Color(0xFF8DC63F),
    headerAsset: 'assets/images/header_zong.webp',
    cardAsset: 'assets/images/sim_zong.webp',
    bannerAsset: 'assets/images/banner_zong.webp',
    serviceCodes: [
      '*222#',
      '*102*2#',
      '*102*3#',
      '*102*4#',
      '*101*',
      '*911#',
      '*8#',
      '*828#',
    ],
  );

  static const ptcl = MobileNetwork(
    packageNetworkId: 5,
    name: 'PTCL',
    officialPackagesUrl:
        'https://ptcl.com.pk/Home/PageDetail?ItemId=124&linkId=191',
    tagline: 'Broadband, telephone & Smart TV packages.',
    flowTitle: 'Ptcl',
    shareTitle: 'PTCL',
    primaryColor: Color(0xFF006115),
    primaryDarkColor: Color(0xFF006115),
    backgroundColor: Color(0xFF009121),
    accentColor: Color(0xFF009121),
    headerAsset: 'assets/images/header_ptcl.webp',
    cardAsset: 'assets/images/sim_ptcl.webp',
    bannerAsset: 'assets/images/header_ptcl.webp',
    serviceCodes: [
      '*444#',
      '*111#',
      '*222#',
      '*999#',
      '*555#',
      '*0#',
      '*8888#',
      '*1*1*',
    ],
  );

  static const all = <MobileNetwork>[jazz, warid, ufone, telenor, zong, ptcl];

  static MobileNetwork forPackageNetwork(int id) {
    return all.firstWhere(
      (network) => network.packageNetworkId == id,
      orElse: () => jazz,
    );
  }
}

class OfferCategory {
  const OfferCategory({
    required this.id,
    required this.name,
    required this.iconName,
    required this.networkId,
    required this.kind,
  });

  final int id;
  final String name;
  final String iconName;
  final int networkId;
  final OfferCategoryKind kind;

  static List<OfferCategory> forNetwork(int networkId) {
    final definitions = switch (networkId) {
      2 || 3 => const [
        ('Call/Hybrid Offers', 'call'),
        ('SMS Offers', 'sms'),
        ('Internet Offers', 'net'),
        ('Other Offers', 'other'),
        ('Favorite Offers', 'fav'),
      ],
      5 => const [
        ('Internet Packages', 'net'),
        ('Telephone Packages', 'call'),
        ('Smart TV Packages', 'other'),
        ('Favorite Offers', 'fav'),
      ],
      _ => const [
        ('Call/Hybrid Offers', 'call'),
        ('SMS Offers', 'sms'),
        ('Internet Offers', 'net'),
        ('Location Based Offers', 'location'),
        ('Other Offers', 'other'),
        ('Favorite Offers', 'fav'),
      ],
    };

    return [
      for (var index = 0; index < definitions.length; index++)
        OfferCategory(
          id: index + 1,
          name: definitions[index].$1,
          iconName: definitions[index].$2,
          networkId: networkId,
          kind: index == definitions.length - 1
              ? OfferCategoryKind.favorite
              : OfferCategoryKind.package,
        ),
    ];
  }
}

class NetworkPackage {
  const NetworkPackage({
    required this.id,
    required this.name,
    required this.onNet,
    required this.offNet,
    required this.sms,
    required this.data,
    required this.validity,
    required this.price,
    required this.sendCode,
    required this.activateCode,
    required this.deactivateCode,
    required this.detail,
    required this.picture,
    required this.offerId,
    required this.networkId,
  });

  final int id;
  final String name;
  final String? onNet;
  final String? offNet;
  final String? sms;
  final String? data;
  final String? validity;
  final String? price;
  final String? sendCode;
  final String? activateCode;
  final String? deactivateCode;
  final String? detail;
  final String? picture;
  final int? offerId;
  final int? networkId;

  bool matchesQuery(String query) {
    final normalized = query.toLowerCase();
    return name.toLowerCase().contains(normalized) ||
        (activateCode?.toLowerCase().contains(normalized) ?? false);
  }

  String get validityDisplay => _formatValidity(validity);

  String get dataDisplay => _formatData(data);

  String allowanceOrDash(String? value) => value ?? '--';

  String get detailText => detail ?? '';

  String get volumeSummary {
    final lines = <String>[];
    if (onNet != null) lines.add('OnNet Mins: $onNet');
    if (offNet != null) lines.add('OffNet Mins: $offNet');
    if (sms != null) lines.add('SMS: $sms');
    if (data != null) lines.add('MBs: $data');
    return lines.join('\n');
  }

  static String _formatFloat(double value) {
    if (value == value.truncateToDouble()) {
      return value.truncate().toString();
    }
    return value.toString();
  }

  static String _formatValidity(String? value) {
    if (value == null) return '--';
    final number = double.tryParse(value);
    if (number == null) return '$value Day';
    if (number < 1) {
      return '${_formatFloat(number * 100)} Hour';
    }
    final months = number / 30;
    if (months >= 1) {
      return '${_formatFloat(months)} Month';
    }
    return '$value Day';
  }

  static String _formatData(String? value) {
    if (value == null) return '--';
    final number = double.tryParse(value);
    if (number == null) return '$value MB';
    final gigabytes = number / 1000;
    if (gigabytes >= 1) {
      return '${_formatFloat(gigabytes)} GB';
    }
    return '$value MB';
  }
}
