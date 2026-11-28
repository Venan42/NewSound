import 'package:flutter/material.dart';
import 'package:new_sound/componentes/avaliacao_estrelas.dart';
import 'package:new_sound/componentes/imagem_equipamento.dart';
import 'package:new_sound/utilitarios/formatacao.dart';

class CartaoEquipamento extends StatelessWidget {
  final Map<String, dynamic> equipamento;
  final VoidCallback onTap;

  const CartaoEquipamento({
    super.key,
    required this.equipamento,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;

    return Card(
      elevation: 2,
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10.0),
        side: BorderSide(color: cores.primary.withValues(alpha: 0.2)),
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Imagem
            Expanded(
              child: Container(
                width: double.infinity,
                color: Colors.white,
                padding: const EdgeInsets.all(6),
                child: ImagemEquipamento(arquivo: equipamento['imagem']),
              ),
            ),
            // Textos
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 4, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    (equipamento['tipo'] ?? '').toString().toUpperCase(),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                      color: cores.primary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    equipamento['titulo'] ?? '',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  AvaliacaoEstrelas(
                    media: (equipamento['media'] as num).toDouble(),
                    total: equipamento['total_avaliacoes'] as int,
                    tamanho: 13,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    formatarPreco(equipamento['preco'] as num),
                    style: TextStyle(
                      color: cores.secondary,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}