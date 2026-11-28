import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'configuracao.dart';

typedef Json = Map<String, dynamic>;

class ErroServico implements Exception {
  final String mensagem;
  const ErroServico(this.mensagem);

  @override
  String toString() => mensagem;
}

class Servicos {
  Servicos._();

  static const Duration _tempoLimite = Duration(seconds: 10);
  static const Map<String, String> _cabecalhosJson = {
    'Content-Type': 'application/json',
  };

  // ------------------------------------------------------------------
  // Infraestrutura
  // ------------------------------------------------------------------
  static Future<dynamic> _enviar(Future<http.Response> chamada) async {
    try {
      final resposta = await chamada.timeout(_tempoLimite);
      return _interpretar(resposta);
    } on ErroServico {
      rethrow;
    } on TimeoutException {
      throw const ErroServico('O servidor demorou demais para responder.');
    } catch (_) {
      throw const ErroServico('Não foi possível conectar ao servidor.');
    }
  }

  static dynamic _interpretar(http.Response resposta) {
    dynamic corpo;
    if (resposta.bodyBytes.isNotEmpty) {
      try { 
        corpo = jsonDecode(utf8.decode(resposta.bodyBytes));
      } catch (_) {
        corpo = null;
      }
    }

    if (resposta.statusCode >= 200 && resposta.statusCode < 300) {
      return corpo;
    }

    final erro = corpo is Map ? corpo['erro'] : null;
    throw ErroServico(
      erro is String ? erro : 'Erro inesperado (${resposta.statusCode}).',
    );
  }

  static Future<dynamic> _get(String url) => _enviar(http.get(Uri.parse(url)));

  static Future<dynamic> _post(String url, Json corpo) => _enviar(
        http.post(
          Uri.parse(url),
          headers: _cabecalhosJson,
          body: jsonEncode(corpo),
        ),
      );

  static Future<dynamic> _delete(String url) =>
      _enviar(http.delete(Uri.parse(url)));

  static List<Json> _lista(dynamic dados) => (dados as List)
      .map((e) => Map<String, dynamic>.from(e as Map))
      .toList();

  static Json _objeto(dynamic dados) =>
      Map<String, dynamic>.from(dados as Map);

  // ------------------------------------------------------------------
  // Imagens (servidor de arquivos)
  // ------------------------------------------------------------------
  static String urlImagem(String arquivo) =>
      '${Configuracao.urlArquivos}/${Uri.encodeComponent(arquivo)}';

  // ------------------------------------------------------------------
  // Serviço de equipamentos
  // ------------------------------------------------------------------

  static Future<List<Json>> listarEquipamentos({
    required int ultimoId,
    required int limite,
  }) async {
    final dados = await _get(
      '${Configuracao.urlEquipamentos}/equipamentos'
      '?ultimo_id=$ultimoId&limite=$limite',
    );
    return _lista(dados);
  }

  static Future<Json> getEquipamento(int id) async {
    final dados = await _get('${Configuracao.urlEquipamentos}/equipamentos/$id');
    return _objeto(dados);
  }

  // ------------------------------------------------------------------
  // Serviço de comentários
  // ------------------------------------------------------------------

  static Future<List<Json>> listarComentarios({
    required int equipamento,
    required int antesDe,
    required int limite,
  }) async {
    final dados = await _get(
      '${Configuracao.urlComentarios}/comentarios'
      '?equipamento=$equipamento&antes_de=$antesDe&limite=$limite',
    );
    return _lista(dados);
  }

  static Future<Json> adicionarComentario({
    required int equipamentoId,
    required String nome,
    required String email,
    required int nota,
    required String texto,
  }) async {
    final dados = await _post('${Configuracao.urlComentarios}/comentarios', {
      'equipamento_id': equipamentoId,
      'usuario_nome': nome,
      'usuario_email': email,
      'nota': nota,
      'texto': texto,
    });
    return _objeto(dados);
  }

  // ------------------------------------------------------------------
  // Serviço de compras (carrinho e compras)
  // ------------------------------------------------------------------
  static String _emailNaUrl(String email) => Uri.encodeComponent(email);

  static Future<Json> getCarrinho(String email) async {
    final dados = await _get(
      '${Configuracao.urlCompras}/carrinho/${_emailNaUrl(email)}',
    );
    return _objeto(dados);
  }

  static Future<Json> adicionarAoCarrinho(String email, int equipamentoId) async {
    final dados = await _post('${Configuracao.urlCompras}/carrinho', {
      'email': email,
      'equipamento_id': equipamentoId,
    });
    return _objeto(dados);
  }

  static Future<Json> removerDoCarrinho(String email, int idItem) async {
    final dados = await _delete(
      '${Configuracao.urlCompras}/carrinho/${_emailNaUrl(email)}/$idItem',
    );
    return _objeto(dados);
  }

  /// Finaliza tudo o que está no carrinho do usuário.
  static Future<Json> efetuarCompra(String email) async {
    final dados = await _post('${Configuracao.urlCompras}/compras', {
      'email': email,
    });
    return _objeto(dados);
  }

  /// Ids dos equipamentos já comprados (um por unidade comprada).
  static Future<List<int>> listarCompras(String email) async {
    final dados = await _get(
      '${Configuracao.urlCompras}/compras/${_emailNaUrl(email)}',
    );
    return (_objeto(dados)['itens'] as List).map((e) => e as int).toList();
  }
}