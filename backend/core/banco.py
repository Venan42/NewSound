"""Acesso ao MySQL, compartilhado pelos serviços.
"""
import os
from contextlib import contextmanager
from typing import Any, Iterator, cast

import mysql.connector

CONFIG_BANCO = {
    "host": os.environ.get("DB_HOST", "localhost"),
    "database": os.environ.get("DB_NAME", "newsound"),
    "user": os.environ.get("DB_USER", "newsound"),
    "password": os.environ.get("DB_PASSWORD", ""),
}


def conectar():
    return mysql.connector.connect(**CONFIG_BANCO)


def consultar(sql: str, parametros: tuple = ()) -> list[dict[str, Any]]:
    """Executa um SELECT (sempre parametrizado) e devolve uma lista de dicionários."""
    conexao = conectar()
    try:
        cursor = conexao.cursor(dictionary=True)
        try:
            cursor.execute(sql, parametros)
            return cast(list[dict[str, Any]], cursor.fetchall())
        finally:
            cursor.close()
    finally:
        conexao.close()


@contextmanager
def transacao() -> Iterator[Any]:
    """Para escritas. Entrega um cursor; faz commit ao sair do bloco `with`
    e rollback se qualquer erro acontecer, então a operação é tudo-ou-nada.
    """
    conexao = conectar()
    cursor = conexao.cursor(dictionary=True)
    try:
        yield cursor
        conexao.commit()
    except Exception:
        conexao.rollback()
        raise
    finally:
        cursor.close()
        conexao.close()