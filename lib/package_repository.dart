import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import 'models.dart';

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
    return OfferCategory.forNetwork(networkId);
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
