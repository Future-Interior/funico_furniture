import 'package:flutter/foundation.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/utils/formatters.dart';

@immutable
class BhkConfig {
  final String bhk; // '1BHK', '2BHK', '3BHK', '4BHK', '5BHK'
  final String title;
  final String subtitle;
  final int approxAreaSqFt;
  final double baseCostMin;
  final double baseCostMax;
  final String samplePlanText;
  final String imageAsset;
  final List<String> roomHighlights;

  const BhkConfig({
    required this.bhk,
    required this.title,
    required this.subtitle,
    required this.approxAreaSqFt,
    required this.baseCostMin,
    required this.baseCostMax,
    required this.samplePlanText,
    required this.imageAsset,
    required this.roomHighlights,
  });

  BhkConfig copyWith({
    String? bhk,
    String? title,
    String? subtitle,
    int? approxAreaSqFt,
    double? baseCostMin,
    double? baseCostMax,
    String? samplePlanText,
    String? imageAsset,
    List<String>? roomHighlights,
  }) {
    return BhkConfig(
      bhk: bhk ?? this.bhk,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      approxAreaSqFt: approxAreaSqFt ?? this.approxAreaSqFt,
      baseCostMin: baseCostMin ?? this.baseCostMin,
      baseCostMax: baseCostMax ?? this.baseCostMax,
      samplePlanText: samplePlanText ?? this.samplePlanText,
      imageAsset: imageAsset ?? this.imageAsset,
      roomHighlights: roomHighlights ?? this.roomHighlights,
    );
  }

  static const String _storage3dBase =
      'https://firebasestorage.googleapis.com/v0/b/funica-9a16a.firebasestorage.app/o/3Dimg%2F';

  static const List<BhkConfig> allConfigs = [
    BhkConfig(
      bhk: '1BHK',
      title: '1 BHK Apartment',
      subtitle: 'Compact & Modern Living Space',
      approxAreaSqFt: 580,
      baseCostMin: 180000,
      baseCostMax: 260000,
      samplePlanText: '1BHK 3D View',
      imageAsset: '${_storage3dBase}1BHK.webp?alt=media',
      roomHighlights: [
        '1 Master Bedroom',
        'Living Room & Dining',
        'Modular Kitchen',
        '1 Bathroom & Balcony',
      ],
    ),
    BhkConfig(
      bhk: '2BHK',
      title: '2 BHK Apartment',
      subtitle: 'Comfortable Family Home',
      approxAreaSqFt: 960,
      baseCostMin: 320000,
      baseCostMax: 450000,
      samplePlanText: '2BHK 3D View',
      imageAsset: '${_storage3dBase}2BHK.webp?alt=media',
      roomHighlights: [
        '2 Bedrooms (Master + Guest)',
        'Spacious Living & Dining Area',
        'Modular Kitchen with Chimney',
        '2 Bathrooms & Utility Balcony',
      ],
    ),
    BhkConfig(
      bhk: '3BHK',
      title: '3 BHK Apartment',
      subtitle: 'Spacious & Elegant Residence',
      approxAreaSqFt: 1480,
      baseCostMin: 490000,
      baseCostMax: 680000,
      samplePlanText: '3BHK 3D View',
      imageAsset: '${_storage3dBase}3BHK.webp?alt=media',
      roomHighlights: [
        '3 Bedrooms with Custom Wardrobes',
        'Grand Living Room with TV Unit',
        'Designer Modular Kitchen',
        '3 Bathrooms & 2 Balconies',
      ],
    ),
    BhkConfig(
      bhk: '4BHK',
      title: '4 BHK Luxury Apartment',
      subtitle: 'Premium Architectural Interior',
      approxAreaSqFt: 2150,
      baseCostMin: 720000,
      baseCostMax: 990000,
      samplePlanText: '4BHK 3D View',
      imageAsset: '${_storage3dBase}4BHK.webp?alt=media',
      roomHighlights: [
        '4 Bedrooms with Ensuite Facilities',
        'Luxury Living & Formal Dining',
        'Island Modular Kitchen & Pantry',
        '4 Bathrooms & Deck Area',
      ],
    ),
    BhkConfig(
      bhk: '5BHK',
      title: '5 BHK Penthouse / Villa',
      subtitle: 'Ultra-Luxury Custom Architecture',
      approxAreaSqFt: 3200,
      baseCostMin: 1050000,
      baseCostMax: 1480000,
      samplePlanText: '5BHK 3D View',
      imageAsset: '${_storage3dBase}5BHK.webp?alt=media',
      roomHighlights: [
        '5 Deluxe Suites / Bedrooms',
        'Double Height Living Lounge',
        'Chef Kitchen with Wet Area',
        'Private Terrace & Home Theatre',
      ],
    ),
  ];
}

@immutable
class EstimatorPurposeInfo {
  final String id;
  final String label;
  final double multiplier;
  final String description;

  const EstimatorPurposeInfo({
    required this.id,
    required this.label,
    required this.multiplier,
    required this.description,
  });

  static const List<EstimatorPurposeInfo> allPurposes = [
    EstimatorPurposeInfo(
      id: 'Renovate',
      label: 'Renovate',
      multiplier: 1.0,
      description: 'Upgrade & refresh existing woodwork, paint, and fittings.',
    ),
    EstimatorPurposeInfo(
      id: 'New Home',
      label: 'New Home',
      multiplier: 1.25,
      description: 'Complete interior from scratch for bare shell possession.',
    ),
    EstimatorPurposeInfo(
      id: 'Custom Design',
      label: 'Custom Design',
      multiplier: 1.40,
      description: 'Architect-crafted tailored luxury concepts & furniture.',
    ),
    EstimatorPurposeInfo(
      id: 'Civil Work',
      label: 'Civil Work',
      multiplier: 0.70,
      description: 'Flooring, false ceiling, plumbing, and wall modification.',
    ),
    EstimatorPurposeInfo(
      id: 'Others',
      label: 'Others',
      multiplier: 0.95,
      description: 'Partial room makeover or selective upgrades.',
    ),
  ];
}

@immutable
class PackageConfig {
  final String id; // 'basic', 'modern', 'deluxe', 'premium', 'luxury'
  final String title;
  final double ratePerSqFt;
  final String imageAsset;
  final List<String> images;
  final String description;
  final int order;

  const PackageConfig({
    required this.id,
    required this.title,
    required this.ratePerSqFt,
    required this.imageAsset,
    required this.images,
    required this.description,
    this.order = 0,
  });

  /// Creates a PackageConfig from Firestore document data.
  factory PackageConfig.fromFirestore(String docId, Map<String, dynamic> data) {
    final coverImage =
        (data['coverImagePath'] as String?) ??
        (data['coverImage'] as String?) ??
        AppAssets.pkgModern;
    final rawImages = data['imagePaths'] ?? data['images'];
    final imagesList = rawImages is List
        ? rawImages
              .whereType<String>()
              .where((image) => image.trim().isNotEmpty)
              .toList()
        : <String>[];
    return PackageConfig(
      id: docId,
      title: (data['title'] as String?) ?? docId,
      ratePerSqFt: (data['ratePerSqFt'] as num?)?.toDouble() ?? 1000,
      imageAsset: coverImage,
      images: imagesList.isEmpty ? [coverImage] : imagesList,
      description: (data['description'] as String?) ?? '',
      order: (data['order'] as num?)?.toInt() ?? 0,
    );
  }

  String get formattedRate {
    final rateInt = ratePerSqFt.toInt();
    final formatted = rateInt.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => ',',
    );
    return '₹$formatted /sqft';
  }

  static const String _storageBase =
      'https://firebasestorage.googleapis.com/v0/b/funica-9a16a.firebasestorage.app/o/';

  static const List<PackageConfig> allPackages = [
    PackageConfig(
      id: 'basic',
      title: 'Basic Package',
      ratePerSqFt: 1500,
      imageAsset: AppAssets.pkgBasic,
      images: [
        '${_storageBase}packages%2Fbasic%2FTv%20unit%2F1BHK.jpg?alt=media',
        '${_storageBase}packages%2Fbasic%2FTv%20unit%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fbasic%2FTv%20unit%2F3BHK.webp?alt=media',
        '${_storageBase}packages%2Fbasic%2Fsofa%2F1BHK.jpg?alt=media',
        '${_storageBase}packages%2Fbasic%2Fsofa%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fbasic%2Fsofa%2F3BHK.jpg?alt=media',
        '${_storageBase}packages%2Fbasic%2Fbed%2F1BHK.jpg?alt=media',
        '${_storageBase}packages%2Fbasic%2Fbed%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fbasic%2Fbed%2F3BHK.jpg?alt=media',
        '${_storageBase}packages%2Fbasic%2Fkitchen%20cabinet%2F1BHK.jpg?alt=media',
        '${_storageBase}packages%2Fbasic%2Fkitchen%20cabinet%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fbasic%2Fkitchen%20cabinet%2F3BHK.jpg?alt=media',
        '${_storageBase}packages%2Fbasic%2Fdinning%20table%2F1BHK.jpg?alt=media',
        '${_storageBase}packages%2Fbasic%2Fdinning%20table%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fbasic%2Fdinning%20table%2F3BHK.jpg?alt=media',
        '${_storageBase}packages%2Fbasic%2Fwardrobe%2F1BHK.jpg?alt=media',
        '${_storageBase}packages%2Fbasic%2Fwardrobe%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fbasic%2Fwardrobe%2F3BHK.jpg?alt=media',
        '${_storageBase}packages%2Fbasic%2Ftemple%2F1BHK.jpg?alt=media',
        '${_storageBase}packages%2Fbasic%2Ftemple%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fbasic%2Ftemple%2F3BHK.jpg?alt=media',
        '${_storageBase}packages%2Fbasic%2Fcenter%20table%2F1BHK.jpg?alt=media',
        '${_storageBase}packages%2Fbasic%2Fcenter%20table%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fbasic%2Fcenter%20table%2F3BHK.jpg?alt=media',
        '${_storageBase}packages%2Fbasic%2Fdressing%20table%2F1BHK.jpg?alt=media',
        '${_storageBase}packages%2Fbasic%2Fdressing%20table%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fbasic%2Fdressing%20table%2F3BHK.jpg?alt=media',
        '${_storageBase}packages%2Fbasic%2Fside%20table%2F1BHK.jpg?alt=media',
        '${_storageBase}packages%2Fbasic%2Fside%20table%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fbasic%2Fside%20table%2F3BHK.jpg?alt=media',
        '${_storageBase}packages%2Fbasic%2Fstudy%20table%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fbasic%2Fstudy%20table%2F3BHK.jpg?alt=media',
        AppAssets.pkgBasic,
      ],
      description:
          'Essential woodwork, standard laminates, and clean finishes.',
    ),
    PackageConfig(
      id: 'modern',
      title: 'Modern Package',
      ratePerSqFt: 1500,
      imageAsset: AppAssets.pkgModern,
      images: [
        '${_storageBase}packages%2Fmodern%2FTV%20Unit%2F1BHK.jpg?alt=media',
        '${_storageBase}packages%2Fmodern%2FTV%20Unit%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fmodern%2FTV%20Unit%2F3BHK.jpg?alt=media',
        '${_storageBase}packages%2Fmodern%2FSofa%2F1BHK.jpg?alt=media',
        '${_storageBase}packages%2Fmodern%2FSofa%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fmodern%2FSofa%2F3BHK.jpg?alt=media',
        '${_storageBase}packages%2Fmodern%2Fbed%2F1BHK.jpg?alt=media',
        '${_storageBase}packages%2Fmodern%2Fbed%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fmodern%2Fbed%2F3BHK.jpg?alt=media',
        '${_storageBase}packages%2Fmodern%2FKitchen%20Cabinet%2F1BHK.jpg?alt=media',
        '${_storageBase}packages%2Fmodern%2FKitchen%20Cabinet%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fmodern%2FKitchen%20Cabinet%2F3BHK.jpg?alt=media',
        '${_storageBase}packages%2Fmodern%2FWardrobe%2F1BHK.jpg?alt=media',
        '${_storageBase}packages%2Fmodern%2FWardrobe%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fmodern%2FWardrobe%2F3BHK.jpg?alt=media',
        '${_storageBase}packages%2Fmodern%2FTemple%2F1BHK.jpg?alt=media',
        '${_storageBase}packages%2Fmodern%2FTemple%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fmodern%2FTemple%2F3BHK.png?alt=media',
        '${_storageBase}packages%2Fmodern%2FDressing%20Table%2F1BHK.jpg?alt=media',
        '${_storageBase}packages%2Fmodern%2FDressing%20Table%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fmodern%2FDressing%20Table%2F3BHK.jpg?alt=media',
        '${_storageBase}packages%2Fmodern%2FSide%20Table%2F1BHK.jpg?alt=media',
        '${_storageBase}packages%2Fmodern%2FSide%20Table%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fmodern%2FSide%20Table%2F3BHK.jpg?alt=media',
        '${_storageBase}packages%2Fmodern%2FStudy%20Table%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fmodern%2FStudy%20Table%2F3BHK.jpg?alt=media',
        AppAssets.pkgModern,
      ],
      description:
          'Contemporary TV wall, designer ceiling, and ambient lighting.',
    ),
    PackageConfig(
      id: 'deluxe',
      title: 'Deluxe Package',
      ratePerSqFt: 2000,
      imageAsset: AppAssets.pkgDeluxe,
      images: [
        '${_storageBase}packages%2Fdeluxe%2FTV%20Unit%2F1BHK.webp?alt=media',
        '${_storageBase}packages%2Fdeluxe%2FTV%20Unit%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fdeluxe%2FTV%20Unit%2F3BHK.PNG?alt=media',
        '${_storageBase}packages%2Fdeluxe%2FSofa%2F1BHK.jpg?alt=media',
        '${_storageBase}packages%2Fdeluxe%2FSofa%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fdeluxe%2FSofa%2F3BHK.jpg?alt=media',
        '${_storageBase}packages%2Fdeluxe%2Fbed%2F1BHK.jpg?alt=media',
        '${_storageBase}packages%2Fdeluxe%2Fbed%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fdeluxe%2Fbed%2F3BHK.jpg?alt=media',
        '${_storageBase}packages%2Fdeluxe%2FKitchen%20Cabinet%2F1BHK.jpg?alt=media',
        '${_storageBase}packages%2Fdeluxe%2FKitchen%20Cabinet%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fdeluxe%2FKitchen%20Cabinet%2F3BHK.jpg?alt=media',
        '${_storageBase}packages%2Fdeluxe%2FWardrobe%2F1BHK.jpg?alt=media',
        '${_storageBase}packages%2Fdeluxe%2FWardrobe%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fdeluxe%2FWardrobe%2F3BHK.png?alt=media',
        '${_storageBase}packages%2Fdeluxe%2FTemple%2F1BHK.jpg?alt=media',
        '${_storageBase}packages%2Fdeluxe%2FTemple%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fdeluxe%2FTemple%2F3BHK.jpg?alt=media',
        '${_storageBase}packages%2Fdeluxe%2FDressing%20Table%2F1BHK.jpg?alt=media',
        '${_storageBase}packages%2Fdeluxe%2FDressing%20Table%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fdeluxe%2FDressing%20Table%2F3BHK.jpg?alt=media',
        '${_storageBase}packages%2Fdeluxe%2FSide%20Table%2F1BHK.jpg?alt=media',
        '${_storageBase}packages%2Fdeluxe%2FSide%20Table%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fdeluxe%2FSide%20Table%2F3BHK.jpg?alt=media',
        '${_storageBase}packages%2Fdeluxe%2FStudy%20Table%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fdeluxe%2FStudy%20Table%2F3BHK.jpg?alt=media',
        AppAssets.pkgDeluxe,
      ],
      description:
          'High-gloss acrylics, custom mandir/cabinetry, and luxury lights.',
    ),
    PackageConfig(
      id: 'premium',
      title: 'Premium Package',
      ratePerSqFt: 2500,
      imageAsset: AppAssets.pkgPremium,
      images: [
        '${_storageBase}packages%2Fpremium%2FTv%20unit%2F1BHK.jpg?alt=media',
        '${_storageBase}packages%2Fpremium%2FTv%20unit%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fpremium%2FTv%20unit%2F3BHK.jpg?alt=media',
        '${_storageBase}packages%2Fpremium%2Fsofa%2F1BHK.jpg?alt=media',
        '${_storageBase}packages%2Fpremium%2Fsofa%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fpremium%2Fsofa%2F3BHK.jpg?alt=media',
        '${_storageBase}packages%2Fpremium%2Fbed%2F1BHK.jpg?alt=media',
        '${_storageBase}packages%2Fpremium%2Fbed%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fpremium%2Fbed%2F3BHK.jpg?alt=media',
        '${_storageBase}packages%2Fpremium%2Fkitchen%20cabinet%2F1BHK.jpg?alt=media',
        '${_storageBase}packages%2Fpremium%2Fkitchen%20cabinet%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fpremium%2Fkitchen%20cabinet%2F3BHK.PNG?alt=media',
        '${_storageBase}packages%2Fpremium%2Fdinning%20table%2F1BHK.jpg?alt=media',
        '${_storageBase}packages%2Fpremium%2Fdinning%20table%2F2BHK.png?alt=media',
        '${_storageBase}packages%2Fpremium%2Fdinning%20table%2F3BHK.jpg?alt=media',
        '${_storageBase}packages%2Fpremium%2Fwardrobe%2F1BHK.jpg?alt=media',
        '${_storageBase}packages%2Fpremium%2Fwardrobe%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fpremium%2Fwardrobe%2F3BHK.jpg?alt=media',
        '${_storageBase}packages%2Fpremium%2Ftemple%2F1BHK.jpg?alt=media',
        '${_storageBase}packages%2Fpremium%2Ftemple%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fpremium%2Ftemple%2F3BHK.png?alt=media',
        '${_storageBase}packages%2Fpremium%2Fcenter%20table%2F1BHK.jpg?alt=media',
        '${_storageBase}packages%2Fpremium%2Fcenter%20table%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fpremium%2Fcenter%20table%2F3BHK.jpg?alt=media',
        '${_storageBase}packages%2Fpremium%2Fdressing%20table%2F1BHK.jpg?alt=media',
        '${_storageBase}packages%2Fpremium%2Fdressing%20table%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fpremium%2Fdressing%20table%2F3BHK.jpg?alt=media',
        '${_storageBase}packages%2Fpremium%2Fside%20table%2F1BHK.jpg?alt=media',
        '${_storageBase}packages%2Fpremium%2Fside%20table%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fpremium%2Fside%20table%2F3BHK.jpg?alt=media',
        '${_storageBase}packages%2Fpremium%2Fstudy%20table%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fpremium%2Fstudy%20table%2F3BHK.jpg?alt=media',
        AppAssets.pkgPremium,
      ],
      description:
          'Back-lit marble TV backdrop, fluted panels, and velvet seating.',
    ),
    PackageConfig(
      id: 'luxury',
      title: 'Luxury Package',
      ratePerSqFt: 3000,
      imageAsset: AppAssets.pkgLuxury,
      images: [
        '${_storageBase}packages%2Fluxury%2FTV%20Unit%2F1BHK.jpg?alt=media',
        '${_storageBase}packages%2Fluxury%2FTV%20Unit%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fluxury%2FTV%20Unit%2F3BHK.jpg?alt=media',
        '${_storageBase}packages%2Fluxury%2FSofa%2F1BHK.jpg?alt=media',
        '${_storageBase}packages%2Fluxury%2FSofa%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fluxury%2FSofa%2F3BHK.jpg?alt=media',
        '${_storageBase}packages%2Fluxury%2FBed%2F1BHK.jpg?alt=media',
        '${_storageBase}packages%2Fluxury%2FBed%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fluxury%2FBed%2F3BHK.jpg?alt=media',
        '${_storageBase}packages%2Fluxury%2FDining%20Table%2F1BHK.jpg?alt=media',
        '${_storageBase}packages%2Fluxury%2FDining%20Table%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fluxury%2FDining%20Table%2F3BHK.jpg?alt=media',
        '${_storageBase}packages%2Fluxury%2FKitchen%20Cabinet%2F1BHK.jpg?alt=media',
        '${_storageBase}packages%2Fluxury%2FKitchen%20Cabinet%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fluxury%2FKitchen%20Cabinet%2F3BHK.jpg?alt=media',
        '${_storageBase}packages%2Fluxury%2FWardrobe%2F1BHK.jpg?alt=media',
        '${_storageBase}packages%2Fluxury%2FWardrobe%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fluxury%2FWardrobe%2F3BHK.jpg?alt=media',
        '${_storageBase}packages%2Fluxury%2FTemple%2FIN%20ALL.jpg?alt=media',
        '${_storageBase}packages%2Fluxury%2FCenter%20Table%2F1BHK.jpg?alt=media',
        '${_storageBase}packages%2Fluxury%2FCenter%20Table%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fluxury%2FCenter%20Table%2F3BHK.jpg?alt=media',
        '${_storageBase}packages%2Fluxury%2FDressing%20Table%2F1BHK.jpg?alt=media',
        '${_storageBase}packages%2Fluxury%2FDressing%20Table%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fluxury%2FDressing%20Table%2F3BHK.jpg?alt=media',
        '${_storageBase}packages%2Fluxury%2FSide%20Table%2F1BHK.jpg?alt=media',
        '${_storageBase}packages%2Fluxury%2FSide%20Table%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fluxury%2FSide%20Table%2F3BHK.jpg?alt=media',
        '${_storageBase}packages%2Fluxury%2FStudy%20Table%2F2BHK.jpg?alt=media',
        '${_storageBase}packages%2Fluxury%2FStudy%20Table%2F3BHK.jpg?alt=media',
        AppAssets.pkgLuxury,
      ],
      description: 'Ultra-luxurious veneer, Italian marble, and motorized modular elements.',
    ),
  ];
}

@immutable
class EstimatorQuote {
  static const productQuoteId = 'estimator_product_quote';
  static const productQuoteIdPrefix = '${productQuoteId}_';

  final String id;
  final String quoteName;
  final String bhk;
  final String purpose;
  final String packageTitle;
  final double ratePerSqFt;
  final int approxAreaSqFt;
  final double estimatedCostMin;
  final double estimatedCostMax;
  final DateTime createdAt;
  final Map<String, double> roomBreakdown;
  final String? itemsSummaryText;

  const EstimatorQuote({
    required this.id,
    required this.quoteName,
    required this.bhk,
    required this.purpose,
    this.packageTitle = 'Modern Package',
    this.ratePerSqFt = 1500,
    this.approxAreaSqFt = 960,
    required this.estimatedCostMin,
    required this.estimatedCostMax,
    required this.createdAt,
    required this.roomBreakdown,
    this.itemsSummaryText,
  });

  EstimatorQuote copyWith({
    String? id,
    String? quoteName,
    String? bhk,
    String? purpose,
    String? packageTitle,
    double? ratePerSqFt,
    int? approxAreaSqFt,
    double? estimatedCostMin,
    double? estimatedCostMax,
    DateTime? createdAt,
    Map<String, double>? roomBreakdown,
    String? itemsSummaryText,
  }) {
    return EstimatorQuote(
      id: id ?? this.id,
      quoteName: quoteName ?? this.quoteName,
      bhk: bhk ?? this.bhk,
      purpose: purpose ?? this.purpose,
      packageTitle: packageTitle ?? this.packageTitle,
      ratePerSqFt: ratePerSqFt ?? this.ratePerSqFt,
      approxAreaSqFt: approxAreaSqFt ?? this.approxAreaSqFt,
      estimatedCostMin: estimatedCostMin ?? this.estimatedCostMin,
      estimatedCostMax: estimatedCostMax ?? this.estimatedCostMax,
      createdAt: createdAt ?? this.createdAt,
      roomBreakdown: roomBreakdown ?? this.roomBreakdown,
      itemsSummaryText: itemsSummaryText ?? this.itemsSummaryText,
    );
  }

  bool get isProductQuote =>
      id == productQuoteId || id.startsWith(productQuoteIdPrefix);

  List<String> get productNames =>
      roomBreakdown.keys.map(productNameForBreakdownKey).toList();

  String productNameForBreakdownKey(String key) {
    final packagePrefix = packageTitle.isEmpty ? '' : '$packageTitle - ';
    if (packagePrefix.isNotEmpty && key.startsWith(packagePrefix)) {
      return key.substring(packagePrefix.length);
    }
    return productNameFromBreakdownKey(key);
  }

  String get displayName {
    if (!isProductQuote) return quoteName;
    return productNames.length == 1 ? productNames.first : 'Selected Products';
  }

  String get formattedCostRange {
    if (estimatedCostMin == estimatedCostMax) {
      return formatCurrency(estimatedCostMin);
    }
    final minStr = formatCurrency(estimatedCostMin);
    final maxStr = formatCurrency(estimatedCostMax);
    return '$minStr - $maxStr';
  }

  String get formattedUpdatedTime {
    final diff = DateTime.now().difference(createdAt);
    if (diff.inDays >= 7 && diff.inDays < 30) {
      final weeks = (diff.inDays / 7).floor();
      return 'Updated ${weeks}w ago';
    } else if (diff.inDays > 0 && diff.inDays < 7) {
      return 'Updated ${diff.inDays}d ago';
    } else if (diff.inHours > 0 && diff.inDays == 0) {
      return 'Updated ${diff.inHours}h ago';
    }
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return 'Updated ${months[createdAt.month - 1]} ${createdAt.day}, ${createdAt.year}';
  }

  String get itemsSummary {
    if (isProductQuote) {
      return productNames.length == 1
          ? '1 product added to My Quotes'
          : '${productNames.length} products added to My Quotes';
    }
    if (itemsSummaryText != null && itemsSummaryText!.isNotEmpty) {
      return itemsSummaryText!;
    }
    final roomCount = roomBreakdown.length;
    final firstItem = roomBreakdown.keys.isNotEmpty
        ? roomBreakdown.keys.first
        : 'Interior Items';
    return '$roomCount items ($firstItem, $approxAreaSqFt sqft...)';
  }

  static String formatCurrency(double amount) {
    return CurrencyFormatter.inRupees(amount);
  }

  static String productNameFromBreakdownKey(String key) {
    final packageSeparator = key.indexOf(' - ');
    if (packageSeparator < 0) return key;

    final packageName = key.substring(0, packageSeparator);
    final isPackageTitle =
        packageName.toLowerCase().endsWith('package') ||
        PackageConfig.allPackages.any(
          (package) => package.title == packageName,
        );
    return isPackageTitle
        ? key.substring(packageSeparator + ' - '.length)
        : key;
  }
}

@immutable
class EstimatorQuoteTarget {
  const EstimatorQuoteTarget({required this.id, required this.name});

  final String id;
  final String name;
}

List<EstimatorQuoteTarget> estimatorQuoteTargets(
  List<EstimatorQuote> savedQuotes,
) {
  const defaultQuoteNames = ['Quote 1', 'Quote 2', 'Quote 3'];
  final targets = <EstimatorQuoteTarget>[];

  for (var index = 0; index < defaultQuoteNames.length; index++) {
    final name = defaultQuoteNames[index];
    EstimatorQuote? existingQuote;
    for (final quote in savedQuotes) {
      if (quote.quoteName.trim().toLowerCase() == name.toLowerCase()) {
        existingQuote = quote;
        break;
      }
    }
    targets.add(
      EstimatorQuoteTarget(
        id:
            existingQuote?.id ??
            '${EstimatorQuote.productQuoteIdPrefix}default_quote_${index + 1}',
        name: name,
      ),
    );
  }

  for (final quote in savedQuotes) {
    if (targets.any(
      (target) =>
          target.id == quote.id ||
          target.name.trim().toLowerCase() ==
              quote.quoteName.trim().toLowerCase(),
    )) {
      continue;
    }
    targets.add(EstimatorQuoteTarget(id: quote.id, name: quote.quoteName));
  }

  return targets;
}
