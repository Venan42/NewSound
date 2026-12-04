import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';
import 'package:new_sound/componentes/cartao_equipamento.dart';
import 'package:new_sound/gerenciador_estado.dart';

class Equipamentos extends StatefulWidget {
  const Equipamentos({super.key});

  @override
  State<Equipamentos> createState() => _EquipamentosState();
}

class _EquipamentosState extends State<Equipamentos> {
  late final ScrollController _controle;

  /// Tamanho da lista no momento em que a última página foi pedida.
  /// Garante UM pedido por "último item alcançado": só pede de novo
  /// quando a lista crescer e o novo último item for alcançado.
  int _tamanhoJaSolicitado = -1;

  @override
  void initState() {
    super.initState();
    final estado = context.read<GerenciadorEstado>();

    // Volta para onde o usuário estava quando retorna do detalhe
    _controle = ScrollController(initialScrollOffset: estado.posicaoCatalogo)
      ..addListener(_guardarPosicao);

    // Primeira página (só se a lista ainda está vazia)
    if (estado.equipamentos.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) estado.carregarMaisEquipamentos();
      });
    }
  }

  @override
  void dispose() {
    _controle.dispose();
    super.dispose();
  }

  /// Só guarda a posição da rolagem. NÃO chama a API.
  void _guardarPosicao() {
    context.read<GerenciadorEstado>().posicaoCatalogo = _controle.offset;
  }

  /// Lazy-loading: chamado pelo builder do grid para cada item construído.
  /// Só pede a próxima página quando o ÚLTIMO item da lista é alcançado.
  void _pedirMaisSeForOUltimo(GerenciadorEstado estado, int index) {
    final total = estado.equipamentos.length;

    if (index != total - 1) return; // não é o último item
    if (total == _tamanhoJaSolicitado) return; // já pediu para este tamanho
    if (estado.carregandoEquipamentos) return;
    if (estado.erroEquipamentos != null) return; // espera "Tentar novamente"

    _tamanhoJaSolicitado = total;
    // Adiado para depois do frame: carregarMais notifica listeners.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) estado.carregarMaisEquipamentos();
    });
  }

  Widget _mensagemErro(GerenciadorEstado estado) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off, size: 48, color: Colors.grey),
          const SizedBox(height: 12),
          Text(estado.erroEquipamentos ?? '', textAlign: TextAlign.center),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () => estado.carregarMaisEquipamentos(),
            child: const Text('Tentar novamente'),
          ),
        ],
      ),
    );
  }

  Widget _rodape(GerenciadorEstado estado) {
    if (estado.erroEquipamentos != null) return _mensagemErro(estado);

    if (estado.carregandoEquipamentos) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    return const SizedBox(height: 16);
  }

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<GerenciadorEstado>();

    if (estado.equipamentos.isEmpty) {
      if (estado.erroEquipamentos != null) {
        return Center(child: _mensagemErro(estado));
      }
      if (estado.carregandoEquipamentos || estado.temMaisEquipamentos) {
        return const Center(child: CircularProgressIndicator());
      }
      return const Center(child: Text('Nenhum equipamento encontrado.'));
    }

    return CustomScrollView(
      controller: _controle,
      scrollCacheExtent: ScrollCacheExtent.pixels(0),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.all(12.0),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 0.68,
              crossAxisSpacing: 12.0,
              mainAxisSpacing: 12.0,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                _pedirMaisSeForOUltimo(estado, index);

                final equipamento = estado.equipamentos[index];
                final id = equipamento['id'] as int;
                return CartaoEquipamento(
                  equipamento: equipamento,
                  onTap: () => estado.exibirEspecificacoes(id),
                );
              },
              childCount: estado.equipamentos.length,
            ),
          ),
        ),
        SliverToBoxAdapter(child: _rodape(estado)),
      ],
    );
  }
}