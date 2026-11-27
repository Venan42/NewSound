"""Utilitários HTTP compartilhados pelos serviços Flask."""
from datetime import datetime
from decimal import Decimal
from typing import Any, TypeGuard

import mysql.connector
from flask import Flask, abort, jsonify, request
from flask.json.provider import DefaultJSONProvider
from werkzeug.exceptions import HTTPException


class _ProvedorJSON(DefaultJSONProvider):
    ensure_ascii = False  # acentos legíveis no JSON


_MENSAGENS_PADRAO = {
    404: "recurso não encontrado",
    405: "método não permitido para este recurso",
}


def criar_servico(nome):
    """
    Cria o app Flask já com JSON legível e tratamento de erros padronizado.
    """
    servico = Flask(nome)
    servico.json = _ProvedorJSON(servico)

    @servico.errorhandler(HTTPException)
    def erro_http(erro):
        mensagem = erro.description
        if mensagem == type(erro).description:  # mensagem padrão, não personalizada
            mensagem = _MENSAGENS_PADRAO.get(erro.code, mensagem)
        return jsonify(erro=mensagem), erro.code

    @servico.errorhandler(mysql.connector.Error)
    def erro_banco(erro):
        servico.logger.error("Erro no banco de dados: %s", erro)
        return jsonify(erro="erro ao acessar o banco de dados"), 500

    @servico.errorhandler(Exception)
    def erro_inesperado(erro):
        servico.logger.exception("Erro inesperado: %s", erro)
        return jsonify(erro="erro interno do serviço"), 500

    return servico


def para_json(dados):
    """
    Converte tipos do banco que o JSON não conhece:
    Decimal -> número, datetime -> 'AAAA-MM-DD HH:MM'. Aceita dict ou lista.
    """
    if isinstance(dados, list):
        return [para_json(d) for d in dados]
    if isinstance(dados, dict):
        return {chave: para_json(valor) for chave, valor in dados.items()}
    if isinstance(dados, Decimal):
        return float(dados)
    if isinstance(dados, datetime):
        return dados.strftime("%Y-%m-%d %H:%M")
    return dados


def ler_paginacao(nome_cursor, padrao=6, maximo=50):
    """
    Lê ?<nome_cursor>=N&limite=M da URL, com valores seguros.

    Devolve (cursor, limite): cursor >= 0 e 1 <= limite <= maximo.
    Valores ausentes ou inválidos caem no padrão.
    """
    cursor = max(request.args.get(nome_cursor, 0, type=int), 0)
    limite = request.args.get("limite", padrao, type=int)
    return cursor, min(max(limite, 1), maximo)


def ler_corpo_json():
    """
    Devolve o corpo da requisição como dict, ou responde 400.
    """
    corpo = request.get_json(silent=True)
    if not isinstance(corpo, dict):
        abort(400, description="o corpo da requisição deve ser um JSON válido")
    return corpo

def eh_inteiro(valor: Any) -> TypeGuard[int]:
    """
    True para int de verdade (bool é int em Python, mas não vale aqui).
    """
    return isinstance(valor, int) and not isinstance(valor, bool)