import 'catalog.dart';

/// Métricas que cada página fixa mostra, para a leitura dar prioridade a elas.
const drivePageMetrics = [
  'speed', 'rpm', 'consumption', 'avgKmPerL', 'coolant', 'battery', 'load', 'throttle', //
  'tripDistance', 'tripFuel', 'fuelLph', 'maxSpeed',
];
/// Aba Dirigir do Android Auto, ao lado do velocímetro.
const carDriveMetrics = ['consumption', 'avgKmPerL', 'coolant', 'battery', 'load', 'throttle', 'intake'];
const enginePageMetrics = [
  'load', 'throttle', 'map', 'intake', 'timing', 'fuelLoop', 'o2s1', 'o2s2', 'trimShort', 'trimLong', //
];
const diagPageMetrics = ['distMil'];

/// PIDs a ler para mostrar [metricIds]. De cada grupo de alternativas fica a primeira que o carro
/// tem; com o carro ainda desconhecido, a preferida.
Set<int> pidsFor(Iterable<String> metricIds, Set<int>? supported) {
  bool has(int pid) => supported == null || supported.contains(pid);
  return {
    for (final id in metricIds)
      if (metricById(id) case final m? when m.availableWith(supported)) ...[
        for (final alternatives in m.needs) alternatives.firstWhere(has),
        ...m.uses.where(has),
      ],
  };
}
