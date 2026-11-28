import 'package:flutter/material.dart';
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

  @override
  void initState() {
    super.initState();
    final estado = context.read<GerenciadorEstado>();

    // Volta para onde o usuário estava quando retorna do detalhe
    _controle = ScrollController(initialScrollOffset: estado.posicaoCatalogo)
      ..addListener(_aoRolar);
  }

  @override
  void dispose() {
    _controle.dispose();
    super.dispose();
  }

  void _aoRolar() {
    context.read<GerenciadorEstado>().posicaoCatalogo = _controle.offset;
    _carregarSeNecessario();
  }

  /// Lazy-loading: pede a próxima página quando falta pouco para o fim da
  /// lista. Também cobre o caso de a primeira página não encher a tela
  /// (janela grande), em que o usuário nem teria como rolar.
  void _carregarSeNecessario() {
    if (!mounted) return;
    final estado = context.read<GerenciadorEstado>();

    if (estado.erroEquipamentos != null) return; // espera o "tentar novamente"

    if (estado.equipamentos.isEmpty) {
      estado.carregarMaisEquipamentos(); // primeira página
      return;
    }

    if (_controle.hasClients && _controle.position.extentAfter < 300) {
      estado.carregarMaisEquipamentos();
    }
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

    // Depois de cada reconstrução, confere se ainda é preciso carregar mais.
    WidgetsBinding.instance.addPostFrameCallback((_) => _carregarSeNecessario());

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