import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../shared/models/product.dart';
import '../models/estimator_model.dart';

class EstimatorProductImageUpload {
  const EstimatorProductImageUpload({
    required this.fileName,
    required this.label,
    required this.bytes,
  });

  final String fileName;
  final String label;
  final Uint8List bytes;
}

class EstimatorRepository {
  static const _quotesKey = 'saved_interior_quotes_cache';
  static const _migrationTransactionConcurrency = 8;

  static List<Product> bundledProductsPendingMigration({
    required Iterable<String> existingIds,
  }) {
    final existingIdSet = existingIds.toSet();
    return Product.estimatorProducts
        .where((product) => !existingIdSet.contains(product.id))
        .toList(growable: false);
  }

  Stream<List<Product>> watchEstimatorProducts() async* {
    if (!Firebase.apps.any((app) => app.name == '[DEFAULT]')) {
      yield List<Product>.from(Product.estimatorProducts);
      return;
    }

    try {
      final snapshots = FirebaseFirestore.instance
          .collection('estimator_products')
          .snapshots();

      await for (final snapshot in snapshots) {
        final docs = snapshot.docs
            .where((doc) => doc.data()['active'] != false)
            .toList();
        docs.sort((a, b) {
          final orderA = (a.data()['order'] as num?)?.toInt() ?? 999;
          final orderB = (b.data()['order'] as num?)?.toInt() ?? 999;
          final orderComparison = orderA.compareTo(orderB);
          return orderComparison != 0
              ? orderComparison
              : a.data()['name'].toString().compareTo(
                  b.data()['name'].toString(),
                );
        });

        final productsById = <String, Product>{
          for (final product in Product.estimatorProducts) product.id: product,
        };
        for (final doc in docs) {
          productsById[doc.id] = Product.fromMap(doc.data(), id: doc.id);
        }
        yield productsById.values.toList();
      }
    } catch (error, stackTrace) {
      debugPrint('Failed to watch estimator products: $error');
      debugPrintStack(stackTrace: stackTrace);
      yield List<Product>.from(Product.estimatorProducts);
    }
  }

  Future<Product> createEstimatorProduct({
    required Product product,
    required List<EstimatorProductImageUpload> images,
  }) async {
    if (images.isEmpty) {
      throw ArgumentError('At least one product image is required.');
    }

    final collection = FirebaseFirestore.instance.collection(
      'estimator_products',
    );
    final document = collection.doc();
    final uploadedReferences = <Reference>[];

    try {
      final imageUrls = <String>[];
      for (var index = 0; index < images.length; index++) {
        final image = images[index];
        final extension = _imageExtension(image.fileName);
        final safePackage = _safeStorageSegment(product.packageId);
        final safeCategory = _safeStorageSegment(product.category);
        final safeLabel = _safeStorageSegment(image.label);
        final reference = FirebaseStorage.instance.ref().child(
          'estimator_products/$safePackage/$safeCategory/'
          '${document.id}/${safeLabel}_${index + 1}.$extension',
        );
        uploadedReferences.add(reference);
        await reference.putData(
          image.bytes,
          SettableMetadata(contentType: _imageContentType(extension)),
        );
        imageUrls.add(await reference.getDownloadURL());
      }

      final savedProduct = product.copyWith(
        id: document.id,
        image: imageUrls.first,
        images: imageUrls,
        imageLabels: images.map((image) => image.label).toList(),
      );
      await document.set({
        ...savedProduct.toMap(),
        'active': true,
        'order': DateTime.now().millisecondsSinceEpoch,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return savedProduct;
    } catch (error) {
      for (final reference in uploadedReferences) {
        try {
          await reference.delete();
        } catch (cleanupError) {
          debugPrint(
            'Failed to clean up uploaded product image '
            '${reference.fullPath}: $cleanupError',
          );
        }
      }
      rethrow;
    }
  }

  Future<int> migrateBundledEstimatorProducts() async {
    if (!Firebase.apps.any((app) => app.name == '[DEFAULT]')) {
      throw StateError(
        'Firebase must be initialized before migrating products.',
      );
    }

    final collection = FirebaseFirestore.instance.collection(
      'estimator_products',
    );
    final existingSnapshot = await collection.get();
    final productsToMigrate = bundledProductsPendingMigration(
      existingIds: existingSnapshot.docs.map((document) => document.id),
    );

    var migratedCount = 0;
    for (
      var start = 0;
      start < productsToMigrate.length;
      start += _migrationTransactionConcurrency
    ) {
      final batchProducts = productsToMigrate
          .skip(start)
          .take(_migrationTransactionConcurrency);
      final createdResults = await Future.wait(
        batchProducts.map((product) {
          final document = collection.doc(product.id);
          return FirebaseFirestore.instance.runTransaction<bool>((
            transaction,
          ) async {
            if ((await transaction.get(document)).exists) return false;
            transaction.set(document, {
              ...product.toMap(),
              'active': true,
              'order': Product.estimatorProducts.indexOf(product),
              'source': 'bundled',
              'createdAt': FieldValue.serverTimestamp(),
            });
            return true;
          });
        }),
      );
      migratedCount += createdResults.where((created) => created).length;
    }

    return migratedCount;
  }

  Future<void> updateEstimatorProduct(Product product) async {
    if (product.id.trim().isEmpty) {
      throw ArgumentError.value(product.id, 'product.id', 'Must not be empty.');
    }

    await FirebaseFirestore.instance
        .collection('estimator_products')
        .doc(product.id)
        .set({
          ...product.toMap(),
          'active': true,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
  }

  String _safeStorageSegment(String value) => value
      .trim()
      .replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_')
      .replaceAll(RegExp(r'_+'), '_');

  String _imageExtension(String fileName) {
    final dotIndex = fileName.lastIndexOf('.');
    final extension = dotIndex == -1
        ? 'jpg'
        : fileName.substring(dotIndex + 1).toLowerCase();
    return const {'jpg', 'jpeg', 'png', 'webp'}.contains(extension)
        ? extension
        : 'jpg';
  }

  String _imageContentType(String extension) {
    return switch (extension) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => 'image/jpeg',
    };
  }

  /// Fetches package configs from Firestore `estimator_packages` collection
  /// and refreshes their images from Firebase Storage so new uploads appear.
  /// Falls back to [PackageConfig.allPackages] if offline or unavailable.
  Future<List<PackageConfig>> fetchPackages() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('estimator_packages')
          .orderBy('order')
          .get()
          .timeout(const Duration(seconds: 6));

      if (snapshot.docs.isNotEmpty) {
        final results = <PackageConfig>[];
        for (final doc in snapshot.docs) {
          try {
            final package = PackageConfig.fromFirestore(doc.id, doc.data());
            final fallback = PackageConfig.allPackages.firstWhere(
              (item) => item.id == package.id,
              orElse: () => PackageConfig.allPackages.first,
            );
            final coverImage = await _resolveStorageImage(
              package.imageAsset,
              fallback: fallback.imageAsset,
            );
            final images = <String>[];
            for (var index = 0; index < package.images.length; index++) {
              final resolved = await _resolveStorageImage(
                package.images[index],
                fallback: fallback.images[index % fallback.images.length],
              );
              images.add(resolved);
            }

            results.add(
              PackageConfig(
                id: package.id,
                title: package.title,
                ratePerSqFt: package.ratePerSqFt,
                imageAsset: coverImage,
                images: images.isEmpty ? [coverImage] : images,
                description: package.description,
                order: package.order,
              ),
            );
          } catch (e) {
            debugPrint('Failed to parse package doc ${doc.id}: $e');
          }
        }

        if (results.isNotEmpty) {
          try {
            final storagePackages = await _fetchPackagesFromStorageDirectly();
            final storagePackagesById = {
              for (final package in storagePackages)
                if (package.images.any(_isRemoteImage)) package.id: package,
            };

            final mergedPackages = results.map((package) {
              final storagePackage = storagePackagesById[package.id];
              if (storagePackage == null) return package;

              final images = <String>{
                ...storagePackage.images,
                ...package.images.where(_isRemoteImage),
              }.toList();
              final updatedPackage = PackageConfig(
                id: package.id,
                title: package.title,
                ratePerSqFt: package.ratePerSqFt,
                imageAsset: images.first,
                images: images,
                description: package.description,
                order: package.order,
              );
              _seedPackageToFirestore(updatedPackage);
              return updatedPackage;
            }).toList();
            return _withAllPackages(mergedPackages);
          } catch (e) {
            debugPrint('Storage package merge failed: $e');
          }
          return _withAllPackages(results);
        }
      }
    } on FirebaseException catch (error) {
      debugPrint('Firestore fetch packages failed, trying Storage: $error');
      if (error.code == 'no-app') {
        return List<PackageConfig>.from(PackageConfig.allPackages);
      }
    } catch (error) {
      debugPrint('Firestore fetch packages failed, trying Storage: $error');
    }

    // Firestore was empty or failed — try loading directly from Firebase Storage `packages/`
    return await _fetchPackagesFromStorageDirectly();
  }

  List<PackageConfig> _withAllPackages(List<PackageConfig> loadedPackages) {
    final packagesById = {
      for (final package in loadedPackages) package.id: package,
    };
    return PackageConfig.allPackages
        .map((fallback) => packagesById[fallback.id] ?? fallback)
        .toList();
  }

  /// Dynamically inspects package folders in Firebase Storage and seeds
  /// Firestore with every image found in each package folder.
  Future<List<PackageConfig>> _fetchPackagesFromStorageDirectly() async {
    if (!Firebase.apps.any((app) => app.name == '[DEFAULT]')) {
      return List<PackageConfig>.from(PackageConfig.allPackages);
    }

    try {
      final results = <PackageConfig>[];
      final packageFolders = await _findPackageStorageFolders();
      for (var index = 0; index < PackageConfig.allPackages.length; index++) {
        final basePackage = PackageConfig.allPackages[index];
        final packageFolder = packageFolders[basePackage.id];
        if (packageFolder == null) {
          results.add(basePackage);
          continue;
        }

        final imageItems = await _listPackageImages(packageFolder);
        final imageUrls = await Future.wait(
          imageItems.map((item) async {
            try {
              return await item.getDownloadURL();
            } catch (error) {
              debugPrint('Failed to get URL for ${item.fullPath}: $error');
              return null;
            }
          }),
        );
        final images = imageUrls.whereType<String>().toList();
        if (images.isEmpty) {
          results.add(basePackage);
          continue;
        }

        final package = PackageConfig(
          id: basePackage.id,
          title: basePackage.title,
          ratePerSqFt: basePackage.ratePerSqFt,
          imageAsset: images.first,
          images: images,
          description: basePackage.description,
          order: index,
        );
        results.add(package);
        _seedPackageToFirestore(package);
      }

      return results.isNotEmpty
          ? results
          : List<PackageConfig>.from(PackageConfig.allPackages);
    } catch (e) {
      debugPrint('Failed to load packages directly from Storage: $e');
      return List<PackageConfig>.from(PackageConfig.allPackages);
    }
  }

  Future<Map<String, Reference>> _findPackageStorageFolders() async {
    final storage = FirebaseStorage.instance;
    final searchRoots = [
      storage.ref('estimator_packages'),
      storage.ref('packages'),
      storage.ref(),
    ];
    final matches = <String, Reference>{};

    void collectMatches(List<Reference> folders) {
      for (final package in PackageConfig.allPackages) {
        if (matches.containsKey(package.id)) continue;
        final folder = _findMatchingPackageFolder(folders, package.id);
        if (folder != null) matches[package.id] = folder;
      }
    }

    for (final root in searchRoots) {
      try {
        final result = await root.listAll().timeout(
          const Duration(seconds: 10),
        );
        collectMatches(result.prefixes);

        for (final wrapper in result.prefixes.where(
          (folder) => _isPackageWrapper(folder.name),
        )) {
          if (matches.length == PackageConfig.allPackages.length) break;
          try {
            final nested = await wrapper.listAll().timeout(
              const Duration(seconds: 10),
            );
            collectMatches(nested.prefixes);
          } catch (error) {
            debugPrint(
              'Failed to inspect Storage folder ${wrapper.fullPath}: $error',
            );
          }
        }
      } catch (error) {
        debugPrint('Failed to list Storage folder ${root.fullPath}: $error');
      }
      if (matches.length == PackageConfig.allPackages.length) break;
    }

    return matches;
  }

  Reference? _findMatchingPackageFolder(
    List<Reference> folders,
    String packageId,
  ) {
    String normalize(String value) =>
        value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

    final normalizedId = normalize(packageId);
    for (final folder in folders) {
      final name = normalize(folder.name);
      if (name == normalizedId || name == '${normalizedId}package') {
        return folder;
      }
    }
    return null;
  }

  bool _isPackageWrapper(String name) {
    final normalized = name.toLowerCase();
    return normalized.contains('package') ||
        normalized.contains('furniture') ||
        normalized.contains('interior') ||
        normalized.contains('fi');
  }

  Future<List<Reference>> _listPackageImages(Reference folder) async {
    const imageExtensions = {
      '.avif',
      '.bmp',
      '.gif',
      '.jpeg',
      '.jpg',
      '.png',
      '.webp',
    };
    const categoryPriority = [
      'sofa',
      'tv unit',
      'tv',
      'bed',
      'kitchen',
      'dining',
      'wardrobe',
      'temple',
      'center table',
      'dressing table',
      'study table',
    ];

    final contents = await folder.listAll().timeout(
      const Duration(seconds: 10),
    );
    final images =
        contents.items
            .where(
              (item) => imageExtensions.any(
                (extension) => item.name.toLowerCase().endsWith(extension),
              ),
            )
            .toList()
          ..sort((a, b) => a.name.compareTo(b.name));

    final subfolders = List<Reference>.from(contents.prefixes)
      ..sort((a, b) {
        final aName = a.name.toLowerCase();
        final bName = b.name.toLowerCase();
        final aIndex = categoryPriority.indexWhere(aName.contains);
        final bIndex = categoryPriority.indexWhere(bName.contains);
        final aRank = aIndex == -1 ? categoryPriority.length : aIndex;
        final bRank = bIndex == -1 ? categoryPriority.length : bIndex;
        final rankComparison = aRank.compareTo(bRank);
        return rankComparison != 0 ? rankComparison : aName.compareTo(bName);
      });

    for (final subfolder in subfolders) {
      images.addAll(await _listPackageImages(subfolder));
    }
    return images;
  }

  bool _isRemoteImage(String image) =>
      image.startsWith('http://') || image.startsWith('https://');

  void _seedPackageToFirestore(PackageConfig pkg) {
    FirebaseFirestore.instance
        .collection('estimator_packages')
        .doc(pkg.id)
        .set({
          'title': pkg.title,
          'ratePerSqFt': pkg.ratePerSqFt,
          'description': pkg.description,
          'order': pkg.order,
          'coverImagePath': pkg.imageAsset,
          'imagePaths': pkg.images,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true))
        .catchError((e) {
          debugPrint('Silent firestore seed error for ${pkg.id}: $e');
        });
  }

  Future<String> _resolveStorageImage(
    String imagePath, {
    required String fallback,
  }) async {
    if (imagePath.startsWith('http://') ||
        imagePath.startsWith('https://') ||
        imagePath.startsWith('assets/')) {
      return imagePath;
    }

    try {
      final storageReference = imagePath.startsWith('gs://')
          ? FirebaseStorage.instance.refFromURL(imagePath)
          : FirebaseStorage.instance.ref(imagePath);
      return await storageReference.getDownloadURL();
    } catch (_) {
      try {
        if (!imagePath.startsWith('packages/')) {
          return await FirebaseStorage.instance
              .ref('packages/$imagePath')
              .getDownloadURL();
        }
      } catch (_) {}
      debugPrint(
        'Failed to resolve estimator image "$imagePath" from Firebase Storage, using fallback.',
      );
      return fallback;
    }
  }

  /// Fetches real 3D BHK configuration images from Firebase Storage folder (such as `3Dimg` or `3d image`).
  /// Automatically resolves download URLs and updates [BhkConfig] items.
  /// Falls back to [BhkConfig.allConfigs] if unavailable or offline.
  Future<List<BhkConfig>> fetchBhkConfigs() async {
    if (!Firebase.apps.any((app) => app.name == '[DEFAULT]')) {
      return BhkConfig.allConfigs;
    }

    try {
      final storage = FirebaseStorage.instance;
      final candidateFolderNames = [
        '3Dimg',
        '3d image',
        '3d images',
        '3D image',
        '3D images',
        '3d_image',
        '3D_img',
      ];

      Reference? targetFolder;
      for (final name in candidateFolderNames) {
        try {
          final ref = storage.ref(name);
          final res = await ref.list(const ListOptions(maxResults: 5));
          if (res.items.isNotEmpty || res.prefixes.isNotEmpty) {
            targetFolder = ref;
            break;
          }
        } catch (_) {}
      }

      if (targetFolder == null) {
        try {
          final root = await storage.ref().listAll().timeout(
            const Duration(seconds: 5),
          );
          for (final prefix in root.prefixes) {
            if (prefix.name.toLowerCase().contains('3d')) {
              targetFolder = prefix;
              break;
            }
          }
        } catch (_) {}
      }

      if (targetFolder == null) {
        return BhkConfig.allConfigs;
      }

      final listResult = await targetFolder.listAll().timeout(
        const Duration(seconds: 8),
      );
      final items = listResult.items;

      return await Future.wait(
        BhkConfig.allConfigs.map((config) async {
          final bhkKey = config.bhk.toLowerCase();
          final matchingItem = items.cast<Reference?>().firstWhere(
            (item) => item != null && item.name.toLowerCase().contains(bhkKey),
            orElse: () => null,
          );

          if (matchingItem != null) {
            try {
              final url = await matchingItem.getDownloadURL();
              return config.copyWith(imageAsset: url);
            } catch (e) {
              debugPrint(
                'Failed to get download URL for BHK ${config.bhk}: $e',
              );
            }
          }
          return config;
        }),
      );
    } catch (e) {
      debugPrint('Failed to fetch BHK configs from Storage: $e');
      return BhkConfig.allConfigs;
    }
  }

  EstimatorQuote calculateEstimate({
    required String quoteName,
    required String bhk,
    required String purpose,
    required String packageId,
    required List<PackageConfig> packages,
  }) {
    final bhkConfig = BhkConfig.allConfigs.firstWhere(
      (c) => c.bhk.toUpperCase() == bhk.toUpperCase(),
      orElse: () => BhkConfig.allConfigs.first,
    );

    final purposeInfo = EstimatorPurposeInfo.allPurposes.firstWhere(
      (p) => p.id.toLowerCase() == purpose.toLowerCase(),
      orElse: () => EstimatorPurposeInfo.allPurposes.first,
    );

    final availablePackages = packages.isNotEmpty
        ? packages
        : PackageConfig.allPackages;
    final package = availablePackages.firstWhere(
      (pkg) => pkg.id.toLowerCase() == packageId.toLowerCase(),
      orElse: () => availablePackages.length > 1
          ? availablePackages[1]
          : availablePackages.first,
    );

    final area = bhkConfig.approxAreaSqFt;
    final baseCost = area * package.ratePerSqFt;
    final multiplier = purposeInfo.multiplier;

    final estimatedAvg = baseCost * multiplier;
    final minCost = estimatedAvg * 0.90;
    final maxCost = estimatedAvg * 1.10;

    // Room breakdown (approximate percentage share)
    final roomBreakdown = <String, double>{
      'Modular Kitchen': estimatedAvg * 0.32,
      'Living & Dining': estimatedAvg * 0.28,
      'Bedrooms & Wardrobes': estimatedAvg * 0.25,
      'Bathrooms & Lighting': estimatedAvg * 0.10,
      'Civil, Paint & Electrical': estimatedAvg * 0.05,
    };

    return EstimatorQuote(
      id: 'quote_${DateTime.now().millisecondsSinceEpoch}',
      quoteName: quoteName.trim().isEmpty ? 'Quote 1' : quoteName.trim(),
      bhk: bhkConfig.bhk,
      purpose: purposeInfo.label,
      packageTitle: package.title,
      ratePerSqFt: package.ratePerSqFt,
      approxAreaSqFt: area,
      estimatedCostMin: minCost,
      estimatedCostMax: maxCost,
      createdAt: DateTime.now(),
      roomBreakdown: roomBreakdown,
    );
  }

  Future<List<EstimatorQuote>> loadSavedQuotes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = prefs.getStringList(_quotesKey);
      if (jsonList == null || jsonList.isEmpty) {
        return [];
      }

      final savedQuotes = jsonList.map((item) {
        final map = jsonDecode(item) as Map<String, dynamic>;
        final breakdownMap =
            (map['roomBreakdown'] as Map<String, dynamic>?) ?? {};
        final convertedBreakdown = breakdownMap.map(
          (k, v) => MapEntry(k, (v as num).toDouble()),
        );

        return EstimatorQuote(
          id: map['id'] as String,
          quoteName: map['quoteName'] as String,
          bhk: map['bhk'] as String,
          purpose: map['purpose'] as String,
          packageTitle: (map['packageTitle'] as String?) ?? 'Modern Package',
          ratePerSqFt: (map['ratePerSqFt'] as num?)?.toDouble() ?? 1500,
          approxAreaSqFt: (map['approxAreaSqFt'] as num?)?.toInt() ?? 960,
          estimatedCostMin: (map['estimatedCostMin'] as num).toDouble(),
          estimatedCostMax: (map['estimatedCostMax'] as num).toDouble(),
          createdAt:
              DateTime.tryParse(map['createdAt'] as String? ?? '') ??
              DateTime.now(),
          itemsSummaryText: map['itemsSummaryText'] as String?,
          roomBreakdown: convertedBreakdown,
        );
      }).toList();
      final normalizedQuotes = <EstimatorQuote>[];
      var splitProductQuote = false;
      for (final quote in savedQuotes) {
        if (!quote.isProductQuote || quote.roomBreakdown.length < 2) {
          normalizedQuotes.add(quote);
          continue;
        }

        splitProductQuote = true;
        var index = 0;
        for (final entry in quote.roomBreakdown.entries) {
          normalizedQuotes.add(
            quote.copyWith(
              id: '${EstimatorQuote.productQuoteIdPrefix}${quote.id}_${index++}',
              estimatedCostMin: entry.value,
              estimatedCostMax: entry.value,
              roomBreakdown: {entry.key: entry.value},
            ),
          );
        }
      }

      if (splitProductQuote) {
        await _persistSavedQuotes(normalizedQuotes);
      }
      return normalizedQuotes;
    } catch (_) {
      return [];
    }
  }

  Future<void> saveQuote(EstimatorQuote quote) async {
    try {
      final quotes = await loadSavedQuotes();
      quotes.removeWhere((q) => q.id == quote.id);
      if (quote.isProductQuote) {
        quotes.add(quote);
      } else {
        quotes.insert(0, quote);
      }
      await _persistSavedQuotes(quotes);
    } catch (error, stackTrace) {
      debugPrint('Failed to save estimator quote: $error');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<void> saveProductQuotes(
    List<EstimatorQuote> productQuotes, {
    String? removeQuoteId,
  }) async {
    try {
      final quotes = await loadSavedQuotes();
      if (removeQuoteId != null) {
        quotes.removeWhere((quote) => quote.id == removeQuoteId);
      }
      for (final quote in productQuotes) {
        quotes.removeWhere((savedQuote) => savedQuote.id == quote.id);
        quotes.add(quote);
      }
      await _persistSavedQuotes(quotes);
    } catch (error, stackTrace) {
      debugPrint('Failed to save product quotes: $error');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<void> deleteQuote(String quoteId) async {
    try {
      final quotes = await loadSavedQuotes();
      quotes.removeWhere((q) => q.id == quoteId);
      await _persistSavedQuotes(quotes);
    } catch (_) {}
  }

  Future<void> _persistSavedQuotes(List<EstimatorQuote> quotes) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = quotes
        .map(
          (quote) => jsonEncode({
            'id': quote.id,
            'quoteName': quote.quoteName,
            'bhk': quote.bhk,
            'purpose': quote.purpose,
            'packageTitle': quote.packageTitle,
            'ratePerSqFt': quote.ratePerSqFt,
            'approxAreaSqFt': quote.approxAreaSqFt,
            'estimatedCostMin': quote.estimatedCostMin,
            'estimatedCostMax': quote.estimatedCostMax,
            'createdAt': quote.createdAt.toIso8601String(),
            'itemsSummaryText': quote.itemsSummaryText,
            'roomBreakdown': quote.roomBreakdown,
          }),
        )
        .toList();
    await prefs.setStringList(_quotesKey, encoded);
  }
}

final estimatorRepositoryProvider = Provider<EstimatorRepository>((ref) {
  return EstimatorRepository();
});
