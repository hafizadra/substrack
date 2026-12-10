// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $CategoriesTable extends Categories
    with TableInfo<$CategoriesTable, CategoryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CategoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 50,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
    'icon',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _colorMeta = const VerificationMeta('color');
  @override
  late final GeneratedColumn<String> color = GeneratedColumn<String>(
    'color',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, icon, color];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'categories';
  @override
  VerificationContext validateIntegrity(
    Insertable<CategoryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('icon')) {
      context.handle(
        _iconMeta,
        icon.isAcceptableOrUnknown(data['icon']!, _iconMeta),
      );
    } else if (isInserting) {
      context.missing(_iconMeta);
    }
    if (data.containsKey('color')) {
      context.handle(
        _colorMeta,
        color.isAcceptableOrUnknown(data['color']!, _colorMeta),
      );
    } else if (isInserting) {
      context.missing(_colorMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CategoryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CategoryRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      icon: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon'],
      )!,
      color: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color'],
      )!,
    );
  }

  @override
  $CategoriesTable createAlias(String alias) {
    return $CategoriesTable(attachedDatabase, alias);
  }
}

class CategoryRow extends DataClass implements Insertable<CategoryRow> {
  final int id;
  final String name;

  /// Nama ikon Material, contoh `movie`.
  final String icon;

  /// Warna hex, contoh `#4F46E5`.
  final String color;
  const CategoryRow({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['icon'] = Variable<String>(icon);
    map['color'] = Variable<String>(color);
    return map;
  }

  CategoriesCompanion toCompanion(bool nullToAbsent) {
    return CategoriesCompanion(
      id: Value(id),
      name: Value(name),
      icon: Value(icon),
      color: Value(color),
    );
  }

  factory CategoryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CategoryRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      icon: serializer.fromJson<String>(json['icon']),
      color: serializer.fromJson<String>(json['color']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'icon': serializer.toJson<String>(icon),
      'color': serializer.toJson<String>(color),
    };
  }

  CategoryRow copyWith({int? id, String? name, String? icon, String? color}) =>
      CategoryRow(
        id: id ?? this.id,
        name: name ?? this.name,
        icon: icon ?? this.icon,
        color: color ?? this.color,
      );
  CategoryRow copyWithCompanion(CategoriesCompanion data) {
    return CategoryRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      icon: data.icon.present ? data.icon.value : this.icon,
      color: data.color.present ? data.color.value : this.color,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CategoryRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('icon: $icon, ')
          ..write('color: $color')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, icon, color);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CategoryRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.icon == this.icon &&
          other.color == this.color);
}

class CategoriesCompanion extends UpdateCompanion<CategoryRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> icon;
  final Value<String> color;
  const CategoriesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.icon = const Value.absent(),
    this.color = const Value.absent(),
  });
  CategoriesCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required String icon,
    required String color,
  }) : name = Value(name),
       icon = Value(icon),
       color = Value(color);
  static Insertable<CategoryRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? icon,
    Expression<String>? color,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (icon != null) 'icon': icon,
      if (color != null) 'color': color,
    });
  }

  CategoriesCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? icon,
    Value<String>? color,
  }) {
    return CategoriesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      color: color ?? this.color,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (color.present) {
      map['color'] = Variable<String>(color.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CategoriesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('icon: $icon, ')
          ..write('color: $color')
          ..write(')'))
        .toString();
  }
}

class $CatalogServicesTable extends CatalogServices
    with TableInfo<$CatalogServicesTable, CatalogServiceRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CatalogServicesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 100,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<int> categoryId = GeneratedColumn<int>(
    'category_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES categories (id) ON DELETE RESTRICT',
    ),
  );
  static const VerificationMeta _logoAssetMeta = const VerificationMeta(
    'logoAsset',
  );
  @override
  late final GeneratedColumn<String> logoAsset = GeneratedColumn<String>(
    'logo_asset',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _cancellationUrlMeta = const VerificationMeta(
    'cancellationUrl',
  );
  @override
  late final GeneratedColumn<String> cancellationUrl = GeneratedColumn<String>(
    'cancellation_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    categoryId,
    logoAsset,
    cancellationUrl,
    isActive,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'catalog_services';
  @override
  VerificationContext validateIntegrity(
    Insertable<CatalogServiceRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryIdMeta);
    }
    if (data.containsKey('logo_asset')) {
      context.handle(
        _logoAssetMeta,
        logoAsset.isAcceptableOrUnknown(data['logo_asset']!, _logoAssetMeta),
      );
    }
    if (data.containsKey('cancellation_url')) {
      context.handle(
        _cancellationUrlMeta,
        cancellationUrl.isAcceptableOrUnknown(
          data['cancellation_url']!,
          _cancellationUrlMeta,
        ),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CatalogServiceRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CatalogServiceRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}category_id'],
      )!,
      logoAsset: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}logo_asset'],
      ),
      cancellationUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cancellation_url'],
      ),
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
    );
  }

  @override
  $CatalogServicesTable createAlias(String alias) {
    return $CatalogServicesTable(attachedDatabase, alias);
  }
}

class CatalogServiceRow extends DataClass
    implements Insertable<CatalogServiceRow> {
  final int id;
  final String name;

  /// Kategori yang masih dipakai katalog tidak boleh dihapus.
  final int categoryId;
  final String? logoAsset;

  /// Tautan pembatalan (US-13, rilis 3).
  final String? cancellationUrl;

  /// `false` = dinonaktifkan admin (US-14), bukan dihapus.
  final bool isActive;
  const CatalogServiceRow({
    required this.id,
    required this.name,
    required this.categoryId,
    this.logoAsset,
    this.cancellationUrl,
    required this.isActive,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['category_id'] = Variable<int>(categoryId);
    if (!nullToAbsent || logoAsset != null) {
      map['logo_asset'] = Variable<String>(logoAsset);
    }
    if (!nullToAbsent || cancellationUrl != null) {
      map['cancellation_url'] = Variable<String>(cancellationUrl);
    }
    map['is_active'] = Variable<bool>(isActive);
    return map;
  }

  CatalogServicesCompanion toCompanion(bool nullToAbsent) {
    return CatalogServicesCompanion(
      id: Value(id),
      name: Value(name),
      categoryId: Value(categoryId),
      logoAsset: logoAsset == null && nullToAbsent
          ? const Value.absent()
          : Value(logoAsset),
      cancellationUrl: cancellationUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(cancellationUrl),
      isActive: Value(isActive),
    );
  }

  factory CatalogServiceRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CatalogServiceRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      categoryId: serializer.fromJson<int>(json['categoryId']),
      logoAsset: serializer.fromJson<String?>(json['logoAsset']),
      cancellationUrl: serializer.fromJson<String?>(json['cancellationUrl']),
      isActive: serializer.fromJson<bool>(json['isActive']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'categoryId': serializer.toJson<int>(categoryId),
      'logoAsset': serializer.toJson<String?>(logoAsset),
      'cancellationUrl': serializer.toJson<String?>(cancellationUrl),
      'isActive': serializer.toJson<bool>(isActive),
    };
  }

  CatalogServiceRow copyWith({
    int? id,
    String? name,
    int? categoryId,
    Value<String?> logoAsset = const Value.absent(),
    Value<String?> cancellationUrl = const Value.absent(),
    bool? isActive,
  }) => CatalogServiceRow(
    id: id ?? this.id,
    name: name ?? this.name,
    categoryId: categoryId ?? this.categoryId,
    logoAsset: logoAsset.present ? logoAsset.value : this.logoAsset,
    cancellationUrl: cancellationUrl.present
        ? cancellationUrl.value
        : this.cancellationUrl,
    isActive: isActive ?? this.isActive,
  );
  CatalogServiceRow copyWithCompanion(CatalogServicesCompanion data) {
    return CatalogServiceRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      logoAsset: data.logoAsset.present ? data.logoAsset.value : this.logoAsset,
      cancellationUrl: data.cancellationUrl.present
          ? data.cancellationUrl.value
          : this.cancellationUrl,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CatalogServiceRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('categoryId: $categoryId, ')
          ..write('logoAsset: $logoAsset, ')
          ..write('cancellationUrl: $cancellationUrl, ')
          ..write('isActive: $isActive')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, name, categoryId, logoAsset, cancellationUrl, isActive);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CatalogServiceRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.categoryId == this.categoryId &&
          other.logoAsset == this.logoAsset &&
          other.cancellationUrl == this.cancellationUrl &&
          other.isActive == this.isActive);
}

class CatalogServicesCompanion extends UpdateCompanion<CatalogServiceRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<int> categoryId;
  final Value<String?> logoAsset;
  final Value<String?> cancellationUrl;
  final Value<bool> isActive;
  const CatalogServicesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.logoAsset = const Value.absent(),
    this.cancellationUrl = const Value.absent(),
    this.isActive = const Value.absent(),
  });
  CatalogServicesCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required int categoryId,
    this.logoAsset = const Value.absent(),
    this.cancellationUrl = const Value.absent(),
    this.isActive = const Value.absent(),
  }) : name = Value(name),
       categoryId = Value(categoryId);
  static Insertable<CatalogServiceRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<int>? categoryId,
    Expression<String>? logoAsset,
    Expression<String>? cancellationUrl,
    Expression<bool>? isActive,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (categoryId != null) 'category_id': categoryId,
      if (logoAsset != null) 'logo_asset': logoAsset,
      if (cancellationUrl != null) 'cancellation_url': cancellationUrl,
      if (isActive != null) 'is_active': isActive,
    });
  }

  CatalogServicesCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<int>? categoryId,
    Value<String?>? logoAsset,
    Value<String?>? cancellationUrl,
    Value<bool>? isActive,
  }) {
    return CatalogServicesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      categoryId: categoryId ?? this.categoryId,
      logoAsset: logoAsset ?? this.logoAsset,
      cancellationUrl: cancellationUrl ?? this.cancellationUrl,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<int>(categoryId.value);
    }
    if (logoAsset.present) {
      map['logo_asset'] = Variable<String>(logoAsset.value);
    }
    if (cancellationUrl.present) {
      map['cancellation_url'] = Variable<String>(cancellationUrl.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CatalogServicesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('categoryId: $categoryId, ')
          ..write('logoAsset: $logoAsset, ')
          ..write('cancellationUrl: $cancellationUrl, ')
          ..write('isActive: $isActive')
          ..write(')'))
        .toString();
  }
}

class $SubscriptionsTable extends Subscriptions
    with TableInfo<$SubscriptionsTable, SubscriptionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SubscriptionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _remoteIdMeta = const VerificationMeta(
    'remoteId',
  );
  @override
  late final GeneratedColumn<int> remoteId = GeneratedColumn<int>(
    'remote_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    check: () =>
        ComparableExpr(StringExpressionOperators(name).trim().length)
            .isBetweenValues(1, 100),
    additionalChecks: GeneratedColumn.checkTextLength(
      minTextLength: 1,
      maxTextLength: 100,
    ),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _priceIdrMeta = const VerificationMeta(
    'priceIdr',
  );
  @override
  late final GeneratedColumn<int> priceIdr = GeneratedColumn<int>(
    'price_idr',
    aliasedName,
    false,
    check: () => ComparableExpr(priceIdr).isBetweenValues(1, 100000000),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<BillingPeriod, String>
  billingPeriod = GeneratedColumn<String>(
    'billing_period',
    aliasedName,
    false,
    check: () => billingPeriod.isIn(BillingPeriod.values.map((p) => p.name)),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<BillingPeriod>($SubscriptionsTable.$converterbillingPeriod);
  static const VerificationMeta _billingDayMeta = const VerificationMeta(
    'billingDay',
  );
  @override
  late final GeneratedColumn<int> billingDay = GeneratedColumn<int>(
    'billing_day',
    aliasedName,
    false,
    check: () => ComparableExpr(billingDay).isBetweenValues(1, 31),
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _billingMonthMeta = const VerificationMeta(
    'billingMonth',
  );
  @override
  late final GeneratedColumn<int> billingMonth = GeneratedColumn<int>(
    'billing_month',
    aliasedName,
    true,
    check: () => ComparableExpr(billingMonth).isBetweenValues(1, 12),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nextPaymentDateMeta = const VerificationMeta(
    'nextPaymentDate',
  );
  @override
  late final GeneratedColumn<String> nextPaymentDate = GeneratedColumn<String>(
    'next_payment_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<SubscriptionStatus, String>
  status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    check: () => status.isIn(SubscriptionStatus.values.map((s) => s.name)),
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<SubscriptionStatus>($SubscriptionsTable.$converterstatus);
  static const VerificationMeta _statusChangedAtMeta = const VerificationMeta(
    'statusChangedAt',
  );
  @override
  late final GeneratedColumn<String> statusChangedAt = GeneratedColumn<String>(
    'status_changed_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<int> categoryId = GeneratedColumn<int>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES categories (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _catalogServiceIdMeta = const VerificationMeta(
    'catalogServiceId',
  );
  @override
  late final GeneratedColumn<int> catalogServiceId = GeneratedColumn<int>(
    'catalog_service_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES catalog_services (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _reminderDaysBeforeMeta =
      const VerificationMeta('reminderDaysBefore');
  @override
  late final GeneratedColumn<int> reminderDaysBefore = GeneratedColumn<int>(
    'reminder_days_before',
    aliasedName,
    true,
    check: () => reminderDaysBefore.isIn(const [1, 3, 7]),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(3),
  );
  static const VerificationMeta _trialStartDateMeta = const VerificationMeta(
    'trialStartDate',
  );
  @override
  late final GeneratedColumn<String> trialStartDate = GeneratedColumn<String>(
    'trial_start_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _trialEndDateMeta = const VerificationMeta(
    'trialEndDate',
  );
  @override
  late final GeneratedColumn<String> trialEndDate = GeneratedColumn<String>(
    'trial_end_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _priceAfterTrialIdrMeta =
      const VerificationMeta('priceAfterTrialIdr');
  @override
  late final GeneratedColumn<int> priceAfterTrialIdr = GeneratedColumn<int>(
    'price_after_trial_idr',
    aliasedName,
    true,
    check: () =>
        ComparableExpr(priceAfterTrialIdr).isBetweenValues(1, 100000000),
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isConvertedMeta = const VerificationMeta(
    'isConverted',
  );
  @override
  late final GeneratedColumn<bool> isConverted = GeneratedColumn<bool>(
    'is_converted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_converted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _clientRefMeta = const VerificationMeta(
    'clientRef',
  );
  @override
  late final GeneratedColumn<String> clientRef = GeneratedColumn<String>(
    'client_ref',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    clientDefault: generateClientRef,
  );
  static const VerificationMeta _remoteVersionMeta = const VerificationMeta(
    'remoteVersion',
  );
  @override
  late final GeneratedColumn<int> remoteVersion = GeneratedColumn<int>(
    'remote_version',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<SyncState, String> syncState =
      GeneratedColumn<String>(
        'sync_state',
        aliasedName,
        false,
        check: () => syncState.isIn(SyncState.values.map((s) => s.name)),
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: Constant(SyncState.pendingCreate.name),
      ).withConverter<SyncState>($SubscriptionsTable.$convertersyncState);
  static const VerificationMeta _syncErrorMeta = const VerificationMeta(
    'syncError',
  );
  @override
  late final GeneratedColumn<String> syncError = GeneratedColumn<String>(
    'sync_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    remoteId,
    name,
    priceIdr,
    billingPeriod,
    billingDay,
    billingMonth,
    nextPaymentDate,
    status,
    statusChangedAt,
    categoryId,
    catalogServiceId,
    reminderDaysBefore,
    trialStartDate,
    trialEndDate,
    priceAfterTrialIdr,
    isConverted,
    createdAt,
    updatedAt,
    clientRef,
    remoteVersion,
    syncState,
    syncError,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'subscriptions';
  @override
  VerificationContext validateIntegrity(
    Insertable<SubscriptionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('remote_id')) {
      context.handle(
        _remoteIdMeta,
        remoteId.isAcceptableOrUnknown(data['remote_id']!, _remoteIdMeta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('price_idr')) {
      context.handle(
        _priceIdrMeta,
        priceIdr.isAcceptableOrUnknown(data['price_idr']!, _priceIdrMeta),
      );
    } else if (isInserting) {
      context.missing(_priceIdrMeta);
    }
    if (data.containsKey('billing_day')) {
      context.handle(
        _billingDayMeta,
        billingDay.isAcceptableOrUnknown(data['billing_day']!, _billingDayMeta),
      );
    } else if (isInserting) {
      context.missing(_billingDayMeta);
    }
    if (data.containsKey('billing_month')) {
      context.handle(
        _billingMonthMeta,
        billingMonth.isAcceptableOrUnknown(
          data['billing_month']!,
          _billingMonthMeta,
        ),
      );
    }
    if (data.containsKey('next_payment_date')) {
      context.handle(
        _nextPaymentDateMeta,
        nextPaymentDate.isAcceptableOrUnknown(
          data['next_payment_date']!,
          _nextPaymentDateMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_nextPaymentDateMeta);
    }
    if (data.containsKey('status_changed_at')) {
      context.handle(
        _statusChangedAtMeta,
        statusChangedAt.isAcceptableOrUnknown(
          data['status_changed_at']!,
          _statusChangedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_statusChangedAtMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    }
    if (data.containsKey('catalog_service_id')) {
      context.handle(
        _catalogServiceIdMeta,
        catalogServiceId.isAcceptableOrUnknown(
          data['catalog_service_id']!,
          _catalogServiceIdMeta,
        ),
      );
    }
    if (data.containsKey('reminder_days_before')) {
      context.handle(
        _reminderDaysBeforeMeta,
        reminderDaysBefore.isAcceptableOrUnknown(
          data['reminder_days_before']!,
          _reminderDaysBeforeMeta,
        ),
      );
    }
    if (data.containsKey('trial_start_date')) {
      context.handle(
        _trialStartDateMeta,
        trialStartDate.isAcceptableOrUnknown(
          data['trial_start_date']!,
          _trialStartDateMeta,
        ),
      );
    }
    if (data.containsKey('trial_end_date')) {
      context.handle(
        _trialEndDateMeta,
        trialEndDate.isAcceptableOrUnknown(
          data['trial_end_date']!,
          _trialEndDateMeta,
        ),
      );
    }
    if (data.containsKey('price_after_trial_idr')) {
      context.handle(
        _priceAfterTrialIdrMeta,
        priceAfterTrialIdr.isAcceptableOrUnknown(
          data['price_after_trial_idr']!,
          _priceAfterTrialIdrMeta,
        ),
      );
    }
    if (data.containsKey('is_converted')) {
      context.handle(
        _isConvertedMeta,
        isConverted.isAcceptableOrUnknown(
          data['is_converted']!,
          _isConvertedMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('client_ref')) {
      context.handle(
        _clientRefMeta,
        clientRef.isAcceptableOrUnknown(data['client_ref']!, _clientRefMeta),
      );
    }
    if (data.containsKey('remote_version')) {
      context.handle(
        _remoteVersionMeta,
        remoteVersion.isAcceptableOrUnknown(
          data['remote_version']!,
          _remoteVersionMeta,
        ),
      );
    }
    if (data.containsKey('sync_error')) {
      context.handle(
        _syncErrorMeta,
        syncError.isAcceptableOrUnknown(data['sync_error']!, _syncErrorMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SubscriptionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SubscriptionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      remoteId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}remote_id'],
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      priceIdr: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}price_idr'],
      )!,
      billingPeriod: $SubscriptionsTable.$converterbillingPeriod.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}billing_period'],
        )!,
      ),
      billingDay: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}billing_day'],
      )!,
      billingMonth: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}billing_month'],
      ),
      nextPaymentDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}next_payment_date'],
      )!,
      status: $SubscriptionsTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
      statusChangedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status_changed_at'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}category_id'],
      ),
      catalogServiceId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}catalog_service_id'],
      ),
      reminderDaysBefore: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}reminder_days_before'],
      ),
      trialStartDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}trial_start_date'],
      ),
      trialEndDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}trial_end_date'],
      ),
      priceAfterTrialIdr: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}price_after_trial_idr'],
      ),
      isConverted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_converted'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      clientRef: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}client_ref'],
      )!,
      remoteVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}remote_version'],
      ),
      syncState: $SubscriptionsTable.$convertersyncState.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}sync_state'],
        )!,
      ),
      syncError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_error'],
      ),
    );
  }

  @override
  $SubscriptionsTable createAlias(String alias) {
    return $SubscriptionsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<BillingPeriod, String, String>
  $converterbillingPeriod = const EnumNameConverter<BillingPeriod>(
    BillingPeriod.values,
  );
  static JsonTypeConverter2<SubscriptionStatus, String, String>
  $converterstatus = const EnumNameConverter<SubscriptionStatus>(
    SubscriptionStatus.values,
  );
  static JsonTypeConverter2<SyncState, String, String> $convertersyncState =
      const EnumNameConverter<SyncState>(SyncState.values);
}

class SubscriptionRow extends DataClass implements Insertable<SubscriptionRow> {
  final int id;

  /// ID di server; diisi tahap 2.
  final int? remoteId;
  final String name;

  /// BR-08.
  final int priceIdr;
  final BillingPeriod billingPeriod;

  /// BR-03.
  final int billingDay;

  /// Hanya untuk YEARLY (dijaga di domain, BR-03).
  final int? billingMonth;
  final String nextPaymentDate;
  final SubscriptionStatus status;

  /// BR-09.
  final String statusChangedAt;

  /// `null` = Tanpa Kategori.
  final int? categoryId;
  final int? catalogServiceId;

  /// `null` = pengingat mati (BR-04); nilai sama dengan
  /// `ReminderPlanner.allowedDays`.
  final int? reminderDaysBefore;

  /// BR-06.
  final String? trialStartDate;
  final String? trialEndDate;
  final int? priceAfterTrialIdr;
  final bool isConverted;

  /// Disimpan Drift sebagai detik Unix (tanpa milidetik).
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Penanda acak buatan HP, unik (indeks `subscriptions_client_ref`).
  /// `clientDefault` diisi Dart saat insert, jadi tidak ada bawaan di SQL.
  final String clientRef;

  /// `version` server terakhir yang diketahui; `null` = belum pernah terkirim.
  final int? remoteVersion;
  final SyncState syncState;

  /// Pesan 400 dari server untuk baris `failed`.
  final String? syncError;
  const SubscriptionRow({
    required this.id,
    this.remoteId,
    required this.name,
    required this.priceIdr,
    required this.billingPeriod,
    required this.billingDay,
    this.billingMonth,
    required this.nextPaymentDate,
    required this.status,
    required this.statusChangedAt,
    this.categoryId,
    this.catalogServiceId,
    this.reminderDaysBefore,
    this.trialStartDate,
    this.trialEndDate,
    this.priceAfterTrialIdr,
    required this.isConverted,
    required this.createdAt,
    required this.updatedAt,
    required this.clientRef,
    this.remoteVersion,
    required this.syncState,
    this.syncError,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || remoteId != null) {
      map['remote_id'] = Variable<int>(remoteId);
    }
    map['name'] = Variable<String>(name);
    map['price_idr'] = Variable<int>(priceIdr);
    {
      map['billing_period'] = Variable<String>(
        $SubscriptionsTable.$converterbillingPeriod.toSql(billingPeriod),
      );
    }
    map['billing_day'] = Variable<int>(billingDay);
    if (!nullToAbsent || billingMonth != null) {
      map['billing_month'] = Variable<int>(billingMonth);
    }
    map['next_payment_date'] = Variable<String>(nextPaymentDate);
    {
      map['status'] = Variable<String>(
        $SubscriptionsTable.$converterstatus.toSql(status),
      );
    }
    map['status_changed_at'] = Variable<String>(statusChangedAt);
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<int>(categoryId);
    }
    if (!nullToAbsent || catalogServiceId != null) {
      map['catalog_service_id'] = Variable<int>(catalogServiceId);
    }
    if (!nullToAbsent || reminderDaysBefore != null) {
      map['reminder_days_before'] = Variable<int>(reminderDaysBefore);
    }
    if (!nullToAbsent || trialStartDate != null) {
      map['trial_start_date'] = Variable<String>(trialStartDate);
    }
    if (!nullToAbsent || trialEndDate != null) {
      map['trial_end_date'] = Variable<String>(trialEndDate);
    }
    if (!nullToAbsent || priceAfterTrialIdr != null) {
      map['price_after_trial_idr'] = Variable<int>(priceAfterTrialIdr);
    }
    map['is_converted'] = Variable<bool>(isConverted);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    map['client_ref'] = Variable<String>(clientRef);
    if (!nullToAbsent || remoteVersion != null) {
      map['remote_version'] = Variable<int>(remoteVersion);
    }
    {
      map['sync_state'] = Variable<String>(
        $SubscriptionsTable.$convertersyncState.toSql(syncState),
      );
    }
    if (!nullToAbsent || syncError != null) {
      map['sync_error'] = Variable<String>(syncError);
    }
    return map;
  }

  SubscriptionsCompanion toCompanion(bool nullToAbsent) {
    return SubscriptionsCompanion(
      id: Value(id),
      remoteId: remoteId == null && nullToAbsent
          ? const Value.absent()
          : Value(remoteId),
      name: Value(name),
      priceIdr: Value(priceIdr),
      billingPeriod: Value(billingPeriod),
      billingDay: Value(billingDay),
      billingMonth: billingMonth == null && nullToAbsent
          ? const Value.absent()
          : Value(billingMonth),
      nextPaymentDate: Value(nextPaymentDate),
      status: Value(status),
      statusChangedAt: Value(statusChangedAt),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      catalogServiceId: catalogServiceId == null && nullToAbsent
          ? const Value.absent()
          : Value(catalogServiceId),
      reminderDaysBefore: reminderDaysBefore == null && nullToAbsent
          ? const Value.absent()
          : Value(reminderDaysBefore),
      trialStartDate: trialStartDate == null && nullToAbsent
          ? const Value.absent()
          : Value(trialStartDate),
      trialEndDate: trialEndDate == null && nullToAbsent
          ? const Value.absent()
          : Value(trialEndDate),
      priceAfterTrialIdr: priceAfterTrialIdr == null && nullToAbsent
          ? const Value.absent()
          : Value(priceAfterTrialIdr),
      isConverted: Value(isConverted),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      clientRef: Value(clientRef),
      remoteVersion: remoteVersion == null && nullToAbsent
          ? const Value.absent()
          : Value(remoteVersion),
      syncState: Value(syncState),
      syncError: syncError == null && nullToAbsent
          ? const Value.absent()
          : Value(syncError),
    );
  }

  factory SubscriptionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SubscriptionRow(
      id: serializer.fromJson<int>(json['id']),
      remoteId: serializer.fromJson<int?>(json['remoteId']),
      name: serializer.fromJson<String>(json['name']),
      priceIdr: serializer.fromJson<int>(json['priceIdr']),
      billingPeriod: $SubscriptionsTable.$converterbillingPeriod.fromJson(
        serializer.fromJson<String>(json['billingPeriod']),
      ),
      billingDay: serializer.fromJson<int>(json['billingDay']),
      billingMonth: serializer.fromJson<int?>(json['billingMonth']),
      nextPaymentDate: serializer.fromJson<String>(json['nextPaymentDate']),
      status: $SubscriptionsTable.$converterstatus.fromJson(
        serializer.fromJson<String>(json['status']),
      ),
      statusChangedAt: serializer.fromJson<String>(json['statusChangedAt']),
      categoryId: serializer.fromJson<int?>(json['categoryId']),
      catalogServiceId: serializer.fromJson<int?>(json['catalogServiceId']),
      reminderDaysBefore: serializer.fromJson<int?>(json['reminderDaysBefore']),
      trialStartDate: serializer.fromJson<String?>(json['trialStartDate']),
      trialEndDate: serializer.fromJson<String?>(json['trialEndDate']),
      priceAfterTrialIdr: serializer.fromJson<int?>(json['priceAfterTrialIdr']),
      isConverted: serializer.fromJson<bool>(json['isConverted']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      clientRef: serializer.fromJson<String>(json['clientRef']),
      remoteVersion: serializer.fromJson<int?>(json['remoteVersion']),
      syncState: $SubscriptionsTable.$convertersyncState.fromJson(
        serializer.fromJson<String>(json['syncState']),
      ),
      syncError: serializer.fromJson<String?>(json['syncError']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'remoteId': serializer.toJson<int?>(remoteId),
      'name': serializer.toJson<String>(name),
      'priceIdr': serializer.toJson<int>(priceIdr),
      'billingPeriod': serializer.toJson<String>(
        $SubscriptionsTable.$converterbillingPeriod.toJson(billingPeriod),
      ),
      'billingDay': serializer.toJson<int>(billingDay),
      'billingMonth': serializer.toJson<int?>(billingMonth),
      'nextPaymentDate': serializer.toJson<String>(nextPaymentDate),
      'status': serializer.toJson<String>(
        $SubscriptionsTable.$converterstatus.toJson(status),
      ),
      'statusChangedAt': serializer.toJson<String>(statusChangedAt),
      'categoryId': serializer.toJson<int?>(categoryId),
      'catalogServiceId': serializer.toJson<int?>(catalogServiceId),
      'reminderDaysBefore': serializer.toJson<int?>(reminderDaysBefore),
      'trialStartDate': serializer.toJson<String?>(trialStartDate),
      'trialEndDate': serializer.toJson<String?>(trialEndDate),
      'priceAfterTrialIdr': serializer.toJson<int?>(priceAfterTrialIdr),
      'isConverted': serializer.toJson<bool>(isConverted),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'clientRef': serializer.toJson<String>(clientRef),
      'remoteVersion': serializer.toJson<int?>(remoteVersion),
      'syncState': serializer.toJson<String>(
        $SubscriptionsTable.$convertersyncState.toJson(syncState),
      ),
      'syncError': serializer.toJson<String?>(syncError),
    };
  }

  SubscriptionRow copyWith({
    int? id,
    Value<int?> remoteId = const Value.absent(),
    String? name,
    int? priceIdr,
    BillingPeriod? billingPeriod,
    int? billingDay,
    Value<int?> billingMonth = const Value.absent(),
    String? nextPaymentDate,
    SubscriptionStatus? status,
    String? statusChangedAt,
    Value<int?> categoryId = const Value.absent(),
    Value<int?> catalogServiceId = const Value.absent(),
    Value<int?> reminderDaysBefore = const Value.absent(),
    Value<String?> trialStartDate = const Value.absent(),
    Value<String?> trialEndDate = const Value.absent(),
    Value<int?> priceAfterTrialIdr = const Value.absent(),
    bool? isConverted,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? clientRef,
    Value<int?> remoteVersion = const Value.absent(),
    SyncState? syncState,
    Value<String?> syncError = const Value.absent(),
  }) => SubscriptionRow(
    id: id ?? this.id,
    remoteId: remoteId.present ? remoteId.value : this.remoteId,
    name: name ?? this.name,
    priceIdr: priceIdr ?? this.priceIdr,
    billingPeriod: billingPeriod ?? this.billingPeriod,
    billingDay: billingDay ?? this.billingDay,
    billingMonth: billingMonth.present ? billingMonth.value : this.billingMonth,
    nextPaymentDate: nextPaymentDate ?? this.nextPaymentDate,
    status: status ?? this.status,
    statusChangedAt: statusChangedAt ?? this.statusChangedAt,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    catalogServiceId: catalogServiceId.present
        ? catalogServiceId.value
        : this.catalogServiceId,
    reminderDaysBefore: reminderDaysBefore.present
        ? reminderDaysBefore.value
        : this.reminderDaysBefore,
    trialStartDate: trialStartDate.present
        ? trialStartDate.value
        : this.trialStartDate,
    trialEndDate: trialEndDate.present ? trialEndDate.value : this.trialEndDate,
    priceAfterTrialIdr: priceAfterTrialIdr.present
        ? priceAfterTrialIdr.value
        : this.priceAfterTrialIdr,
    isConverted: isConverted ?? this.isConverted,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    clientRef: clientRef ?? this.clientRef,
    remoteVersion: remoteVersion.present
        ? remoteVersion.value
        : this.remoteVersion,
    syncState: syncState ?? this.syncState,
    syncError: syncError.present ? syncError.value : this.syncError,
  );
  SubscriptionRow copyWithCompanion(SubscriptionsCompanion data) {
    return SubscriptionRow(
      id: data.id.present ? data.id.value : this.id,
      remoteId: data.remoteId.present ? data.remoteId.value : this.remoteId,
      name: data.name.present ? data.name.value : this.name,
      priceIdr: data.priceIdr.present ? data.priceIdr.value : this.priceIdr,
      billingPeriod: data.billingPeriod.present
          ? data.billingPeriod.value
          : this.billingPeriod,
      billingDay: data.billingDay.present
          ? data.billingDay.value
          : this.billingDay,
      billingMonth: data.billingMonth.present
          ? data.billingMonth.value
          : this.billingMonth,
      nextPaymentDate: data.nextPaymentDate.present
          ? data.nextPaymentDate.value
          : this.nextPaymentDate,
      status: data.status.present ? data.status.value : this.status,
      statusChangedAt: data.statusChangedAt.present
          ? data.statusChangedAt.value
          : this.statusChangedAt,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      catalogServiceId: data.catalogServiceId.present
          ? data.catalogServiceId.value
          : this.catalogServiceId,
      reminderDaysBefore: data.reminderDaysBefore.present
          ? data.reminderDaysBefore.value
          : this.reminderDaysBefore,
      trialStartDate: data.trialStartDate.present
          ? data.trialStartDate.value
          : this.trialStartDate,
      trialEndDate: data.trialEndDate.present
          ? data.trialEndDate.value
          : this.trialEndDate,
      priceAfterTrialIdr: data.priceAfterTrialIdr.present
          ? data.priceAfterTrialIdr.value
          : this.priceAfterTrialIdr,
      isConverted: data.isConverted.present
          ? data.isConverted.value
          : this.isConverted,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      clientRef: data.clientRef.present ? data.clientRef.value : this.clientRef,
      remoteVersion: data.remoteVersion.present
          ? data.remoteVersion.value
          : this.remoteVersion,
      syncState: data.syncState.present ? data.syncState.value : this.syncState,
      syncError: data.syncError.present ? data.syncError.value : this.syncError,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SubscriptionRow(')
          ..write('id: $id, ')
          ..write('remoteId: $remoteId, ')
          ..write('name: $name, ')
          ..write('priceIdr: $priceIdr, ')
          ..write('billingPeriod: $billingPeriod, ')
          ..write('billingDay: $billingDay, ')
          ..write('billingMonth: $billingMonth, ')
          ..write('nextPaymentDate: $nextPaymentDate, ')
          ..write('status: $status, ')
          ..write('statusChangedAt: $statusChangedAt, ')
          ..write('categoryId: $categoryId, ')
          ..write('catalogServiceId: $catalogServiceId, ')
          ..write('reminderDaysBefore: $reminderDaysBefore, ')
          ..write('trialStartDate: $trialStartDate, ')
          ..write('trialEndDate: $trialEndDate, ')
          ..write('priceAfterTrialIdr: $priceAfterTrialIdr, ')
          ..write('isConverted: $isConverted, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('clientRef: $clientRef, ')
          ..write('remoteVersion: $remoteVersion, ')
          ..write('syncState: $syncState, ')
          ..write('syncError: $syncError')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    remoteId,
    name,
    priceIdr,
    billingPeriod,
    billingDay,
    billingMonth,
    nextPaymentDate,
    status,
    statusChangedAt,
    categoryId,
    catalogServiceId,
    reminderDaysBefore,
    trialStartDate,
    trialEndDate,
    priceAfterTrialIdr,
    isConverted,
    createdAt,
    updatedAt,
    clientRef,
    remoteVersion,
    syncState,
    syncError,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SubscriptionRow &&
          other.id == this.id &&
          other.remoteId == this.remoteId &&
          other.name == this.name &&
          other.priceIdr == this.priceIdr &&
          other.billingPeriod == this.billingPeriod &&
          other.billingDay == this.billingDay &&
          other.billingMonth == this.billingMonth &&
          other.nextPaymentDate == this.nextPaymentDate &&
          other.status == this.status &&
          other.statusChangedAt == this.statusChangedAt &&
          other.categoryId == this.categoryId &&
          other.catalogServiceId == this.catalogServiceId &&
          other.reminderDaysBefore == this.reminderDaysBefore &&
          other.trialStartDate == this.trialStartDate &&
          other.trialEndDate == this.trialEndDate &&
          other.priceAfterTrialIdr == this.priceAfterTrialIdr &&
          other.isConverted == this.isConverted &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.clientRef == this.clientRef &&
          other.remoteVersion == this.remoteVersion &&
          other.syncState == this.syncState &&
          other.syncError == this.syncError);
}

class SubscriptionsCompanion extends UpdateCompanion<SubscriptionRow> {
  final Value<int> id;
  final Value<int?> remoteId;
  final Value<String> name;
  final Value<int> priceIdr;
  final Value<BillingPeriod> billingPeriod;
  final Value<int> billingDay;
  final Value<int?> billingMonth;
  final Value<String> nextPaymentDate;
  final Value<SubscriptionStatus> status;
  final Value<String> statusChangedAt;
  final Value<int?> categoryId;
  final Value<int?> catalogServiceId;
  final Value<int?> reminderDaysBefore;
  final Value<String?> trialStartDate;
  final Value<String?> trialEndDate;
  final Value<int?> priceAfterTrialIdr;
  final Value<bool> isConverted;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<String> clientRef;
  final Value<int?> remoteVersion;
  final Value<SyncState> syncState;
  final Value<String?> syncError;
  const SubscriptionsCompanion({
    this.id = const Value.absent(),
    this.remoteId = const Value.absent(),
    this.name = const Value.absent(),
    this.priceIdr = const Value.absent(),
    this.billingPeriod = const Value.absent(),
    this.billingDay = const Value.absent(),
    this.billingMonth = const Value.absent(),
    this.nextPaymentDate = const Value.absent(),
    this.status = const Value.absent(),
    this.statusChangedAt = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.catalogServiceId = const Value.absent(),
    this.reminderDaysBefore = const Value.absent(),
    this.trialStartDate = const Value.absent(),
    this.trialEndDate = const Value.absent(),
    this.priceAfterTrialIdr = const Value.absent(),
    this.isConverted = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.clientRef = const Value.absent(),
    this.remoteVersion = const Value.absent(),
    this.syncState = const Value.absent(),
    this.syncError = const Value.absent(),
  });
  SubscriptionsCompanion.insert({
    this.id = const Value.absent(),
    this.remoteId = const Value.absent(),
    required String name,
    required int priceIdr,
    required BillingPeriod billingPeriod,
    required int billingDay,
    this.billingMonth = const Value.absent(),
    required String nextPaymentDate,
    required SubscriptionStatus status,
    required String statusChangedAt,
    this.categoryId = const Value.absent(),
    this.catalogServiceId = const Value.absent(),
    this.reminderDaysBefore = const Value.absent(),
    this.trialStartDate = const Value.absent(),
    this.trialEndDate = const Value.absent(),
    this.priceAfterTrialIdr = const Value.absent(),
    this.isConverted = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.clientRef = const Value.absent(),
    this.remoteVersion = const Value.absent(),
    this.syncState = const Value.absent(),
    this.syncError = const Value.absent(),
  }) : name = Value(name),
       priceIdr = Value(priceIdr),
       billingPeriod = Value(billingPeriod),
       billingDay = Value(billingDay),
       nextPaymentDate = Value(nextPaymentDate),
       status = Value(status),
       statusChangedAt = Value(statusChangedAt),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<SubscriptionRow> custom({
    Expression<int>? id,
    Expression<int>? remoteId,
    Expression<String>? name,
    Expression<int>? priceIdr,
    Expression<String>? billingPeriod,
    Expression<int>? billingDay,
    Expression<int>? billingMonth,
    Expression<String>? nextPaymentDate,
    Expression<String>? status,
    Expression<String>? statusChangedAt,
    Expression<int>? categoryId,
    Expression<int>? catalogServiceId,
    Expression<int>? reminderDaysBefore,
    Expression<String>? trialStartDate,
    Expression<String>? trialEndDate,
    Expression<int>? priceAfterTrialIdr,
    Expression<bool>? isConverted,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<String>? clientRef,
    Expression<int>? remoteVersion,
    Expression<String>? syncState,
    Expression<String>? syncError,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (remoteId != null) 'remote_id': remoteId,
      if (name != null) 'name': name,
      if (priceIdr != null) 'price_idr': priceIdr,
      if (billingPeriod != null) 'billing_period': billingPeriod,
      if (billingDay != null) 'billing_day': billingDay,
      if (billingMonth != null) 'billing_month': billingMonth,
      if (nextPaymentDate != null) 'next_payment_date': nextPaymentDate,
      if (status != null) 'status': status,
      if (statusChangedAt != null) 'status_changed_at': statusChangedAt,
      if (categoryId != null) 'category_id': categoryId,
      if (catalogServiceId != null) 'catalog_service_id': catalogServiceId,
      if (reminderDaysBefore != null)
        'reminder_days_before': reminderDaysBefore,
      if (trialStartDate != null) 'trial_start_date': trialStartDate,
      if (trialEndDate != null) 'trial_end_date': trialEndDate,
      if (priceAfterTrialIdr != null)
        'price_after_trial_idr': priceAfterTrialIdr,
      if (isConverted != null) 'is_converted': isConverted,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (clientRef != null) 'client_ref': clientRef,
      if (remoteVersion != null) 'remote_version': remoteVersion,
      if (syncState != null) 'sync_state': syncState,
      if (syncError != null) 'sync_error': syncError,
    });
  }

  SubscriptionsCompanion copyWith({
    Value<int>? id,
    Value<int?>? remoteId,
    Value<String>? name,
    Value<int>? priceIdr,
    Value<BillingPeriod>? billingPeriod,
    Value<int>? billingDay,
    Value<int?>? billingMonth,
    Value<String>? nextPaymentDate,
    Value<SubscriptionStatus>? status,
    Value<String>? statusChangedAt,
    Value<int?>? categoryId,
    Value<int?>? catalogServiceId,
    Value<int?>? reminderDaysBefore,
    Value<String?>? trialStartDate,
    Value<String?>? trialEndDate,
    Value<int?>? priceAfterTrialIdr,
    Value<bool>? isConverted,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<String>? clientRef,
    Value<int?>? remoteVersion,
    Value<SyncState>? syncState,
    Value<String?>? syncError,
  }) {
    return SubscriptionsCompanion(
      id: id ?? this.id,
      remoteId: remoteId ?? this.remoteId,
      name: name ?? this.name,
      priceIdr: priceIdr ?? this.priceIdr,
      billingPeriod: billingPeriod ?? this.billingPeriod,
      billingDay: billingDay ?? this.billingDay,
      billingMonth: billingMonth ?? this.billingMonth,
      nextPaymentDate: nextPaymentDate ?? this.nextPaymentDate,
      status: status ?? this.status,
      statusChangedAt: statusChangedAt ?? this.statusChangedAt,
      categoryId: categoryId ?? this.categoryId,
      catalogServiceId: catalogServiceId ?? this.catalogServiceId,
      reminderDaysBefore: reminderDaysBefore ?? this.reminderDaysBefore,
      trialStartDate: trialStartDate ?? this.trialStartDate,
      trialEndDate: trialEndDate ?? this.trialEndDate,
      priceAfterTrialIdr: priceAfterTrialIdr ?? this.priceAfterTrialIdr,
      isConverted: isConverted ?? this.isConverted,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      clientRef: clientRef ?? this.clientRef,
      remoteVersion: remoteVersion ?? this.remoteVersion,
      syncState: syncState ?? this.syncState,
      syncError: syncError ?? this.syncError,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (remoteId.present) {
      map['remote_id'] = Variable<int>(remoteId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (priceIdr.present) {
      map['price_idr'] = Variable<int>(priceIdr.value);
    }
    if (billingPeriod.present) {
      map['billing_period'] = Variable<String>(
        $SubscriptionsTable.$converterbillingPeriod.toSql(billingPeriod.value),
      );
    }
    if (billingDay.present) {
      map['billing_day'] = Variable<int>(billingDay.value);
    }
    if (billingMonth.present) {
      map['billing_month'] = Variable<int>(billingMonth.value);
    }
    if (nextPaymentDate.present) {
      map['next_payment_date'] = Variable<String>(nextPaymentDate.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $SubscriptionsTable.$converterstatus.toSql(status.value),
      );
    }
    if (statusChangedAt.present) {
      map['status_changed_at'] = Variable<String>(statusChangedAt.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<int>(categoryId.value);
    }
    if (catalogServiceId.present) {
      map['catalog_service_id'] = Variable<int>(catalogServiceId.value);
    }
    if (reminderDaysBefore.present) {
      map['reminder_days_before'] = Variable<int>(reminderDaysBefore.value);
    }
    if (trialStartDate.present) {
      map['trial_start_date'] = Variable<String>(trialStartDate.value);
    }
    if (trialEndDate.present) {
      map['trial_end_date'] = Variable<String>(trialEndDate.value);
    }
    if (priceAfterTrialIdr.present) {
      map['price_after_trial_idr'] = Variable<int>(priceAfterTrialIdr.value);
    }
    if (isConverted.present) {
      map['is_converted'] = Variable<bool>(isConverted.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (clientRef.present) {
      map['client_ref'] = Variable<String>(clientRef.value);
    }
    if (remoteVersion.present) {
      map['remote_version'] = Variable<int>(remoteVersion.value);
    }
    if (syncState.present) {
      map['sync_state'] = Variable<String>(
        $SubscriptionsTable.$convertersyncState.toSql(syncState.value),
      );
    }
    if (syncError.present) {
      map['sync_error'] = Variable<String>(syncError.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SubscriptionsCompanion(')
          ..write('id: $id, ')
          ..write('remoteId: $remoteId, ')
          ..write('name: $name, ')
          ..write('priceIdr: $priceIdr, ')
          ..write('billingPeriod: $billingPeriod, ')
          ..write('billingDay: $billingDay, ')
          ..write('billingMonth: $billingMonth, ')
          ..write('nextPaymentDate: $nextPaymentDate, ')
          ..write('status: $status, ')
          ..write('statusChangedAt: $statusChangedAt, ')
          ..write('categoryId: $categoryId, ')
          ..write('catalogServiceId: $catalogServiceId, ')
          ..write('reminderDaysBefore: $reminderDaysBefore, ')
          ..write('trialStartDate: $trialStartDate, ')
          ..write('trialEndDate: $trialEndDate, ')
          ..write('priceAfterTrialIdr: $priceAfterTrialIdr, ')
          ..write('isConverted: $isConverted, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('clientRef: $clientRef, ')
          ..write('remoteVersion: $remoteVersion, ')
          ..write('syncState: $syncState, ')
          ..write('syncError: $syncError')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $CategoriesTable categories = $CategoriesTable(this);
  late final $CatalogServicesTable catalogServices = $CatalogServicesTable(
    this,
  );
  late final $SubscriptionsTable subscriptions = $SubscriptionsTable(this);
  late final Index catalogServicesCategoryId = Index(
    'catalog_services_category_id',
    'CREATE INDEX catalog_services_category_id ON catalog_services (category_id)',
  );
  late final Index subscriptionsStatus = Index(
    'subscriptions_status',
    'CREATE INDEX subscriptions_status ON subscriptions (status)',
  );
  late final Index subscriptionsNextPaymentDate = Index(
    'subscriptions_next_payment_date',
    'CREATE INDEX subscriptions_next_payment_date ON subscriptions (next_payment_date)',
  );
  late final Index subscriptionsCategoryId = Index(
    'subscriptions_category_id',
    'CREATE INDEX subscriptions_category_id ON subscriptions (category_id)',
  );
  late final Index subscriptionsCatalogServiceId = Index(
    'subscriptions_catalog_service_id',
    'CREATE INDEX subscriptions_catalog_service_id ON subscriptions (catalog_service_id)',
  );
  late final Index subscriptionsClientRef = Index(
    'subscriptions_client_ref',
    'CREATE UNIQUE INDEX subscriptions_client_ref ON subscriptions (client_ref)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    categories,
    catalogServices,
    subscriptions,
    catalogServicesCategoryId,
    subscriptionsStatus,
    subscriptionsNextPaymentDate,
    subscriptionsCategoryId,
    subscriptionsCatalogServiceId,
    subscriptionsClientRef,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'categories',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('subscriptions', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'catalog_services',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('subscriptions', kind: UpdateKind.update)],
    ),
  ]);
}

typedef $$CategoriesTableCreateCompanionBuilder = CategoriesCompanion Function({
  Value<int> id,
  required String name,
  required String icon,
  required String color,
});
typedef $$CategoriesTableUpdateCompanionBuilder = CategoriesCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<String> icon,
  Value<String> color,
});

final class $$CategoriesTableReferences
    extends BaseReferences<_$AppDatabase, $CategoriesTable, CategoryRow> {
  $$CategoriesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$CatalogServicesTable, List<CatalogServiceRow>>
  _catalogServicesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.catalogServices,
    aliasName: 'categories__id__catalog_services__category_id',
  );

  $$CatalogServicesTableProcessedTableManager get catalogServicesRefs {
    final manager = $$CatalogServicesTableTableManager(
      $_db,
      $_db.catalogServices,
    ).filter((f) => f.categoryId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _catalogServicesRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SubscriptionsTable, List<SubscriptionRow>>
  _subscriptionsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.subscriptions,
    aliasName: 'categories__id__subscriptions__category_id',
  );

  $$SubscriptionsTableProcessedTableManager get subscriptionsRefs {
    final manager = $$SubscriptionsTableTableManager(
      $_db,
      $_db.subscriptions,
    ).filter((f) => f.categoryId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_subscriptionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$CategoriesTableFilterComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> catalogServicesRefs(
    Expression<bool> Function($$CatalogServicesTableFilterComposer f) f,
  ) {
    final $$CatalogServicesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.catalogServices,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CatalogServicesTableFilterComposer(
            $db: $db,
            $table: $db.catalogServices,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> subscriptionsRefs(
    Expression<bool> Function($$SubscriptionsTableFilterComposer f) f,
  ) {
    final $$SubscriptionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.subscriptions,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SubscriptionsTableFilterComposer(
            $db: $db,
            $table: $db.subscriptions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CategoriesTableOrderingComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CategoriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CategoriesTable> {
  $$CategoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get icon =>
      $composableBuilder(column: $table.icon, builder: (column) => column);

  GeneratedColumn<String> get color =>
      $composableBuilder(column: $table.color, builder: (column) => column);

  Expression<T> catalogServicesRefs<T extends Object>(
    Expression<T> Function($$CatalogServicesTableAnnotationComposer a) f,
  ) {
    final $$CatalogServicesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.catalogServices,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CatalogServicesTableAnnotationComposer(
            $db: $db,
            $table: $db.catalogServices,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> subscriptionsRefs<T extends Object>(
    Expression<T> Function($$SubscriptionsTableAnnotationComposer a) f,
  ) {
    final $$SubscriptionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.subscriptions,
      getReferencedColumn: (t) => t.categoryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SubscriptionsTableAnnotationComposer(
            $db: $db,
            $table: $db.subscriptions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CategoriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CategoriesTable,
          CategoryRow,
          $$CategoriesTableFilterComposer,
          $$CategoriesTableOrderingComposer,
          $$CategoriesTableAnnotationComposer,
          $$CategoriesTableCreateCompanionBuilder,
          $$CategoriesTableUpdateCompanionBuilder,
          (CategoryRow, $$CategoriesTableReferences),
          CategoryRow,
          PrefetchHooks Function({
            bool catalogServicesRefs,
            bool subscriptionsRefs,
          })
        > {
  $$CategoriesTableTableManager(_$AppDatabase db, $CategoriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CategoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CategoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CategoriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> icon = const Value.absent(),
                Value<String> color = const Value.absent(),
              }) => CategoriesCompanion(
                id: id,
                name: name,
                icon: icon,
                color: color,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required String icon,
                required String color,
              }) => CategoriesCompanion.insert(
                id: id,
                name: name,
                icon: icon,
                color: color,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CategoriesTable, CategoryRow>(table),
                  $$CategoriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({catalogServicesRefs = false, subscriptionsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (catalogServicesRefs) db.catalogServices,
                    if (subscriptionsRefs) db.subscriptions,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (catalogServicesRefs)
                        await $_getPrefetchedDataByColumns<
                          CategoryRow,
                          $CategoriesTable,
                          CatalogServiceRow,
                          $CatalogServicesTable
                        >(
                          currentTable: table,
                          referencedTable: $$CategoriesTableReferences
                              ._catalogServicesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CategoriesTableReferences(
                                db,
                                table,
                                p0,
                              ).catalogServicesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'category_id',
                          typedResults: items,
                        ),
                      if (subscriptionsRefs)
                        await $_getPrefetchedDataByColumns<
                          CategoryRow,
                          $CategoriesTable,
                          SubscriptionRow,
                          $SubscriptionsTable
                        >(
                          currentTable: table,
                          referencedTable: $$CategoriesTableReferences
                              ._subscriptionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CategoriesTableReferences(
                                db,
                                table,
                                p0,
                              ).subscriptionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'category_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$CategoriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CategoriesTable,
      CategoryRow,
      $$CategoriesTableFilterComposer,
      $$CategoriesTableOrderingComposer,
      $$CategoriesTableAnnotationComposer,
      $$CategoriesTableCreateCompanionBuilder,
      $$CategoriesTableUpdateCompanionBuilder,
      (CategoryRow, $$CategoriesTableReferences),
      CategoryRow,
      PrefetchHooks Function({bool catalogServicesRefs, bool subscriptionsRefs})
    >;
typedef $$CatalogServicesTableCreateCompanionBuilder =
    CatalogServicesCompanion Function({
      Value<int> id,
      required String name,
      required int categoryId,
      Value<String?> logoAsset,
      Value<String?> cancellationUrl,
      Value<bool> isActive,
    });
typedef $$CatalogServicesTableUpdateCompanionBuilder =
    CatalogServicesCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<int> categoryId,
      Value<String?> logoAsset,
      Value<String?> cancellationUrl,
      Value<bool> isActive,
    });

final class $$CatalogServicesTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $CatalogServicesTable,
          CatalogServiceRow
        > {
  $$CatalogServicesTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $CategoriesTable _categoryIdTable(_$AppDatabase db) => db.categories
      .createAlias('catalog_services__category_id__categories__id');

  $$CategoriesTableProcessedTableManager get categoryId {
    final $_column = $_itemColumn<int>('category_id')!;

    final manager = $$CategoriesTableTableManager(
      $_db,
      $_db.categories,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_categoryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$SubscriptionsTable, List<SubscriptionRow>>
  _subscriptionsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.subscriptions,
    aliasName: 'catalog_services__id__subscriptions__catalog_service_id',
  );

  $$SubscriptionsTableProcessedTableManager get subscriptionsRefs {
    final manager = $$SubscriptionsTableTableManager(
      $_db,
      $_db.subscriptions,
    ).filter((f) => f.catalogServiceId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_subscriptionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$CatalogServicesTableFilterComposer
    extends Composer<_$AppDatabase, $CatalogServicesTable> {
  $$CatalogServicesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get logoAsset => $composableBuilder(
    column: $table.logoAsset,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cancellationUrl => $composableBuilder(
    column: $table.cancellationUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  $$CategoriesTableFilterComposer get categoryId {
    final $$CategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableFilterComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> subscriptionsRefs(
    Expression<bool> Function($$SubscriptionsTableFilterComposer f) f,
  ) {
    final $$SubscriptionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.subscriptions,
      getReferencedColumn: (t) => t.catalogServiceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SubscriptionsTableFilterComposer(
            $db: $db,
            $table: $db.subscriptions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CatalogServicesTableOrderingComposer
    extends Composer<_$AppDatabase, $CatalogServicesTable> {
  $$CatalogServicesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get logoAsset => $composableBuilder(
    column: $table.logoAsset,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cancellationUrl => $composableBuilder(
    column: $table.cancellationUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  $$CategoriesTableOrderingComposer get categoryId {
    final $$CategoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableOrderingComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CatalogServicesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CatalogServicesTable> {
  $$CatalogServicesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get logoAsset =>
      $composableBuilder(column: $table.logoAsset, builder: (column) => column);

  GeneratedColumn<String> get cancellationUrl => $composableBuilder(
    column: $table.cancellationUrl,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  $$CategoriesTableAnnotationComposer get categoryId {
    final $$CategoriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableAnnotationComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> subscriptionsRefs<T extends Object>(
    Expression<T> Function($$SubscriptionsTableAnnotationComposer a) f,
  ) {
    final $$SubscriptionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.subscriptions,
      getReferencedColumn: (t) => t.catalogServiceId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SubscriptionsTableAnnotationComposer(
            $db: $db,
            $table: $db.subscriptions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CatalogServicesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CatalogServicesTable,
          CatalogServiceRow,
          $$CatalogServicesTableFilterComposer,
          $$CatalogServicesTableOrderingComposer,
          $$CatalogServicesTableAnnotationComposer,
          $$CatalogServicesTableCreateCompanionBuilder,
          $$CatalogServicesTableUpdateCompanionBuilder,
          (CatalogServiceRow, $$CatalogServicesTableReferences),
          CatalogServiceRow,
          PrefetchHooks Function({bool categoryId, bool subscriptionsRefs})
        > {
  $$CatalogServicesTableTableManager(
    _$AppDatabase db,
    $CatalogServicesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CatalogServicesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CatalogServicesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CatalogServicesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> categoryId = const Value.absent(),
                Value<String?> logoAsset = const Value.absent(),
                Value<String?> cancellationUrl = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
              }) => CatalogServicesCompanion(
                id: id,
                name: name,
                categoryId: categoryId,
                logoAsset: logoAsset,
                cancellationUrl: cancellationUrl,
                isActive: isActive,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required int categoryId,
                Value<String?> logoAsset = const Value.absent(),
                Value<String?> cancellationUrl = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
              }) => CatalogServicesCompanion.insert(
                id: id,
                name: name,
                categoryId: categoryId,
                logoAsset: logoAsset,
                cancellationUrl: cancellationUrl,
                isActive: isActive,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CatalogServicesTable, CatalogServiceRow>(table),
                  $$CatalogServicesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({categoryId = false, subscriptionsRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (subscriptionsRefs) db.subscriptions,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (categoryId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.categoryId,
                            referencedTable: $$CatalogServicesTableReferences
                                ._categoryIdTable(db),
                            referencedColumn: $$CatalogServicesTableReferences
                                ._categoryIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (subscriptionsRefs)
                        await $_getPrefetchedDataByColumns<
                          CatalogServiceRow,
                          $CatalogServicesTable,
                          SubscriptionRow,
                          $SubscriptionsTable
                        >(
                          currentTable: table,
                          referencedTable: $$CatalogServicesTableReferences
                              ._subscriptionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$CatalogServicesTableReferences(
                                db,
                                table,
                                p0,
                              ).subscriptionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'catalog_service_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$CatalogServicesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CatalogServicesTable,
      CatalogServiceRow,
      $$CatalogServicesTableFilterComposer,
      $$CatalogServicesTableOrderingComposer,
      $$CatalogServicesTableAnnotationComposer,
      $$CatalogServicesTableCreateCompanionBuilder,
      $$CatalogServicesTableUpdateCompanionBuilder,
      (CatalogServiceRow, $$CatalogServicesTableReferences),
      CatalogServiceRow,
      PrefetchHooks Function({bool categoryId, bool subscriptionsRefs})
    >;
typedef $$SubscriptionsTableCreateCompanionBuilder =
    SubscriptionsCompanion Function({
      Value<int> id,
      Value<int?> remoteId,
      required String name,
      required int priceIdr,
      required BillingPeriod billingPeriod,
      required int billingDay,
      Value<int?> billingMonth,
      required String nextPaymentDate,
      required SubscriptionStatus status,
      required String statusChangedAt,
      Value<int?> categoryId,
      Value<int?> catalogServiceId,
      Value<int?> reminderDaysBefore,
      Value<String?> trialStartDate,
      Value<String?> trialEndDate,
      Value<int?> priceAfterTrialIdr,
      Value<bool> isConverted,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<String> clientRef,
      Value<int?> remoteVersion,
      Value<SyncState> syncState,
      Value<String?> syncError,
    });
typedef $$SubscriptionsTableUpdateCompanionBuilder =
    SubscriptionsCompanion Function({
      Value<int> id,
      Value<int?> remoteId,
      Value<String> name,
      Value<int> priceIdr,
      Value<BillingPeriod> billingPeriod,
      Value<int> billingDay,
      Value<int?> billingMonth,
      Value<String> nextPaymentDate,
      Value<SubscriptionStatus> status,
      Value<String> statusChangedAt,
      Value<int?> categoryId,
      Value<int?> catalogServiceId,
      Value<int?> reminderDaysBefore,
      Value<String?> trialStartDate,
      Value<String?> trialEndDate,
      Value<int?> priceAfterTrialIdr,
      Value<bool> isConverted,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<String> clientRef,
      Value<int?> remoteVersion,
      Value<SyncState> syncState,
      Value<String?> syncError,
    });

final class $$SubscriptionsTableReferences
    extends
        BaseReferences<_$AppDatabase, $SubscriptionsTable, SubscriptionRow> {
  $$SubscriptionsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $CategoriesTable _categoryIdTable(_$AppDatabase db) =>
      db.categories.createAlias('subscriptions__category_id__categories__id');

  $$CategoriesTableProcessedTableManager? get categoryId {
    final $_column = $_itemColumn<int>('category_id');
    if ($_column == null) return null;
    final manager = $$CategoriesTableTableManager(
      $_db,
      $_db.categories,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_categoryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $CatalogServicesTable _catalogServiceIdTable(_$AppDatabase db) => db
      .catalogServices
      .createAlias('subscriptions__catalog_service_id__catalog_services__id');

  $$CatalogServicesTableProcessedTableManager? get catalogServiceId {
    final $_column = $_itemColumn<int>('catalog_service_id');
    if ($_column == null) return null;
    final manager = $$CatalogServicesTableTableManager(
      $_db,
      $_db.catalogServices,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_catalogServiceIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SubscriptionsTableFilterComposer
    extends Composer<_$AppDatabase, $SubscriptionsTable> {
  $$SubscriptionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get priceIdr => $composableBuilder(
    column: $table.priceIdr,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<BillingPeriod, BillingPeriod, String>
  get billingPeriod => $composableBuilder(
    column: $table.billingPeriod,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get billingDay => $composableBuilder(
    column: $table.billingDay,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get billingMonth => $composableBuilder(
    column: $table.billingMonth,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nextPaymentDate => $composableBuilder(
    column: $table.nextPaymentDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<SubscriptionStatus, SubscriptionStatus, String>
  get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get statusChangedAt => $composableBuilder(
    column: $table.statusChangedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get reminderDaysBefore => $composableBuilder(
    column: $table.reminderDaysBefore,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get trialStartDate => $composableBuilder(
    column: $table.trialStartDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get trialEndDate => $composableBuilder(
    column: $table.trialEndDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get priceAfterTrialIdr => $composableBuilder(
    column: $table.priceAfterTrialIdr,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isConverted => $composableBuilder(
    column: $table.isConverted,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get clientRef => $composableBuilder(
    column: $table.clientRef,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get remoteVersion => $composableBuilder(
    column: $table.remoteVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<SyncState, SyncState, String> get syncState =>
      $composableBuilder(
        column: $table.syncState,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get syncError => $composableBuilder(
    column: $table.syncError,
    builder: (column) => ColumnFilters(column),
  );

  $$CategoriesTableFilterComposer get categoryId {
    final $$CategoriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableFilterComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CatalogServicesTableFilterComposer get catalogServiceId {
    final $$CatalogServicesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.catalogServiceId,
      referencedTable: $db.catalogServices,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CatalogServicesTableFilterComposer(
            $db: $db,
            $table: $db.catalogServices,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SubscriptionsTableOrderingComposer
    extends Composer<_$AppDatabase, $SubscriptionsTable> {
  $$SubscriptionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get remoteId => $composableBuilder(
    column: $table.remoteId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get priceIdr => $composableBuilder(
    column: $table.priceIdr,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get billingPeriod => $composableBuilder(
    column: $table.billingPeriod,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get billingDay => $composableBuilder(
    column: $table.billingDay,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get billingMonth => $composableBuilder(
    column: $table.billingMonth,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nextPaymentDate => $composableBuilder(
    column: $table.nextPaymentDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get statusChangedAt => $composableBuilder(
    column: $table.statusChangedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get reminderDaysBefore => $composableBuilder(
    column: $table.reminderDaysBefore,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get trialStartDate => $composableBuilder(
    column: $table.trialStartDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get trialEndDate => $composableBuilder(
    column: $table.trialEndDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get priceAfterTrialIdr => $composableBuilder(
    column: $table.priceAfterTrialIdr,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isConverted => $composableBuilder(
    column: $table.isConverted,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get clientRef => $composableBuilder(
    column: $table.clientRef,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get remoteVersion => $composableBuilder(
    column: $table.remoteVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncState => $composableBuilder(
    column: $table.syncState,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncError => $composableBuilder(
    column: $table.syncError,
    builder: (column) => ColumnOrderings(column),
  );

  $$CategoriesTableOrderingComposer get categoryId {
    final $$CategoriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableOrderingComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CatalogServicesTableOrderingComposer get catalogServiceId {
    final $$CatalogServicesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.catalogServiceId,
      referencedTable: $db.catalogServices,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CatalogServicesTableOrderingComposer(
            $db: $db,
            $table: $db.catalogServices,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SubscriptionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SubscriptionsTable> {
  $$SubscriptionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get remoteId =>
      $composableBuilder(column: $table.remoteId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get priceIdr =>
      $composableBuilder(column: $table.priceIdr, builder: (column) => column);

  GeneratedColumnWithTypeConverter<BillingPeriod, String> get billingPeriod =>
      $composableBuilder(
        column: $table.billingPeriod,
        builder: (column) => column,
      );

  GeneratedColumn<int> get billingDay => $composableBuilder(
    column: $table.billingDay,
    builder: (column) => column,
  );

  GeneratedColumn<int> get billingMonth => $composableBuilder(
    column: $table.billingMonth,
    builder: (column) => column,
  );

  GeneratedColumn<String> get nextPaymentDate => $composableBuilder(
    column: $table.nextPaymentDate,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<SubscriptionStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get statusChangedAt => $composableBuilder(
    column: $table.statusChangedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get reminderDaysBefore => $composableBuilder(
    column: $table.reminderDaysBefore,
    builder: (column) => column,
  );

  GeneratedColumn<String> get trialStartDate => $composableBuilder(
    column: $table.trialStartDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get trialEndDate => $composableBuilder(
    column: $table.trialEndDate,
    builder: (column) => column,
  );

  GeneratedColumn<int> get priceAfterTrialIdr => $composableBuilder(
    column: $table.priceAfterTrialIdr,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isConverted => $composableBuilder(
    column: $table.isConverted,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get clientRef =>
      $composableBuilder(column: $table.clientRef, builder: (column) => column);

  GeneratedColumn<int> get remoteVersion => $composableBuilder(
    column: $table.remoteVersion,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<SyncState, String> get syncState =>
      $composableBuilder(column: $table.syncState, builder: (column) => column);

  GeneratedColumn<String> get syncError =>
      $composableBuilder(column: $table.syncError, builder: (column) => column);

  $$CategoriesTableAnnotationComposer get categoryId {
    final $$CategoriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.categoryId,
      referencedTable: $db.categories,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CategoriesTableAnnotationComposer(
            $db: $db,
            $table: $db.categories,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$CatalogServicesTableAnnotationComposer get catalogServiceId {
    final $$CatalogServicesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.catalogServiceId,
      referencedTable: $db.catalogServices,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CatalogServicesTableAnnotationComposer(
            $db: $db,
            $table: $db.catalogServices,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SubscriptionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SubscriptionsTable,
          SubscriptionRow,
          $$SubscriptionsTableFilterComposer,
          $$SubscriptionsTableOrderingComposer,
          $$SubscriptionsTableAnnotationComposer,
          $$SubscriptionsTableCreateCompanionBuilder,
          $$SubscriptionsTableUpdateCompanionBuilder,
          (SubscriptionRow, $$SubscriptionsTableReferences),
          SubscriptionRow,
          PrefetchHooks Function({bool categoryId, bool catalogServiceId})
        > {
  $$SubscriptionsTableTableManager(_$AppDatabase db, $SubscriptionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SubscriptionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SubscriptionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SubscriptionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> remoteId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> priceIdr = const Value.absent(),
                Value<BillingPeriod> billingPeriod = const Value.absent(),
                Value<int> billingDay = const Value.absent(),
                Value<int?> billingMonth = const Value.absent(),
                Value<String> nextPaymentDate = const Value.absent(),
                Value<SubscriptionStatus> status = const Value.absent(),
                Value<String> statusChangedAt = const Value.absent(),
                Value<int?> categoryId = const Value.absent(),
                Value<int?> catalogServiceId = const Value.absent(),
                Value<int?> reminderDaysBefore = const Value.absent(),
                Value<String?> trialStartDate = const Value.absent(),
                Value<String?> trialEndDate = const Value.absent(),
                Value<int?> priceAfterTrialIdr = const Value.absent(),
                Value<bool> isConverted = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<String> clientRef = const Value.absent(),
                Value<int?> remoteVersion = const Value.absent(),
                Value<SyncState> syncState = const Value.absent(),
                Value<String?> syncError = const Value.absent(),
              }) => SubscriptionsCompanion(
                id: id,
                remoteId: remoteId,
                name: name,
                priceIdr: priceIdr,
                billingPeriod: billingPeriod,
                billingDay: billingDay,
                billingMonth: billingMonth,
                nextPaymentDate: nextPaymentDate,
                status: status,
                statusChangedAt: statusChangedAt,
                categoryId: categoryId,
                catalogServiceId: catalogServiceId,
                reminderDaysBefore: reminderDaysBefore,
                trialStartDate: trialStartDate,
                trialEndDate: trialEndDate,
                priceAfterTrialIdr: priceAfterTrialIdr,
                isConverted: isConverted,
                createdAt: createdAt,
                updatedAt: updatedAt,
                clientRef: clientRef,
                remoteVersion: remoteVersion,
                syncState: syncState,
                syncError: syncError,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> remoteId = const Value.absent(),
                required String name,
                required int priceIdr,
                required BillingPeriod billingPeriod,
                required int billingDay,
                Value<int?> billingMonth = const Value.absent(),
                required String nextPaymentDate,
                required SubscriptionStatus status,
                required String statusChangedAt,
                Value<int?> categoryId = const Value.absent(),
                Value<int?> catalogServiceId = const Value.absent(),
                Value<int?> reminderDaysBefore = const Value.absent(),
                Value<String?> trialStartDate = const Value.absent(),
                Value<String?> trialEndDate = const Value.absent(),
                Value<int?> priceAfterTrialIdr = const Value.absent(),
                Value<bool> isConverted = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<String> clientRef = const Value.absent(),
                Value<int?> remoteVersion = const Value.absent(),
                Value<SyncState> syncState = const Value.absent(),
                Value<String?> syncError = const Value.absent(),
              }) => SubscriptionsCompanion.insert(
                id: id,
                remoteId: remoteId,
                name: name,
                priceIdr: priceIdr,
                billingPeriod: billingPeriod,
                billingDay: billingDay,
                billingMonth: billingMonth,
                nextPaymentDate: nextPaymentDate,
                status: status,
                statusChangedAt: statusChangedAt,
                categoryId: categoryId,
                catalogServiceId: catalogServiceId,
                reminderDaysBefore: reminderDaysBefore,
                trialStartDate: trialStartDate,
                trialEndDate: trialEndDate,
                priceAfterTrialIdr: priceAfterTrialIdr,
                isConverted: isConverted,
                createdAt: createdAt,
                updatedAt: updatedAt,
                clientRef: clientRef,
                remoteVersion: remoteVersion,
                syncState: syncState,
                syncError: syncError,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SubscriptionsTable, SubscriptionRow>(table),
                  $$SubscriptionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({categoryId = false, catalogServiceId = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (categoryId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.categoryId,
                            referencedTable: $$SubscriptionsTableReferences
                                ._categoryIdTable(db),
                            referencedColumn: $$SubscriptionsTableReferences
                                ._categoryIdTable(db)
                                .id,
                          ) as T;
                        }
                        if (catalogServiceId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.catalogServiceId,
                            referencedTable: $$SubscriptionsTableReferences
                                ._catalogServiceIdTable(db),
                            referencedColumn: $$SubscriptionsTableReferences
                                ._catalogServiceIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [];
                  },
                );
              },
        ),
      );
}

typedef $$SubscriptionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SubscriptionsTable,
      SubscriptionRow,
      $$SubscriptionsTableFilterComposer,
      $$SubscriptionsTableOrderingComposer,
      $$SubscriptionsTableAnnotationComposer,
      $$SubscriptionsTableCreateCompanionBuilder,
      $$SubscriptionsTableUpdateCompanionBuilder,
      (SubscriptionRow, $$SubscriptionsTableReferences),
      SubscriptionRow,
      PrefetchHooks Function({bool categoryId, bool catalogServiceId})
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$CategoriesTableTableManager get categories =>
      $$CategoriesTableTableManager(_db, _db.categories);
  $$CatalogServicesTableTableManager get catalogServices =>
      $$CatalogServicesTableTableManager(_db, _db.catalogServices);
  $$SubscriptionsTableTableManager get subscriptions =>
      $$SubscriptionsTableTableManager(_db, _db.subscriptions);
}
