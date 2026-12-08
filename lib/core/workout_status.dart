/// Regla única para decidir si un entrenamiento está completo.
///
/// Está completo cuando no le quedan series pendientes y se realizó al
/// menos una. Una sesión con todo omitido, o recién iniciada, es incompleta.
/// No se guarda en la base: se calcula siempre a partir de las series.
bool isWorkoutComplete({required int pendingSets, required int completedSets}) {
  return pendingSets == 0 && completedSets > 0;
}
