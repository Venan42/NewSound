from flask import abort, jsonify

from core.banco import consultar
from core.utilitarios import criar_servico, ler_paginacao, para_json

servico = criar_servico("equipamentos")

DESCRICAO = "serviço de consulta ao catálogo de equipamentos do NewSound"
VERSAO = "1.0"

TAMANHO_PADRAO = 6  # itens por página


@servico.get("/")
def get_info():
    return jsonify(descricao=DESCRICAO, versao=VERSAO)

SQL_PAGINA = """
    SELECT e.id, e.tipo, e.titulo, e.preco, e.imagem,
           COALESCE(ROUND(AVG(c.nota), 1), 0) AS media,
           COUNT(c.id) AS total_avaliacoes
    FROM equipamentos e
    LEFT JOIN comentarios c ON c.equipamento_id = e.id
    WHERE e.id > %s
    GROUP BY e.id
    ORDER BY e.id
    LIMIT %s
"""


@servico.get("/equipamentos")
def listar_equipamentos():
    """
    Lista paginada por cursor (lazy-loading) com rolagem circular:
    ao passar do último equipamento, continua a partir do primeiro.
    """
    ultimo_id, limite = ler_paginacao("ultimo_id", TAMANHO_PADRAO)

    pagina = []
    cursor = ultimo_id

    while len(pagina) < limite:
        lote = consultar(SQL_PAGINA, (cursor, limite - len(pagina)))

        if not lote:
            if cursor == 0:
                break      
            cursor = 0     
            continue

        pagina.extend(lote)
        cursor = lote[-1]["id"]

    return jsonify(para_json(pagina))

@servico.get("/equipamentos/<int:id_equipamento>")
def get_equipamento(id_equipamento):
    """Detalhe de um equipamento (inclui descrição e especificações)."""
    equipamentos = consultar(
        """
        SELECT e.id, e.tipo, e.titulo, e.preco, e.descricao,
               e.especificacoes, e.imagem,
               COALESCE(ROUND(AVG(c.nota), 1), 0) AS media,
               COUNT(c.id) AS total_avaliacoes
        FROM equipamentos e
        LEFT JOIN comentarios c ON c.equipamento_id = e.id
        WHERE e.id = %s
        GROUP BY e.id
        """,
        (id_equipamento,),
    )

    if not equipamentos:
        abort(404, description="equipamento não encontrado")

    return jsonify(para_json(equipamentos[0]))


if __name__ == "__main__":
    servico.run(host="0.0.0.0", port=5000)