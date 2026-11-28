import 'package:flutter/material.dart';
import 'package:new_sound/api/servicos.dart';

class ImagemEquipamento extends StatelessWidget {
  final String? arquivo;
  final double tamanhoIcone;

  const ImagemEquipamento({
    super.key,
    required this.arquivo,
    this.tamanhoIcone = 40,
  });

  @override
  Widget build(BuildContext context) {
    final icone = Icon(Icons.music_note, size: tamanhoIcone, color: Colors.grey);
    final nome = arquivo;

    if (nome == null || nome.isEmpty) {
      return Center(child: icone);
    }

    return Image.network(
      Servicos.urlImagem(nome),
      fit: BoxFit.contain,
      loadingBuilder: (context, child, progresso) {
        if (progresso == null) return child;
        return const Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        );
      },
      errorBuilder: (context, erro, pilha) => Center(child: icone),
    );
  }
}