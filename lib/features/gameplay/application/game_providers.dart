import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../settings/application/locale_notifier.dart';
import '../data/datasources/game_session_local_datasource.dart';
import '../data/repositories/game_session_repository_impl.dart';
import '../domain/engine/memory_engine.dart';
import '../domain/entities/game_phase.dart';
import '../domain/entities/grid_color.dart';
import '../domain/entities/grid_position.dart';
import '../domain/entities/memory_session.dart';
import '../domain/entities/mind_grid_board.dart';
import '../domain/repositories/game_session_repository.dart';
import 'game_controller.dart';
import 'game_timer_controller.dart';

/// Provider exposing the pure Dart MemoryEngine singleton.
final memoryEngineProvider = Provider<MemoryEngine>((ref) {
  return const MemoryEngine();
});

/// Provider for GameSessionLocalDataSource.
final gameSessionLocalDataSourceProvider =
    Provider<GameSessionLocalDataSource>((ref) {
  try {
    final prefs = ref.watch(sharedPreferencesProvider);
    return GameSessionLocalDataSourceImpl(preferences: prefs);
  } catch (_) {
    return GameSessionLocalDataSourceImpl();
  }
});

/// Provider for GameSessionRepository.
final gameSessionRepositoryProvider = Provider<GameSessionRepository>((ref) {
  final dataSource = ref.watch(gameSessionLocalDataSourceProvider);
  return GameSessionRepositoryImpl(localDataSource: dataSource);
});

/// FutureProvider checking if an active session can be recovered.
final hasSavedActiveSessionProvider = FutureProvider<bool>((ref) async {
  final repo = ref.watch(gameSessionRepositoryProvider);
  final session = await repo.loadActiveSession();
  return session != null;
});

/// Provider exposing the GameTimerController singleton.
final gameTimerControllerProvider = Provider<GameTimerController>((ref) {
  final controller = GameTimerController();
  ref.onDispose(() => controller.dispose());
  return controller;
});

/// Main provider managing the active MemorySession.
final gameControllerProvider =
    NotifierProvider<GameController, MemorySession>(GameController.new);

/// Selector for the active GamePhase.
final gamePhaseProvider = Provider<GamePhase>((ref) {
  return ref.watch(gameControllerProvider.select((s) => s.phase));
});

/// Selector for the board state.
final activeBoardProvider = Provider<MindGridBoard>((ref) {
  return ref.watch(gameControllerProvider.select((s) => s.board));
});

/// Selector for currently selected grid coordinate.
final selectedPositionProvider = Provider<GridPosition?>((ref) {
  return ref.watch(gameControllerProvider.select((s) => s.selectedPosition));
});

/// Selector for mistakes count.
final mistakesCountProvider = Provider<int>((ref) {
  return ref.watch(gameControllerProvider.select((s) => s.mistakesCount));
});

/// Selector for active color palette.
final activePaletteProvider = Provider<Set<GridColor>>((ref) {
  return ref.watch(gameControllerProvider.select((s) => s.activePalette));
});

/// Notifier managing persistent active palette color selection for tap-to-color and drag-and-drop.
class SelectedColorNotifier extends Notifier<GridColor?> {
  @override
  GridColor? build() => null;

  /// Selects a color or toggles it off if already active.
  void selectColor(GridColor color) {
    if (state == color) {
      state = null;
    } else {
      state = color;
    }
  }

  /// Sets the selected color explicitly.
  void setColor(GridColor? color) {
    state = color;
  }

  /// Clears active color selection.
  void clear() {
    state = null;
  }
}

/// Provider managing the active selected GridColor for persistent tap-to-color.
final selectedColorProvider =
    NotifierProvider<SelectedColorNotifier, GridColor?>(SelectedColorNotifier.new);
