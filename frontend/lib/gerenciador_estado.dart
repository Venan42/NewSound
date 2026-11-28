import 'package:flutter/material.dart';

import 'api/servicos.dart';
import 'login/usuario.dart';

enum EmExibicao { telaEquipamentos, telaEspecificacoes, telaCarrinho }

class GerenciadorEstado extends ChangeNotifier {
  // ---------------- Navegação ----------------
  EmExibicao _exibicao = EmExibicao.telaEquipamentos;
  EmExibicao get exibicao => _exibicao;

  int _idEquipamento = -1;
  int get idEquipamento => _idEquipamento;

  void exibirEquipamentos() {
    _exibicao = EmExibicao.telaEquipamentos;
    notifyListeners();
  }

  void exibirEspecificacoes(int idEquipamento) {
    _exibicao = EmExibicao.telaEspecificacoes;
    _idEquipamento = idEquipamento;
    notifyListeners();
  }

  void exibirCarrinho() {
    _exibicao = EmExibicao.telaCarrinho;
    notifyListeners();
  }

  // ---------------- Catálogo (lazy-loading) ----------------
  static const int tamanhoPaginaEquipamentos = 6;

  final List<Map<String, dynamic>> _equipamentos = [];
  List<Map<String, dynamic>> get equipamentos => _equipamentos;

  bool _carregandoEquipamentos = false;
  bool get carregandoEquipamentos => _carregandoEquipamentos;

  bool _temMaisEquipamentos = true;
  bool get temMaisEquipamentos => _temMaisEquipamentos;

  String? _erroEquipamentos;
  String? get erroEquipamentos => _erroEquipamentos;

  /// Posição da rolagem do catálogo (guardada pela tela, sem notificar).
  double posicaoCatalogo = 0;

  /// Carrega a próxima página do catálogo (ou a primeira, se a lista está vazia).
  /// Pode ser chamada à vontade: ignora a chamada se já está carregando
  /// ou se não há mais itens.
  Future<void> carregarMaisEquipamentos() async {
    if (_carregandoEquipamentos || !_temMaisEquipamentos) return;

    _carregandoEquipamentos = true;
    _erroEquipamentos = null;
    notifyListeners();

    try {
      final ultimoId =
          _equipamentos.isEmpty ? 0 : _equipamentos.last['id'] as int;
      final pagina = await Servicos.listarEquipamentos(
        ultimoId: ultimoId,
        limite: tamanhoPaginaEquipamentos,
      );
      _equipamentos.addAll(pagina);
      if (pagina.length < tamanhoPaginaEquipamentos) {
        _temMaisEquipamentos = false;
      }
    } on ErroServico catch (e) {
      _erroEquipamentos = e.mensagem;
    }

    _carregandoEquipamentos = false;
    notifyListeners();
  }

  /// Depois de um novo comentário, atualiza média e total do cartão no catálogo.
  void atualizarEquipamentoNoCatalogo(Map<String, dynamic> atualizado) {
    final indice = _equipamentos.indexWhere((e) => e['id'] == atualizado['id']);
    if (indice == -1) return;

    _equipamentos[indice] = {
      ..._equipamentos[indice],
      'media': atualizado['media'],
      'total_avaliacoes': atualizado['total_avaliacoes'],
    };
    notifyListeners();
  }

  // ---------------- Login (continua simulado, como no projeto de referência) ----------------
  Usuario? _usuario;
  Usuario? get usuario => _usuario;

  bool _estaLogado = false;
  bool get estaLogado => _estaLogado;

  /// Entra com o usuário informado e busca no servidor o carrinho e as
  /// compras dele. O login vale mesmo que essa busca falhe (o erro é repassado
  /// para a tela avisar).
  Future<void> login(Usuario usuario) async {
    _usuario = usuario;
    _estaLogado = true;
    notifyListeners();

    await _sincronizarConta(usuario.email);
  }

  void logout() {
    _usuario?.definirCompras([]);
    _usuario = null;
    _estaLogado = false;
    _carrinho = [];
    _valorCarrinho = 0;
    notifyListeners();
  }

  Future<void> _sincronizarConta(String email) async {
    final carrinho = await Servicos.getCarrinho(email);
    final compras = await Servicos.listarCompras(email);

    // Se houve logout (ou troca de usuário) durante a espera, descarta o resultado.
    if (_usuario?.email != email) return;

    _aplicarCarrinho(carrinho);
    _usuario!.definirCompras(compras);
    notifyListeners();
  }

  // ---------------- Carrinho (guardado no servidor) ----------------
  List<Map<String, dynamic>> _carrinho = [];
  List<Map<String, dynamic>> get carrinho => _carrinho;

  double _valorCarrinho = 0;
  double get valorCarrinho => _valorCarrinho;

  void _aplicarCarrinho(Map<String, dynamic> dados) {
    _carrinho = (dados['itens'] as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    _valorCarrinho = (dados['valor_total'] as num).toDouble();
  }

  Future<void> _recarregarCarrinho(String email) async {
    final dados = await Servicos.getCarrinho(email);
    if (_usuario?.email != email) return;
    _aplicarCarrinho(dados);
    notifyListeners();
  }

  Future<void> adicionarCarrinho(int idEquipamento) async {
    final email = _usuario?.email;
    if (email == null) return;

    await Servicos.adicionarAoCarrinho(email, idEquipamento);
    await _recarregarCarrinho(email);
  }

  /// [idItem] é o id da linha no carrinho (campo 'id' do item), não do equipamento.
  Future<void> removerDoCarrinho(int idItem) async {
    final email = _usuario?.email;
    if (email == null) return;

    await Servicos.removerDoCarrinho(email, idItem);
    await _recarregarCarrinho(email);
  }

  /// Finaliza a compra de tudo o que está no carrinho e devolve o resumo
  /// do servidor ({id, total_itens, valor_total}).
  Future<Map<String, dynamic>> finalizarCompra() async {
    final email = _usuario?.email;
    if (email == null) {
      throw const ErroServico('Faça login para finalizar a compra.');
    }

    final comprados =
        _carrinho.map((item) => item['equipamento_id'] as int).toList();

    final compra = await Servicos.efetuarCompra(email);

    // Compra gravada: atualiza o array de compras do usuário e esvazia o carrinho.
    if (_usuario?.email == email) {
      _usuario!.adicionarCompras(comprados);
      _carrinho = [];
      _valorCarrinho = 0;
      notifyListeners();
    }
    return compra;
  }

  /// Só quem comprou o equipamento pode comentar.
  bool usuarioComprou(int idEquipamento) {
    return _usuario?.compras.contains(idEquipamento) ?? false;
  }
}