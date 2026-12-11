import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import 'backend_config.dart';
import 'models.dart';

/// Outcome of a catalog sync attempt against the backend Packages system.
class PackageSyncResult {
  const PackageSyncResult({
    required this.updated,
    required this.version,
    required this.message,
  });

  final bool updated;
  final int version;
  final String message;
}

abstract interface class PackageRepository {
  Future<void> initialize();

  Future<List<OfferCategory>> getCategories(int networkId);

  Future<List<NetworkPackage>> getPackages({
    required int networkId,
    required int offerId,
  });

  Future<List<NetworkPackage>> getFavorites(int networkId);

  Future<bool> isFavorite(NetworkPackage package);

  Future<bool> addFavorite(NetworkPackage package);

  Future<void> clearFavorites(int networkId);

  /// Downloads the admin-published catalog from the backend and applies it
  /// to the local database when it is newer than the stored version.
  /// Favorites are always preserved. Never throws: failures are reported
  /// in [PackageSyncResult.message] so offline use keeps working.
  Future<PackageSyncResult> syncPackages({bool force = false});

  Future<void> close();
}

class SqlitePackageRepository implements PackageRepository {
  static const _databaseName = 'allnetworkpackages.db';
  static const _seedAsset = 'assets/data/mydatabase.db';

  static const _packageColumns = <String>[
    'no',
    'name',
    'onnet',
    'offnet',
    'sms',
    'mbs',
    'validity',
    'price',
    'send',
    'activate',
    'deactivate',
    'detail',
    'pic',
    'offer',
    'network',
  ];

  Database? _database;

  @override
  Future<void> initialize() async {
    if (_database != null) {
      return;
    }

    final supportDirectory = await getApplicationSupportDirectory();
    await supportDirectory.create(recursive: true);
    final databaseFile = File(path.join(supportDirectory.path, _databaseName));

    if (!await databaseFile.exists()) {
      final seed = await rootBundle.load(_seedAsset);
      final bytes = seed.buffer.asUint8List(
        seed.offsetInBytes,
        seed.lengthInBytes,
      );
      await databaseFile.writeAsBytes(bytes, flush: true);
    }

    _database = await openDatabase(
      databaseFile.path,
      version: 1,
      singleInstance: true,
    );
    await _database!.execute(
      'DELETE FROM FAVORITE WHERE rowid NOT IN '
      '(SELECT MIN(rowid) FROM FAVORITE GROUP BY network, name)',
    );
    await _database!.execute(
      'CREATE UNIQUE INDEX IF NOT EXISTS favorite_network_name '
      'ON FAVORITE(network, name)',
    );
    // Admin-synced catalog state (created on top of the bundled seed DB,
    // so existing installs keep working without a database reset).
    await _database!.execute(
      'CREATE TABLE IF NOT EXISTS SYNC_META (key TEXT PRIMARY KEY, value TEXT)',
    );
    await _database!.execute(
      'CREATE TABLE IF NOT EXISTS SYNC_CATEGORIES '
      '(offer INTEGER, name TEXT, pic TEXT, network INTEGER)',
    );
    await _database!.execute(
      'CREATE TABLE IF NOT EXISTS SYNC_CODES '
      '(network INTEGER PRIMARY KEY, codes TEXT)',
    );
    await _applyStoredServiceCodes();
  }

  Future<void> _applyStoredServiceCodes() async {
    final rows = await _database!.query('SYNC_CODES');
    if (rows.isEmpty) return;
    final overrides = <int, List<String>>{};
    for (final row in rows) {
      final networkId = _asInt(row['network']);
      final raw = row['codes']?.toString() ?? '';
      if (networkId == null || raw.isEmpty) continue;
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          overrides[networkId] = [
            for (final code in decoded) code.toString(),
          ];
        }
      } catch (_) {
        // Corrupt stored row: keep the bundled defaults for this network.
      }
    }
    if (overrides.isNotEmpty) {
      MobileNetwork.applyServiceCodeOverrides(overrides);
    }
  }

  Future<int> _storedCatalogVersion() async {
    final rows = await _database!.query(
      'SYNC_META',
      columns: const ['value'],
      where: 'key = ?',
      whereArgs: const ['packages_version'],
      limit: 1,
    );
    if (rows.isEmpty) return 0;
    return _asInt(rows.first['value']) ?? 0;
  }

  Database get _db {
    final database = _database;
    if (database == null) {
      throw StateError('The package database has not been initialized.');
    }
    return database;
  }

  @override
  Future<List<OfferCategory>> getCategories(int networkId) async {
    // Admin-synced categories win once a catalog sync has happened;
    // the bundled defaults remain the offline fallback.
    final rows = await _db.query(
      'SYNC_CATEGORIES',
      columns: const ['offer', 'name', 'pic'],
      where: 'network = ?',
      whereArgs: [networkId],
      orderBy: 'offer',
    );
    if (rows.isEmpty) return OfferCategory.forNetwork(networkId);

    final categories = <OfferCategory>[
      for (final row in rows)
        OfferCategory(
          id: _asInt(row['offer']) ?? 0,
          name: _asString(row['name']),
          iconName: _asNullableString(row['pic']) ?? 'other',
          networkId: networkId,
          kind: OfferCategoryKind.package,
        ),
    ]..removeWhere((category) => category.id <= 0);
    if (categories.isEmpty) return OfferCategory.forNetwork(networkId);

    // The Favorite Offers entry is virtual (favorites live in their own
    // table), exactly as in the bundled defaults.
    categories.add(
      OfferCategory(
        id: categories.last.id + 1,
        name: 'Favorite Offers',
        iconName: 'fav',
        networkId: networkId,
        kind: OfferCategoryKind.favorite,
      ),
    );
    return categories;
  }

  @override
  Future<PackageSyncResult> syncPackages({bool force = false}) async {
    var storedVersion = 0;
    try {
      storedVersion = await _storedCatalogVersion();
      final dio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 30),
          sendTimeout: const Duration(seconds: 15),
        ),
      );
      final base = BackendConfig.baseUrl;

      final manifestResponse = await dio.get<dynamic>(
        '$base/api/packages/manifest',
      );
      final manifest = _asMap(manifestResponse.data);
      if (manifest['success'] != true) {
        throw StateError('Catalog manifest unavailable.');
      }
      final latestVersion = _asInt(manifest['version']) ?? 0;
      if (latestVersion <= 0) {
        return PackageSyncResult(
          updated: false,
          version: storedVersion,
          message: 'No published catalog on the server yet.',
        );
      }
      if (!force && storedVersion >= latestVersion) {
        return PackageSyncResult(
          updated: false,
          version: storedVersion,
          message: 'Packages are up to date (v$storedVersion).',
        );
      }

      final syncResponse = await dio.get<dynamic>(
        '$base/api/packages/sync',
        queryParameters: {'version': storedVersion},
      );
      final body = _asMap(syncResponse.data);
      if (body['success'] != true) {
        throw StateError('Catalog sync unavailable.');
      }
      if (body['upToDate'] == true) {
        return PackageSyncResult(
          updated: false,
          version: storedVersion,
          message: 'Packages are up to date (v$storedVersion).',
        );
      }

      final remoteVersion = _asInt(body['version']) ?? 0;
      final packages = body['packages'];
      if (remoteVersion <= 0 || packages is! List || packages.isEmpty) {
        throw StateError('Catalog sync returned no packages.');
      }
      final categories = body['categories'] is List
          ? body['categories'] as List
          : const [];
      final networks = body['networks'] is List ? body['networks'] as List : const [];

      await _db.transaction((txn) async {
        await txn.delete('PACKAGES');
        final batch = txn.batch();
        for (final entry in packages.whereType<Map>()) {
          final pkg = Map<String, dynamic>.from(entry);
          batch.insert('PACKAGES', {
            'name': _asNullableString(pkg['name']),
            'onnet': _asNullableString(pkg['onnet']),
            'offnet': _asNullableString(pkg['offnet']),
            'sms': _asNullableString(pkg['sms']),
            'mbs': _asNullableString(pkg['mbs']),
            'validity': pkg['validity'],
            'price': _asNullableString(pkg['price']),
            'send': _asNullableString(pkg['send']),
            'activate': _asNullableString(pkg['activate']),
            'deactivate': _asNullableString(pkg['deactivate']),
            'detail': _asNullableString(pkg['detail']),
            'pic': _asNullableString(pkg['pic']),
            'offer': _asInt(pkg['offerId']),
            'network': _asInt(pkg['networkId'])?.toString(),
          });
        }
        await batch.commit(noResult: true);

        await txn.delete('SYNC_CATEGORIES');
        for (final entry in categories.whereType<Map>()) {
          final category = Map<String, dynamic>.from(entry);
          await txn.insert('SYNC_CATEGORIES', {
            'offer': _asInt(category['offerId']),
            'name': _asNullableString(category['name']),
            'pic': _asNullableString(category['iconName']),
            'network': _asInt(category['networkId']),
          });
        }

        await txn.delete('SYNC_CODES');
        for (final entry in networks.whereType<Map>()) {
          final network = Map<String, dynamic>.from(entry);
          final networkId = _asInt(network['networkId']);
          final codes = network['serviceCodes'];
          if (networkId == null || codes is! List || codes.isEmpty) continue;
          await txn.insert('SYNC_CODES', {
            'network': networkId,
            'codes': jsonEncode([
              for (final code in codes) code.toString(),
            ]),
          });
        }

        await _setMeta(txn, 'packages_version', remoteVersion.toString());
        await _setMeta(txn, 'packages_hash', body['hash']?.toString() ?? '');
        await _setMeta(
          txn,
          'packages_synced_at',
          DateTime.now().toIso8601String(),
        );
      });

      await _applyStoredServiceCodes();
      return PackageSyncResult(
        updated: true,
        version: remoteVersion,
        message:
            'Packages updated to v$remoteVersion '
            '(${packages.length} offers).',
      );
    } catch (_) {
      return PackageSyncResult(
        updated: false,
        version: storedVersion,
        message: 'Package update failed. Check your internet and try again.',
      );
    }
  }

  Future<void> _setMeta(Transaction txn, String key, String value) {
    return txn.insert('SYNC_META', {
      'key': key,
      'value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Map<String, dynamic> _asMap(dynamic data) {
    if (data is Map) return Map<String, dynamic>.from(data);
    return <String, dynamic>{};
  }

  @override
  Future<List<NetworkPackage>> getPackages({
    required int networkId,
    required int offerId,
  }) async {
    final rows = await _db.query(
      'PACKAGES',
      columns: _packageColumns,
      where: 'network = ? AND offer = ?',
      whereArgs: [networkId.toString(), offerId.toString()],
      orderBy: 'VALIDITY',
    );
    return rows.map(_packageFromRow).toList(growable: false);
  }

  @override
  Future<List<NetworkPackage>> getFavorites(int networkId) async {
    final rows = await _db.query(
      'FAVORITE',
      columns: _packageColumns,
      where: 'network = ?',
      whereArgs: [networkId.toString()],
    );
    return rows.map(_packageFromRow).toList(growable: false);
  }

  @override
  Future<bool> isFavorite(NetworkPackage package) async {
    final rows = await _db.query(
      'FAVORITE',
      columns: const ['name'],
      where: 'network = ? AND name = ?',
      whereArgs: [package.networkId?.toString(), package.name],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  @override
  Future<bool> addFavorite(NetworkPackage package) async {
    if (await isFavorite(package)) {
      return false;
    }

    final id = await _db.insert('FAVORITE', {
      'name': package.name,
      'onnet': package.onNet,
      'offnet': package.offNet,
      'sms': package.sms,
      'mbs': package.data,
      'validity': package.validity,
      'price': package.price,
      'send': package.sendCode,
      'activate': package.activateCode,
      'deactivate': package.deactivateCode,
      'detail': package.detail,
      'pic': package.picture,
      'offer': package.offerId,
      'network': package.networkId,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
    return id != 0;
  }

  @override
  Future<void> clearFavorites(int networkId) async {
    await _db.delete(
      'FAVORITE',
      where: 'network = ?',
      whereArgs: [networkId.toString()],
    );
  }

  @override
  Future<void> close() async {
    await _database?.close();
    _database = null;
  }

  NetworkPackage _packageFromRow(Map<String, Object?> row) {
    return NetworkPackage(
      id: _asInt(row['no']) ?? 0,
      name: _asString(row['name']),
      onNet: _asNullableString(row['onnet']),
      offNet: _asNullableString(row['offnet']),
      sms: _asNullableString(row['sms']),
      data: _asNullableString(row['mbs']),
      validity: _asNullableString(row['validity']),
      price: _asNullableString(row['price']),
      sendCode: _asNullableString(row['send']),
      activateCode: _asNullableString(row['activate']),
      deactivateCode: _asNullableString(row['deactivate']),
      detail: _asNullableString(row['detail']),
      picture: _asNullableString(row['pic']),
      offerId: _asInt(row['offer']),
      networkId: _asInt(row['network']),
    );
  }

  static int? _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }

  static String _asString(Object? value) => value?.toString() ?? '';

  static String? _asNullableString(Object? value) => value?.toString();
}
