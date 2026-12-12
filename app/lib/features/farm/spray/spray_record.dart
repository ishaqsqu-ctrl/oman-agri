import 'dart:convert';
import 'dart:math' as math;

import 'package:calc_engine/calc_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oman_agri/core/locale_controller.dart';
import 'package:oman_agri/features/store/store_repository.dart' show LabelInfo;

/// One planned or done spray on a farm (PLAN 2.2), kept on the phone.
@immutable
class SprayRecord {
  const SprayRecord({
    required this.id,
    required this.farmId,
    required this.pest,
    required this.productName,
    required this.label,
    required this.tankLitres,
    this.litresPerTree,
    this.litresPerHa,
    required this.plannedOn,
    this.plannedHarvest,
    this.doneAt,
  });
  final String id, farmId, pest, productName;
  final LabelInfo label;
  final double tankLitres;
  final double? litresPerTree, litresPerHa;
  final DateTime plannedOn;
  final DateTime? plannedHarvest, doneAt;

  /// The day that counts for the pre-harvest interval.
  DateTime get sprayDay => doneAt ?? plannedOn;

  PesticideLabel get engineLabel => PesticideLabel(
        dose: label.dose,
        basis: label.perHectare ? DoseBasis.perHectare : DoseBasis.perLitre,
        phiDays: label.phiDays,
        reiHours: label.reiHours ?? 0,
        rainFreeHours: label.rainFreeHours,
        moaGroup: label.moaGroup,
      );

  SprayRecord done(DateTime at) => SprayRecord(
        id: id,
        farmId: farmId,
        pest: pest,
        productName: productName,
        label: label,
        tankLitres: tankLitres,
        litresPerTree: litresPerTree,
        litresPerHa: litresPerHa,
        plannedOn: plannedOn,
        plannedHarvest: plannedHarvest,
        doneAt: at,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'farm': farmId,
        'pest': pest,
        'product': productName,
        'label': label.toJson(),
        'tank': tankLitres,
        'per_tree': ?litresPerTree,
        'per_ha': ?litresPerHa,
        'planned': plannedOn.toIso8601String(),
        'harvest': ?plannedHarvest?.toIso8601String(),
        'done': ?doneAt?.toIso8601String(),
      };

  static SprayRecord? tryParse(Object? j) {
    if (j is! Map) return null;
    final label = j['label'] is Map ? LabelInfo.tryParse(Map<String, dynamic>.from(j['label'] as Map)) : null;
    final planned = DateTime.tryParse('${j['planned']}');
    if (label == null || planned == null || j['id'] is! String) return null;
    return SprayRecord(
      id: j['id'] as String,
      farmId: j['farm'] as String? ?? '',
      pest: j['pest'] as String? ?? '',
      productName: j['product'] as String? ?? '',
      label: label,
      tankLitres: (j['tank'] as num?)?.toDouble() ?? 16,
      litresPerTree: (j['per_tree'] as num?)?.toDouble(),
      litresPerHa: (j['per_ha'] as num?)?.toDouble(),
      plannedOn: planned,
      plannedHarvest: DateTime.tryParse('${j['harvest']}'),
      doneAt: DateTime.tryParse('${j['done']}'),
    );
  }

  static String newId() => '${DateTime.now().microsecondsSinceEpoch}-${math.Random().nextInt(1 << 20)}';
}

/// The engine's numbers for one spray on a farm of [areaM2] with [trees].
SprayResult computeSpray(SprayRecord s, {required double areaM2, int? trees}) => spray(SprayRequest(
      label: s.engineLabel,
      tankLitres: s.tankLitres,
      litresPerTree: s.litresPerTree,
      trees: s.litresPerTree != null ? trees : null,
      litresPerHa: s.litresPerHa,
      areaM2: areaM2,
      packSize: s.label.packSize,
    ));

const spraysPrefKey = 'farm.sprays.v1';

final spraysProvider = NotifierProvider<SpraysController, List<SprayRecord>>(SpraysController.new);

class SpraysController extends Notifier<List<SprayRecord>> {
  @override
  List<SprayRecord> build() {
    final raw = ref.read(sharedPreferencesProvider).getString(spraysPrefKey);
    if (raw == null) return const [];
    try {
      return [for (final j in jsonDecode(raw) as List) ?SprayRecord.tryParse(j)];
    } catch (_) {
      return const [];
    }
  }

  Future<void> _save() =>
      ref.read(sharedPreferencesProvider).setString(spraysPrefKey, jsonEncode([for (final s in state) s.toJson()]));

  Future<void> add(SprayRecord s) async {
    state = [...state, s]..sort((a, b) => a.plannedOn.compareTo(b.plannedOn));
    await _save();
  }

  Future<void> markDone(String id, DateTime at) async {
    state = [for (final s in state) s.id == id ? s.done(at) : s];
    await _save();
  }

  Future<void> remove(String id) async {
    state = [for (final s in state) if (s.id != id) s];
    await _save();
  }
}
