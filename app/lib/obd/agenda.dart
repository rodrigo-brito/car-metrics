import 'dart:math';

/// Tensão lida pelo próprio adaptador (`ATRV`). Não é PID; entra na agenda com este número.
const readVoltage = 0;

/// Lidos mesmo fora da tela: os alertas usam temperatura, tensão e luz de injeção, e o consumo
/// sem MAF usa a temperatura de admissão.
const mandatoryReads = {0x05, readVoltage, 0x01, 0x0F};

/// Mudam devagar: basta reler de tempos em tempos.
const slowReads = {
  ...mandatoryReads, //
  0x03, 0x1F, 0x21, 0x2F, 0x31, 0x33, 0x3C, 0x42, 0x46, 0x52, 0x5B, 0x5C, 0x63, 0xA6,
};

/// Escolhe a próxima leitura, fora as rápidas (rpm, velocidade, MAF/MAP), que são sempre feitas.
/// Cada comando ao adaptador leva de 100 a 300 ms: ler o que ninguém está vendo atrasa o resto.
///
/// Cada leitura tem um prazo, e a que vence primeiro passa na frente. Prioridade fixa não serve:
/// as lentas lidas juntas ao conectar venceriam juntas e travariam as vivas por segundos.
class ReadAgenda {
  ReadAgenda({required this.slowEveryMs});

  /// Prazo das lentas. A partir de dois terços dele já podem ser relidas, o que desfaz o bolo.
  final int slowEveryMs;

  /// Prazo das vivas enquanto são poucas.
  static const liveEveryMs = 3500;

  /// Com muitas vivas o prazo cresce, para elas não passarem de uma por segundo no aperto e
  /// sobrar lugar para as que alimentam os alertas.
  static const liveShareMs = 1000;

  /// Os nunca lidos ganham prazos em fila, um a cada tanto, na ordem de quem pediu. O prazo é
  /// fixado no primeiro pedido, senão nunca venceria. Os obrigatórios ficam no fim da fila, mas
  /// não esperam mais que [slowEveryMs]: um painel cheio não pode atrasar os alertas.
  static const unreadStepMs = 1000;
  final Map<int, int> _unreadDue = {};

  final Map<int, int> _readAt = {};

  void done(int read, int now) {
    _readAt[read] = now;
    _unreadDue.remove(read);
  }

  /// A lista de métricas pede tudo e enche a fila; ao fechar, quem sobrou não pode continuar
  /// esperando pelos que ninguém mais quer.
  void _shortenQueue(int now, Set<int> all) {
    if (_unreadDue.keys.every(all.contains)) return; // encurtar sempre atrasaria as vivas ao conectar
    _unreadDue.removeWhere((r, _) => !all.contains(r));
    var place = 0;
    for (final r in _unreadDue.keys.toList()..sort((a, b) => _unreadDue[a]!.compareTo(_unreadDue[b]!))) {
      _unreadDue[r] = min(_unreadDue[r]!, now + unreadStepMs * place++);
    }
  }

  /// `null` = nada a ler agora. [can] diz se dá para ler (o carro tem o PID).
  int? next(int now, Iterable<int> wanted, bool Function(int read) can) {
    final all = {...wanted, ...mandatoryReads}.where(can).toSet();
    _shortenQueue(now, all);
    final live = all.where((r) => !slowReads.contains(r)).length;
    final liveMs = max(liveEveryMs, live * liveShareMs);
    int? best;
    int? bestDue;
    for (final r in all) {
      final at = _readAt[r];
      final int due;
      if (at == null) {
        final wait = unreadStepMs * _unreadDue.length;
        due = _unreadDue[r] ??= now + (mandatoryReads.contains(r) ? min(wait, slowEveryMs) : wait);
      } else {
        final slow = slowReads.contains(r);
        if (slow && now - at < slowEveryMs * 2 ~/ 3) continue;
        due = at + (slow ? slowEveryMs : liveMs);
      }
      if (bestDue == null || due < bestDue) {
        best = r;
        bestDue = due;
      }
    }
    return best;
  }
}
