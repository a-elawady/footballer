import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../legends/football_data.dart';
import '../legends/legend_models.dart';

const _lineupStorageKey = 'lineup_positions_v1';

const initialFormationPositions = <Offset>[
  Offset(0.50, 0.91),
  Offset(0.13, 0.70),
  Offset(0.38, 0.68),
  Offset(0.62, 0.68),
  Offset(0.87, 0.70),
  Offset(0.39, 0.49),
  Offset(0.61, 0.49),
  Offset(0.15, 0.28),
  Offset(0.85, 0.28),
  Offset(0.39, 0.12),
  Offset(0.61, 0.12),
];

class LineupSlot {
  final PlayerProfile? player;
  final Offset position;

  const LineupSlot({required this.player, required this.position});

  LineupSlot copyWith({
    PlayerProfile? player,
    Offset? position,
    bool clearPlayer = false,
  }) => LineupSlot(
    player: clearPlayer ? null : player ?? this.player,
    position: position ?? this.position,
  );
}

class LineupState {
  final List<LineupSlot> slots;
  final int activeSlot;
  final String? selectedPlayerId;

  const LineupState({
    required this.slots,
    this.activeSlot = 0,
    this.selectedPlayerId,
  });

  factory LineupState.initial() => LineupState(
    slots: initialFormationPositions
        .map((position) => LineupSlot(player: null, position: position))
        .toList(growable: false),
  );
}

final lineupProvider = StateNotifierProvider<LineupController, LineupState>(
  (ref) => LineupController(),
);

class LineupController extends StateNotifier<LineupState> {
  LineupController() : super(LineupState.initial());

  Future<void> _pendingPersistence = Future<void>.value();

  static final Map<String, PlayerProfile> _profiles = {
    for (final player in [...FootballData.players, ...FootballData.legends])
      player.id: player,
  };

  Future<void> restore() async {
    final preferences = await SharedPreferences.getInstance();
    final encoded = preferences.getString(_lineupStorageKey);
    if (encoded == null) return;
    try {
      final saved = jsonDecode(encoded) as List<dynamic>;
      final slots = List<LineupSlot>.generate(
        initialFormationPositions.length,
        (index) {
          if (index >= saved.length || saved[index] == null) {
            return LineupSlot(
              player: null,
              position: initialFormationPositions[index],
            );
          }
          final value = Map<String, dynamic>.from(saved[index] as Map);
          final x = (value['x'] as num?)?.toDouble();
          final y = (value['y'] as num?)?.toDouble();
          final player = _profiles[value['playerId'] as String?];
          return LineupSlot(
            player: player,
            position: Offset(
              (x ?? initialFormationPositions[index].dx).clamp(0.0, 1.0),
              (y ?? initialFormationPositions[index].dy).clamp(0.0, 1.0),
            ),
          );
        },
        growable: false,
      );
      final occupied = slots.indexWhere((slot) => slot.player == null);
      state = LineupState(
        slots: slots,
        activeSlot: occupied < 0 ? 0 : occupied,
        selectedPlayerId: slots
            .map((slot) => slot.player?.id)
            .whereType<String>()
            .firstOrNull,
      );
    } on FormatException {
      await preferences.remove(_lineupStorageKey);
    } on TypeError {
      await preferences.remove(_lineupStorageKey);
    }
  }

  void selectPlayer(String playerId) {
    state = LineupState(
      slots: state.slots,
      activeSlot: state.activeSlot,
      selectedPlayerId: playerId,
    );
  }

  void selectSlot(int index) {
    state = LineupState(
      slots: state.slots,
      activeSlot: index,
      selectedPlayerId: state.slots[index].player?.id ?? state.selectedPlayerId,
    );
  }

  int? addPlayer(PlayerProfile player, {Offset? position}) {
    final existing = state.slots.indexWhere(
      (slot) => slot.player?.id == player.id,
    );
    if (existing >= 0) {
      final next = [...state.slots];
      next[existing] = next[existing].copyWith(position: position);
      _update(next, activeSlot: existing, selectedPlayerId: player.id);
      return existing;
    }
    var target = state.activeSlot;
    if (state.slots[target].player != null) {
      target = state.slots.indexWhere((slot) => slot.player == null);
    }
    if (target < 0) return null;
    final next = [...state.slots];
    next[target] = LineupSlot(
      player: player,
      position: position ?? next[target].position,
    );
    final nextEmpty = next.indexWhere((slot) => slot.player == null);
    _update(
      next,
      activeSlot: nextEmpty < 0 ? target : nextEmpty,
      selectedPlayerId: player.id,
    );
    return target;
  }

  void movePlayer(int index, Offset normalizedPosition) {
    final next = [...state.slots];
    final position = Offset(
      normalizedPosition.dx.clamp(0.0, 1.0),
      normalizedPosition.dy.clamp(0.0, 1.0),
    );
    next[index] = next[index].copyWith(position: position);
    _update(
      next,
      activeSlot: state.activeSlot,
      selectedPlayerId: next[index].player?.id ?? state.selectedPlayerId,
    );
  }

  void removePlayer(int index) {
    final next = [...state.slots];
    final oldPlayer = next[index].player;
    next[index] = next[index].copyWith(clearPlayer: true);
    _update(
      next,
      activeSlot: index,
      selectedPlayerId: oldPlayer?.id == state.selectedPlayerId
          ? null
          : state.selectedPlayerId,
    );
  }

  void replacePlayer(int index, PlayerProfile player) {
    final duplicate = state.slots.indexWhere(
      (slot) => slot.player?.id == player.id,
    );
    final next = [...state.slots];
    if (duplicate >= 0 && duplicate != index) {
      next[duplicate] = next[duplicate].copyWith(clearPlayer: true);
    }
    next[index] = next[index].copyWith(player: player);
    _update(next, activeSlot: state.activeSlot, selectedPlayerId: player.id);
  }

  void _update(
    List<LineupSlot> slots, {
    required int activeSlot,
    required String? selectedPlayerId,
  }) {
    state = LineupState(
      slots: List.unmodifiable(slots),
      activeSlot: activeSlot,
      selectedPlayerId: selectedPlayerId,
    );
    _schedulePersistence();
  }

  void _schedulePersistence() {
    final value = state.slots
        .map((slot) {
          final player = slot.player;
          if (player == null) return null;
          return {
            'playerId': player.id,
            'x': slot.position.dx,
            'y': slot.position.dy,
          };
        })
        .toList(growable: false);
    final encoded = jsonEncode(value);
    _pendingPersistence = _pendingPersistence.then((_) async {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(_lineupStorageKey, encoded);
    });
  }

  Future<void> flushPersistence() => _pendingPersistence;
}
