import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Qué rutina está desplegada y si se está editando.
///
/// Solo una rutina puede estar desplegada a la vez.
class RoutinesUiState {
  const RoutinesUiState({this.expandedId, this.editing = false});

  final int? expandedId;
  final bool editing;

  bool isExpanded(int routineId) => expandedId == routineId;

  bool isEditing(int routineId) => expandedId == routineId && editing;
}

final routinesUiProvider =
    NotifierProvider<RoutinesUiNotifier, RoutinesUiState>(
      RoutinesUiNotifier.new,
    );

class RoutinesUiNotifier extends Notifier<RoutinesUiState> {
  @override
  RoutinesUiState build() => const RoutinesUiState();

  /// Despliega la rutina (contrayendo la anterior). Si ya estaba desplegada,
  /// la contrae.
  void toggle(int routineId) {
    state = state.expandedId == routineId
        ? const RoutinesUiState()
        : RoutinesUiState(expandedId: routineId);
  }

  /// Despliega una rutina, opcionalmente directo en modo edición.
  void expand(int routineId, {bool editing = false}) {
    state = RoutinesUiState(expandedId: routineId, editing: editing);
  }

  void startEditing(int routineId) {
    state = RoutinesUiState(expandedId: routineId, editing: true);
  }

  void stopEditing() {
    state = RoutinesUiState(expandedId: state.expandedId);
  }

  void collapse() {
    state = const RoutinesUiState();
  }
}
