import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:new_sound/api/servicos.dart';
import 'package:new_sound/componentes/imagem_equipamento.dart';
import 'package:new_sound/gerenciador_estado.dart';
import 'package:new_sound/utilitarios/formatacao.dart';

class Carrinho extends StatefulWidget {
  const Carrinho({super.key});

  @override
  State<Carrinho> createState() => _CarrinhoState();
}

class _CarrinhoState extends State<Carrinho> {
  bool _finalizando = false;

  Future<void> _remover(GerenciadorEstado estado, int idItem) async {
    final mensagens = ScaffoldMessenger.of(context);
    try {
      await estado.removerDoCarrinho(idItem);
    } on ErroServico catch (e) {
      mensagens.showSnackBar(SnackBar(content: Text(e.mensagem)));
    }
  }

  Future<void> _finalizar(GerenciadorEstado estado) async {
    final mensagens = ScaffoldMessenger.of(context);
    setState(() => _finalizando = true);
    try {
      final compra = await estado.finalizarCompra();
      final total = formatarPreco(compra['valor_total'] as num);
      mensagens.showSnackBar(
        SnackBar(content: Text('Compra efetuada com sucesso! Total: $total')),
      );
      estado.exibirEquipamentos();
    } on ErroServico catch (e) {
      mensagens.showSnackBar(SnackBar(content: Text(e.mensagem)));
    } finally {
      if (mounted) setState(() => _finalizando = false);
    }
  }

  Widget _mensagemCentral(
    GerenciadorEstado estado,
    ColorScheme cores,
    String texto,
  ) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.shopping_cart_outlined, size: 64, color: cores.primary),
          const SizedBox(height: 12),
          Text(texto),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => estado.exibirEquipamentos(),
            child: const Text('Voltar aos Equipamentos'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<GerenciadorEstado>();
    final cores = Theme.of(context).colorScheme;
    final itens = estado.carrinho;

    if (!estado.estaLogado) {
      return _mensagemCentral(estado, cores, 'Faça login para usar o carrinho.');
    }

    if (itens.isEmpty) {
      return _mensagemCentral(estado, cores, 'Seu carrinho está vazio.');
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 12, 16, 4),
          child: Row(
            children: [
              IconButton(
                icon: Icon(Icons.arrow_back, color: cores.primary),
                onPressed: () => estado.exibirEquipamentos(),
              ),
              Text(
                'Carrinho (${itens.length} ${itens.length == 1 ? 'item' : 'itens'})',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: cores.primary,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: itens.length,
            itemBuilder: (context, index) {
              final item = itens[index];
              return Card(
                elevation: 1,
                color: Colors.white,
                surfaceTintColor: Colors.transparent,
                margin:
                    const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(color: cores.primary.withValues(alpha: 0.2)),
                ),
                child: ListTile(
                  leading: SizedBox(
                    width: 56,
                    height: 56,
                    child: ImagemEquipamento(
                      arquivo: item['imagem'],
                      tamanhoIcone: 28,
                    ),
                  ),
                  title: Text(
                    item['titulo'] ?? '',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    formatarPreco(item['preco'] as num),
                    style: TextStyle(
                      color: cores.secondary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  trailing: IconButton(
                    tooltip: 'Remover',
                    icon: Icon(Icons.delete_outline, color: cores.secondary),
                    // 'id' é o id da linha no carrinho, não o do equipamento
                    onPressed: _finalizando
                        ? null
                        : () => _remover(estado, item['id'] as int),
                  ),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Total',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    formatarPreco(estado.valorCarrinho),
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: cores.secondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50),
                  backgroundColor: cores.secondary,
                ),
                icon: _finalizando
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.check_circle_outline),
                label: const Text('Efetuar compra'),
                onPressed: _finalizando ? null : () => _finalizar(estado),
              ),
            ],
          ),
        ),
      ],
    );
  }
}