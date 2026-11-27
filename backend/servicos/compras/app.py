from decimal import Decimal
from typing import Any

from flask import abort, jsonify

from core.banco import consultar, transacao
from core.utilitarios import criar_servico, eh_inteiro, ler_corpo_json, para_json

servico = criar_servico("compras")

DESCRICAO = "serviço de carrinho e compras"
VERSAO = "2.0"

MAX_ITENS_CARRINHO = 50


def normalizar_email(valor: Any) -> str:
    """E-mail em minúsculas e sem espaços; responde 400 se vier vazio ou grande demais."""
    email = str(valor or "").strip().lower()
    if not email or len(email) > 150:
        abort(400, description="'email' é obrigatório (até 150 caracteres)")
    return email


def montar_carrinho(email: str) -> dict[str, Any]:
    """Itens do carrinho já com os dados do equipamento, mais total de itens e valor."""
    itens = consultar(
        """
        SELECT c.id, c.equipamento_id, e.titulo, e.tipo, e.preco, e.imagem
        FROM carrinho_itens c
        JOIN equipamentos e ON e.id = c.equipamento_id
        WHERE c.usuario_email = %s
        ORDER BY c.id
        """,
        (email,),
    )
    valor_total = sum((item["preco"] for item in itens), Decimal(0))
    return {"itens": itens, "total_itens": len(itens), "valor_total": valor_total}


@servico.get("/")
def get_info():
    return jsonify(descricao=DESCRICAO, versao=VERSAO)


# ----------------------------------------------------------------------
# Carrinho
# ----------------------------------------------------------------------
@servico.get("/carrinho/<string:email>")
def get_carrinho(email):
    """
    Carrinho do usuário (vazio se ele ainda não adicionou nada).

    Cada item traz o 'id' da linha no carrinho (usado para remover aquela
    unidade) e o 'equipamento_id'. O mesmo equipamento pode aparecer várias vezes.
    """
    return jsonify(para_json(montar_carrinho(normalizar_email(email))))


@servico.post("/carrinho")
def adicionar_ao_carrinho():
    """
    Adiciona uma unidade de um equipamento ao carrinho.

    POST /carrinho
    {"email": "mock@email.com", "equipamento_id": 3}
    """
    corpo = ler_corpo_json()
    email = normalizar_email(corpo.get("email"))
    equipamento_id = corpo.get("equipamento_id")

    if not eh_inteiro(equipamento_id):
        abort(400, description="'equipamento_id' deve ser um número inteiro")
    if not consultar("SELECT id FROM equipamentos WHERE id = %s", (equipamento_id,)):
        abort(404, description="equipamento não encontrado")

    with transacao() as cursor:
        cursor.execute(
            "SELECT COUNT(*) AS total FROM carrinho_itens WHERE usuario_email = %s",
            (email,),
        )
        quantidade = cursor.fetchone()["total"]
        if quantidade >= MAX_ITENS_CARRINHO:
            abort(400, description=f"o carrinho comporta no máximo {MAX_ITENS_CARRINHO} itens")

        cursor.execute(
            "INSERT INTO carrinho_itens (usuario_email, equipamento_id) VALUES (%s, %s)",
            (email, equipamento_id),
        )
        novo_id = cursor.lastrowid

    return jsonify(id=novo_id, total_itens=quantidade + 1), 201


@servico.delete("/carrinho/<string:email>/<int:id_item>")
def remover_do_carrinho(email, id_item):
    """Remove uma unidade do carrinho (só se a linha pertencer a esse e-mail)."""
    email = normalizar_email(email)

    with transacao() as cursor:
        cursor.execute(
            "DELETE FROM carrinho_itens WHERE id = %s AND usuario_email = %s",
            (id_item, email),
        )
        removidos = cursor.rowcount

    if not removidos:
        abort(404, description="item não encontrado no carrinho")

    restantes = consultar(
        "SELECT COUNT(*) AS total FROM carrinho_itens WHERE usuario_email = %s",
        (email,),
    )
    return jsonify(total_itens=restantes[0]["total"])


# ----------------------------------------------------------------------
# Compras
# ----------------------------------------------------------------------
@servico.post("/compras")
def efetuar_compra():
    """
    Finaliza a compra de tudo o que está no carrinho do usuário.

    POST /compras
    {"email": "mock@email.com"}

    Numa única transação: cria a compra, copia os itens do carrinho para
    itens_compra e esvazia o carrinho. Se qualquer passo falhar, nada é gravado
    e o carrinho continua como estava.
    """
    corpo = ler_corpo_json()
    email = normalizar_email(corpo.get("email"))

    with transacao() as cursor:
        # FOR UPDATE: duas finalizações simultâneas não compram o mesmo carrinho duas vezes
        cursor.execute(
            "SELECT id FROM carrinho_itens WHERE usuario_email = %s ORDER BY id FOR UPDATE",
            (email,),
        )
        itens = cursor.fetchall()
        if not itens:
            abort(400, description="o carrinho está vazio")

        cursor.execute("INSERT INTO compras (usuario_email) VALUES (%s)", (email,))
        compra_id = cursor.lastrowid

        cursor.execute(
            """
            INSERT INTO itens_compra (compra_id, equipamento_id)
            SELECT %s, equipamento_id
            FROM carrinho_itens
            WHERE usuario_email = %s
            ORDER BY id
            """,
            (compra_id, email),
        )

        cursor.execute(
            """
            SELECT COALESCE(SUM(e.preco), 0) AS total
            FROM itens_compra i
            JOIN equipamentos e ON e.id = i.equipamento_id
            WHERE i.compra_id = %s
            """,
            (compra_id,),
        )
        valor_total = cursor.fetchone()["total"]

        cursor.execute("DELETE FROM carrinho_itens WHERE usuario_email = %s", (email,))

    resposta = {"id": compra_id, "total_itens": len(itens), "valor_total": valor_total}
    return jsonify(para_json(resposta)), 201


@servico.get("/compras/<string:email>")
def listar_compras(email):
    """Ids dos equipamentos já comprados pelo usuário (um por unidade comprada)."""
    linhas = consultar(
        """
        SELECT i.equipamento_id
        FROM itens_compra i
        JOIN compras c ON c.id = i.compra_id
        WHERE c.usuario_email = %s
        ORDER BY i.id
        """,
        (normalizar_email(email),),
    )
    return jsonify(itens=[linha["equipamento_id"] for linha in linhas])


if __name__ == "__main__":
    servico.run(host="0.0.0.0", port=5000)