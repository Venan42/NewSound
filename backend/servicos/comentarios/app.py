from flask import abort, jsonify, request

from core.banco import consultar, transacao
from core.utilitarios import (
    criar_servico,
    eh_inteiro,
    ler_corpo_json,
    ler_paginacao,
    para_json,
)

servico = criar_servico("comentarios")

DESCRICAO = "serviço de listagem e cadastro de comentários e avaliações"
VERSAO = "1.0"

TAMANHO_PADRAO = 5   # comentários por página
MAX_TEXTO = 1000     # caracteres


@servico.get("/")
def get_info():
    return jsonify(descricao=DESCRICAO, versao=VERSAO)


@servico.get("/comentarios")
def listar_comentarios():
    """
    Comentários de um equipamento, do mais novo para o mais antigo,
    paginados por cursor (lazy-loading).
    """
    equipamento = request.args.get("equipamento", type=int)
    if equipamento is None:
        abort(400, description="informe o parâmetro 'equipamento'")

    antes_de, limite = ler_paginacao("antes_de", TAMANHO_PADRAO)

    comentarios = consultar(
        """
        SELECT id, equipamento_id, usuario_nome AS usuario, nota, texto, data
        FROM comentarios
        WHERE equipamento_id = %s AND (%s = 0 OR id < %s)
        ORDER BY id DESC
        LIMIT %s
        """,
        (equipamento, antes_de, antes_de, limite),
    )

    return jsonify(para_json(comentarios))


@servico.post("/comentarios")
def adicionar_comentario():
    """
    Cadastra um comentário. Só quem já comprou o equipamento pode comentar.
    """
    corpo = ler_corpo_json()

    equipamento_id = corpo.get("equipamento_id")
    nome = str(corpo.get("usuario_nome") or "").strip()
    email = str(corpo.get("usuario_email") or "").strip().lower()
    nota = corpo.get("nota")
    texto = str(corpo.get("texto") or "").strip()

    if not eh_inteiro(equipamento_id):
        abort(400, description="'equipamento_id' deve ser um número inteiro")
    if not nome or len(nome) > 100:
        abort(400, description="'usuario_nome' é obrigatório (até 100 caracteres)")
    if not email or len(email) > 150:
        abort(400, description="'usuario_email' é obrigatório (até 150 caracteres)")
    if not eh_inteiro(nota) or not 1 <= nota <= 5:
        abort(400, description="'nota' deve ser um inteiro de 1 a 5")
    if not texto or len(texto) > MAX_TEXTO:
        abort(400, description=f"'texto' é obrigatório (até {MAX_TEXTO} caracteres)")

    if not consultar("SELECT id FROM equipamentos WHERE id = %s", (equipamento_id,)):
        abort(404, description="equipamento não encontrado")

    # comentário só para quem comprou
    comprou = consultar(
        """
        SELECT 1
        FROM itens_compra i
        JOIN compras c ON c.id = i.compra_id
        WHERE c.usuario_email = %s AND i.equipamento_id = %s
        LIMIT 1
        """,
        (email, equipamento_id),
    )
    if not comprou:
        abort(403, description="apenas quem comprou este equipamento pode comentar")

    with transacao() as cursor:
        cursor.execute(
            """
            INSERT INTO comentarios
                (equipamento_id, usuario_nome, usuario_email, nota, texto)
            VALUES (%s, %s, %s, %s, %s)
            """,
            (equipamento_id, nome, email, nota, texto),
        )
        novo_id = cursor.lastrowid

    criado = consultar(
        """
        SELECT id, equipamento_id, usuario_nome AS usuario, nota, texto, data
        FROM comentarios
        WHERE id = %s
        """,
        (novo_id,),
    )
    return jsonify(para_json(criado[0])), 201


if __name__ == "__main__":
    servico.run(host="0.0.0.0", port=5000)