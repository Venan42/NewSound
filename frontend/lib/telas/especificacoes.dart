import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:new_sound/api/servicos.dart';
import 'package:new_sound/componentes/avaliacao_estrelas.dart';
import 'package:new_sound/componentes/imagem_equipamento.dart';
import 'package:new_sound/gerenciador_estado.dart';
import 'package:new_sound/utilitarios/formatacao.dart';

class Especificacoes extends StatefulWidget {
  const Especificacoes({super.key});

  @override
  State<Especificacoes> createState() => _EspecificacoesState();
}

class _EspecificacoesState extends State<Especificacoes> {
  static const int _tamanhoPaginaComentarios = 5;

  final ScrollController _controle = ScrollController();
  late final int _id;

  // Equipamento
  Map<String, dynamic>? _equipamento;
  bool _carregandoEquipamento = true;
  String? _erroEquipamento;

  // Comentários (lazy-loading)
  final List<Map<String, dynamic>> _comentarios = [];
  bool _carregandoComentarios = false;
  bool _temMaisComentarios = true;
  String? _erroComentarios;

  @override
  void initState() {
    super.initState();
    _id = context.read<GerenciadorEstado>().idEquipamento;
    _controle.addListener(_carregarComentariosSeNecessario);

    _carregarEquipamento();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _carregarMaisComentarios();
    });
  }

  @override
  void dispose() {
    _controle.dispose();
    super.dispose();
  }

  Future<void> _carregarEquipamento() async {
    try {
      final dados = await Servicos.getEquipamento(_id);
      if (!mounted) return;
      setState(() {
        _equipamento = dados;
        _carregandoEquipamento = false;
      });
    } on ErroServico catch (e) {
      if (!mounted) return;
      setState(() {
        _erroEquipamento = e.mensagem;
        _carregandoEquipamento = false;
      });
    }
  }

  Future<void> _carregarMaisComentarios() async {
    if (_carregandoComentarios || !_temMaisComentarios) return;

    setState(() {
      _carregandoComentarios = true;
      _erroComentarios = null;
    });

    try {
      final antesDe =
          _comentarios.isEmpty ? 0 : _comentarios.last['id'] as int;
      final pagina = await Servicos.listarComentarios(
        equipamento: _id,
        antesDe: antesDe,
        limite: _tamanhoPaginaComentarios,
      );
      if (!mounted) return;
      setState(() {
        _comentarios.addAll(pagina);
        _temMaisComentarios = pagina.length >= _tamanhoPaginaComentarios;
        _carregandoComentarios = false;
      });
    } on ErroServico catch (e) {
      if (!mounted) return;
      setState(() {
        _erroComentarios = e.mensagem;
        _carregandoComentarios = false;
      });
    }
  }

  /// Pede mais comentários quando falta pouco para o fim da tela (e também
  /// se o conteúdo ainda cabe inteiro na janela, sem rolagem).
  void _carregarComentariosSeNecessario() {
    if (!mounted || !_controle.hasClients || _erroComentarios != null) return;
    if (_controle.position.extentAfter < 300) {
      _carregarMaisComentarios();
    }
  }

  Future<void> _adicionarAoCarrinho(GerenciadorEstado estado) async {
    final mensagens = ScaffoldMessenger.of(context);
    try {
      await estado.adicionarCarrinho(_id);
      mensagens.showSnackBar(
        const SnackBar(content: Text('Equipamento adicionado ao carrinho!')),
      );
    } on ErroServico catch (e) {
      mensagens.showSnackBar(SnackBar(content: Text(e.mensagem)));
    }
  }

  /// Chamado depois que um comentário foi salvo no servidor.
  Future<void> _aoPublicar(Map<String, dynamic> comentario) async {
    setState(() => _comentarios.insert(0, comentario));

    // Média e total mudaram: atualiza esta tela e o cartão do catálogo.
    try {
      final atualizado = await Servicos.getEquipamento(_id);
      if (!mounted) return;
      setState(() => _equipamento = atualizado);
      context.read<GerenciadorEstado>().atualizarEquipamentoNoCatalogo(atualizado);
    } on ErroServico {
      // O comentário já está salvo; só não deu para atualizar a média agora.
    }
  }

  Widget _titulo(String texto, Color cor) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 8),
        child: Text(
          texto,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: cor,
          ),
        ),
      );

  Widget _rodapeComentarios() {
    if (_erroComentarios != null) {
      return Column(
        children: [
          Text(_erroComentarios!, textAlign: TextAlign.center),
          TextButton(
            onPressed: _carregarMaisComentarios,
            child: const Text('Tentar novamente'),
          ),
        ],
      );
    }
    if (_carregandoComentarios) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return const SizedBox(height: 8);
  }

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<GerenciadorEstado>();
    final cores = Theme.of(context).colorScheme;

    // Depois de cada reconstrução, confere se ainda é preciso carregar mais.
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _carregarComentariosSeNecessario());

    if (_carregandoEquipamento) {
      return const Center(child: CircularProgressIndicator());
    }

    final equipamento = _equipamento;
    if (equipamento == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_erroEquipamento ?? 'Equipamento não encontrado.',
                  textAlign: TextAlign.center),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _carregandoEquipamento = true;
                    _erroEquipamento = null;
                  });
                  _carregarEquipamento();
                },
                child: const Text('Tentar novamente'),
              ),
              TextButton(
                onPressed: () => estado.exibirEquipamentos(),
                child: const Text('Voltar'),
              ),
            ],
          ),
        ),
      );
    }

    final totalAvaliacoes = equipamento['total_avaliacoes'] as int;
    final comprou = estado.usuarioComprou(_id);

    return SingleChildScrollView(
      controller: _controle,
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextButton.icon(
            onPressed: () => estado.exibirEquipamentos(),
            icon: const Icon(Icons.arrow_back),
            label: const Text('Voltar'),
          ),
          const SizedBox(height: 8),
          Container(
            height: 220,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: cores.primary.withValues(alpha: 0.2)),
            ),
            padding: const EdgeInsets.all(8),
            child: ImagemEquipamento(
              arquivo: equipamento['imagem'],
              tamanhoIcone: 60,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            (equipamento['tipo'] ?? '').toString().toUpperCase(),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
              color: cores.primary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            equipamento['titulo'] ?? '',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          AvaliacaoEstrelas(
            media: (equipamento['media'] as num).toDouble(),
            total: totalAvaliacoes,
            tamanho: 18,
          ),
          const SizedBox(height: 8),
          Text(
            formatarPreco(equipamento['preco'] as num),
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: cores.secondary,
            ),
          ),
          _titulo('Descrição', cores.primary),
          Text(equipamento['descricao'] ?? ''),
          _titulo('Especificações técnicas', cores.primary),
          Text(
            equipamento['especificacoes'] ?? '',
            style: const TextStyle(height: 1.5),
          ),
          const SizedBox(height: 24),
          Center(
            child: ElevatedButton.icon(
              onPressed:
                  estado.estaLogado ? () => _adicionarAoCarrinho(estado) : null,
              icon: const Icon(Icons.shopping_cart),
              label: const Text('Adicionar ao Carrinho'),
              style: ElevatedButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
            ),
          ),
          if (!estado.estaLogado)
            Padding(
              padding: const EdgeInsets.only(top: 8.0),
              child: Center(
                child: Text(
                  'Faça login para adicionar ao carrinho.',
                  style: TextStyle(color: cores.secondary),
                ),
              ),
            ),
          const Divider(height: 40),
          Text(
            'Comentários ($totalAvaliacoes)',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: cores.primary,
            ),
          ),
          const SizedBox(height: 8),
          // Só quem comprou o produto pode comentar
          if (comprou)
            _FormularioComentario(idEquipamento: _id, onPublicado: _aoPublicar)
          else
            Text(
              estado.estaLogado
                  ? 'Compre este equipamento para poder comentar.'
                  : 'Faça login e compre este equipamento para poder comentar.',
              style: const TextStyle(color: Colors.black54),
            ),
          const SizedBox(height: 8),
          for (final c in _comentarios)
            Card(
              elevation: 0,
              color: cores.primary.withValues(alpha: 0.05),
              surfaceTintColor: Colors.transparent,
              margin: const EdgeInsets.symmetric(vertical: 4),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            c['usuario'] ?? '',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        AvaliacaoEstrelas(
                          media: (c['nota'] as int).toDouble(),
                          total: 1,
                          mostrarTexto: false,
                          tamanho: 14,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(c['texto'] ?? ''),
                  ],
                ),
              ),
            ),
          _rodapeComentarios(),
        ],
      ),
    );
  }
}

class _FormularioComentario extends StatefulWidget {
  final int idEquipamento;
  final Future<void> Function(Map<String, dynamic> comentario) onPublicado;

  const _FormularioComentario({
    required this.idEquipamento,
    required this.onPublicado,
  });

  @override
  State<_FormularioComentario> createState() => _FormularioComentarioState();
}

class _FormularioComentarioState extends State<_FormularioComentario> {
  final TextEditingController _controle = TextEditingController();
  int _nota = 5;
  bool _enviando = false;

  @override
  void dispose() {
    _controle.dispose();
    super.dispose();
  }

  Future<void> _publicar() async {
    final mensagens = ScaffoldMessenger.of(context);
    final usuario = context.read<GerenciadorEstado>().usuario;
    final texto = _controle.text.trim();

    if (usuario == null) return;
    if (texto.isEmpty) {
      mensagens.showSnackBar(
        const SnackBar(content: Text('Escreva um comentário antes de publicar.')),
      );
      return;
    }

    setState(() => _enviando = true);
    try {
      final comentario = await Servicos.adicionarComentario(
        equipamentoId: widget.idEquipamento,
        nome: usuario.nome,
        email: usuario.email,
        nota: _nota,
        texto: texto,
      );
      if (!mounted) return;
      _controle.clear();
      setState(() => _nota = 5);
      mensagens.showSnackBar(
        const SnackBar(content: Text('Comentário publicado!')),
      );
      await widget.onPublicado(comentario);
    } on ErroServico catch (e) {
      mensagens.showSnackBar(SnackBar(content: Text(e.mensagem)));
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cor = Theme.of(context).colorScheme.secondary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Deixe seu comentário',
            style: TextStyle(fontWeight: FontWeight.w600)),
        Row(
          children: [
            for (int i = 1; i <= 5; i++)
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: Icon(i <= _nota ? Icons.star : Icons.star_border,
                    color: cor),
                onPressed: () => setState(() => _nota = i),
              ),
          ],
        ),
        TextField(
          controller: _controle,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'O que você achou do equipamento?',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerRight,
          child: ElevatedButton(
            onPressed: _enviando ? null : _publicar,
            child: _enviando
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Publicar'),
          ),
        ),
      ],
    );
  }
}