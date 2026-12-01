# NewSound – Back-end 🐳

Serviços web do NewSound: **3 APIs REST em Flask**, um **banco MySQL** e um **servidor de arquivos Nginx**, cada um em seu próprio container e orquestrados com Docker Compose.

---

## 📦 Componentes

| Container | Porta (host → container) | Descrição |
|---|---|---|
| `banco_newsound` | 5011 → 3306 | MySQL 8.4 (utf8mb4). Dados no volume `dados_banco` |
| `equipamentos_newsound` | 5001 → 5000 | Catálogo paginado (circular) e detalhe de equipamento |
| `comentarios_newsound` | 5002 → 5000 | Comentários e avaliações de cada equipamento |
| `compras_newsound` | 5003 → 5000 | Carrinho e compras |
| `arquivos_newsound` | 5010 → 80 | Nginx servindo `./imagens` somente leitura |

Os três serviços Flask usam o **mesmo banco**, mas com um usuário próprio (`MYSQL_USER`), não o `root`. Os serviços só sobem depois que o `healthcheck` do MySQL passa (`depends_on: condition: service_healthy`).

---

## 📁 Estrutura

```text
backend/
├── docker-compose.yml
├── .env.example               # variáveis do MySQL (copie para .env)
├── .dockerignore
├── pyproject.toml             # dependências para rodar fora do Docker (Python >= 3.13)
├── banco/
│   └── init.sql               # tabelas + carga inicial
├── core/                      # código compartilhado (copiado para cada imagem)
│   ├── banco.py               # conexão e transações MySQL
│   └── utilitarios.py         # app Flask padrão, erros, paginação, JSON
├── imagens/                   # arquivos de imagem (servidos pelo Nginx)
└── servicos/
    ├── equipamentos/          # app.py, Dockerfile, requirements.txt
    ├── comentarios/           # app.py, Dockerfile, requirements.txt
    └── compras/               # app.py, Dockerfile, requirements.txt
```

O **contexto de build** de cada Dockerfile é a raiz do `backend/`, para que todos consigam copiar a pasta `core/`.

---

## 🚀 Como executar

```bash
cd backend
cp .env.example .env              # Windows (PowerShell): Copy-Item .env.example .env
docker compose up --build         # primeiro plano (logs na tela)
# ou: docker compose up --build -d
```

Comandos úteis:

```bash
docker compose ps                 # estado dos containers
docker compose logs -f equipamentos
docker compose down               # para e remove os containers (mantém os dados)
docker compose down -v            # idem, apagando também o banco
```

### Variáveis de ambiente (`.env`)

| Variável | Valor de exemplo | Uso |
|---|---|---|
| `MYSQL_ROOT_PASSWORD` | `admin` | Senha do root do MySQL |
| `MYSQL_DATABASE` | `newsound` | Nome do banco |
| `MYSQL_USER` | `newsound` | Usuário usado pelos serviços |
| `MYSQL_PASSWORD` | `newsound123` | Senha desse usuário |

Dentro do Compose, os serviços recebem `DB_HOST=banco`, `DB_NAME`, `DB_USER` e `DB_PASSWORD` (derivados das variáveis acima). Os valores do `.env.example` são de **desenvolvimento acadêmico**; não use em produção.

### Recriar o banco

O `init.sql` só roda quando o volume do MySQL está **vazio**. Depois de alterá-lo, recrie o volume:

```bash
docker compose down -v && docker compose up --build
```

### Imagens

A coluna `imagem` da tabela `equipamentos` guarda **apenas o nome do arquivo**. O arquivo precisa existir em `backend/imagens/` e é servido em `http://<servidor>:5010/<nome-do-arquivo>`.

---

## 🗄️ Banco de dados

```mermaid
erDiagram
    equipamentos ||--o{ comentarios : "recebe"
    equipamentos ||--o{ carrinho_itens : "está em"
    equipamentos ||--o{ itens_compra : "é comprado em"
    compras ||--|{ itens_compra : "contém"

    equipamentos {
        int id PK
        varchar tipo
        varchar titulo
        decimal preco
        text descricao
        text especificacoes
        varchar imagem
    }
    comentarios {
        int id PK
        int equipamento_id FK
        varchar usuario_nome
        varchar usuario_email
        tinyint nota "1 a 5"
        text texto
        datetime data
    }
    compras {
        int id PK
        varchar usuario_email
        datetime data
    }
    itens_compra {
        int id PK
        int compra_id FK
        int equipamento_id FK
    }
    carrinho_itens {
        int id PK
        varchar usuario_email
        int equipamento_id FK
        datetime adicionado_em
    }
```

- **Uma linha por unidade**: o mesmo equipamento pode aparecer várias vezes no carrinho e nas compras.
- `comentarios.nota` tem `CHECK (nota BETWEEN 1 AND 5)`.
- `itens_compra` é removido em cascata junto com a compra (`ON DELETE CASCADE`).
- Não há tabela de usuários: o **e-mail** identifica carrinho, compras e comentários (o login do app é simulado).
- Carga inicial: **14 equipamentos** (guitarras, baterias, contrabaixos, amplificadores, flauta, teclado e pedaleira) e **35 comentários**.

---

## 🔌 Referência da API

Todas as respostas são JSON (UTF-8, com acentos legíveis). Preços são números (`4235.0`) e datas vêm como `"AAAA-MM-DD HH:MM"`.

### Formato de erro

```json
{ "erro": "mensagem explicativa" }
```

| Status | Quando |
|---|---|
| 400 | Parâmetro ou corpo inválido |
| 403 | Ação não permitida (comentar sem ter comprado) |
| 404 | Recurso não encontrado |
| 405 | Método não permitido |
| 500 | Erro no banco ou erro interno |

### Paginação por cursor (lazy-loading)

As listas não usam `offset`: o app informa o **id do último item que já tem** e recebe os seguintes. É mais estável quando há inserções durante a navegação.

| Parâmetro | Padrão | Observação |
|---|---|---|
| cursor (`ultimo_id` ou `antes_de`) | `0` | `0` = começar do início; valores negativos ou inválidos viram `0` |
| `limite` | do serviço (6 ou 5) | Limitado entre 1 e **50** |

---

### 🎸 Serviço `equipamentos` — `http://localhost:5001`

#### `GET /`
Informações do serviço: `{"descricao": "...", "versao": "1.0"}`.

#### `GET /equipamentos?ultimo_id=0&limite=6`
Lista paginada do catálogo, **ordenada por `id`**, com média e total de avaliações. Padrão: 6 itens.

```json
[
  {
    "id": 1,
    "tipo": "Guitarra",
    "titulo": "Guitarra Elétrica Jackson JS32 Dinky",
    "preco": 4235.0,
    "imagem": "jackson.png",
    "media": 4.7,
    "total_avaliacoes": 3
  }
]
```

##### 🔁 Rolagem circular

Quando os itens depois de `ultimo_id` acabam, o serviço **completa a página recomeçando pelo primeiro equipamento** (`id` mais baixo). Assim o catálogo nunca "termina", mesmo com poucos dados:

```text
14 equipamentos, limite=6
ultimo_id=0   → 1, 2, 3, 4, 5, 6
ultimo_id=6   → 7, 8, 9, 10, 11, 12
ultimo_id=12  → 13, 14, 1, 2, 3, 4      ← deu a volta
ultimo_id=4   → 5, 6, 7, 8, 9, 10
```

Funcionamento: o serviço repete a consulta `WHERE id > cursor ... LIMIT <faltam>`; se não vier nada, volta o cursor para `0` e continua até completar `limite`. Se houver menos equipamentos que o `limite`, o catálogo se repete dentro da própria página. Com o **catálogo vazio** a resposta é `[]` (sem loop infinito).

> Consequência para o cliente: o mesmo equipamento pode aparecer várias vezes na lista, e uma página menor que `limite` **não** indica fim de dados — só `[]` indica.

#### `GET /equipamentos/<id>`
Detalhe de um equipamento (inclui `descricao` e `especificacoes`).

- `200` → objeto completo
- `404` → `{"erro": "equipamento não encontrado"}`

---

### 💬 Serviço `comentarios` — `http://localhost:5002`

#### `GET /`
Informações do serviço (versão 1.0).

#### `GET /comentarios?equipamento=1&antes_de=0&limite=5`
Comentários de um equipamento, do **mais novo para o mais antigo** (`ORDER BY id DESC`). Para a próxima página, envie em `antes_de` o `id` do último comentário recebido. Padrão: 5 itens.

| Parâmetro | Obrigatório | Descrição |
|---|---|---|
| `equipamento` | sim | Id do equipamento (sem ele → `400`) |
| `antes_de` | não | Devolve comentários com `id` menor que esse valor (`0` = os mais recentes) |
| `limite` | não | Itens por página |

```json
[
  {
    "id": 3,
    "equipamento_id": 1,
    "usuario": "Diego F.",
    "nota": 4,
    "texto": "Ótimo para quem está começando...",
    "data": "2026-10-02 06:00"
  }
]
```

#### `POST /comentarios`
Cadastra um comentário. **Só quem já comprou o equipamento pode comentar.**

```json
{
  "equipamento_id": 3,
  "usuario_nome": "Usuário Mock",
  "usuario_email": "mock@email.com",
  "nota": 5,
  "texto": "Excelente guitarra!"
}
```

| Validação | Regra |
|---|---|
| `equipamento_id` | inteiro; o equipamento deve existir (`404` se não) |
| `usuario_nome` | obrigatório, até 100 caracteres |
| `usuario_email` | obrigatório, até 150 caracteres (gravado em minúsculas) |
| `nota` | inteiro de 1 a 5 |
| `texto` | obrigatório, até 1000 caracteres |
| compra | o e-mail precisa ter o equipamento em `itens_compra`; senão `403` |

Resposta `201` com o comentário criado (mesmo formato da listagem).

---

### 🛒 Serviço `compras` — `http://localhost:5003`

#### `GET /`
Informações do serviço (versão 2.0).

#### `GET /carrinho/<email>`
Carrinho do usuário (vazio se nada foi adicionado).

```json
{
  "itens": [
    { "id": 12, "equipamento_id": 3, "titulo": "...", "tipo": "Guitarra", "preco": 18040.0, "imagem": "..." }
  ],
  "total_itens": 1,
  "valor_total": 18040.0
}
```

`itens[].id` é o id da **linha do carrinho** (usado para remover aquela unidade), diferente de `equipamento_id`.

#### `POST /carrinho`
Adiciona **uma unidade** ao carrinho.

```json
{ "email": "mock@email.com", "equipamento_id": 3 }
```

- `201` → `{"id": 12, "total_itens": 1}`
- `400` → e-mail ou `equipamento_id` inválido, ou carrinho com **50 itens** (máximo)
- `404` → equipamento inexistente

#### `DELETE /carrinho/<email>/<id_item>`
Remove uma unidade (só se a linha pertencer àquele e-mail).

- `200` → `{"total_itens": N}` (itens restantes)
- `404` → item não encontrado no carrinho

#### `POST /compras`
Finaliza a compra de **tudo** o que está no carrinho.

```json
{ "email": "mock@email.com" }
```

Numa **única transação**: cria a compra, copia os itens do carrinho para `itens_compra` e esvazia o carrinho. Se qualquer passo falhar, nada é gravado. O carrinho é lido com `FOR UPDATE`, então duas finalizações simultâneas não compram o mesmo carrinho duas vezes.

- `201` → `{"id": 7, "total_itens": 2, "valor_total": 20190.0}`
- `400` → carrinho vazio

#### `GET /compras/<email>`
Ids dos equipamentos já comprados, um por unidade comprada.

```json
{ "itens": [3, 3, 8] }
```

---

## 🧪 Testes rápidos com `curl`

```bash
# catálogo (primeira página e depois a "volta")
curl "http://localhost:5001/equipamentos?ultimo_id=0&limite=6"
curl "http://localhost:5001/equipamentos?ultimo_id=12&limite=6"

# detalhe
curl http://localhost:5001/equipamentos/1

# comentários (mais recentes primeiro)
curl "http://localhost:5002/comentarios?equipamento=1&limite=5"

# adicionar ao carrinho e comprar
curl -X POST http://localhost:5003/carrinho \
  -H "Content-Type: application/json" \
  -d '{"email":"mock@email.com","equipamento_id":3}'
curl -X POST http://localhost:5003/compras \
  -H "Content-Type: application/json" \
  -d '{"email":"mock@email.com"}'

# agora o usuário pode comentar o equipamento 3
curl -X POST http://localhost:5002/comentarios \
  -H "Content-Type: application/json" \
  -d '{"equipamento_id":3,"usuario_nome":"Usuário Mock","usuario_email":"mock@email.com","nota":5,"texto":"Ótima!"}'
```

---

## 🧱 Código compartilhado (`core/`)

**`core/banco.py`**
- `conectar()`: abre conexão usando `DB_HOST`, `DB_NAME`, `DB_USER`, `DB_PASSWORD`.
- `consultar(sql, parametros)`: executa um `SELECT` **sempre parametrizado** e devolve lista de dicionários.
- `transacao()`: gerenciador de contexto para escritas; `commit` ao sair do bloco e `rollback` em qualquer erro.

**`core/utilitarios.py`**
- `criar_servico(nome)`: cria o app Flask com JSON legível e tratamento de erros padronizado (`HTTPException`, erros do MySQL e erros inesperados viram `{"erro": ...}`).
- `para_json(dados)`: converte `Decimal` → número e `datetime` → `"AAAA-MM-DD HH:MM"`.
- `ler_paginacao(nome_cursor, padrao, maximo=50)`: lê `?<cursor>=N&limite=M` com valores seguros.
- `ler_corpo_json()`: devolve o corpo como `dict` ou responde `400`.
- `eh_inteiro(valor)`: `True` só para `int` de verdade (exclui `bool`).

---

## 🔒 Observações de segurança e escopo

- Projeto acadêmico: credenciais de desenvolvimento versionadas em `.env.example`, sem autenticação real (o e-mail identifica o usuário) e servidor de desenvolvimento do Flask (`python app.py`).
- Todas as consultas usam parâmetros (`%s`), sem concatenar entrada do usuário em SQL.
- Não há CORS configurado: o consumo previsto é pelo app mobile/desktop. Para rodar o app Flutter **no navegador** (`flutter run -d chrome`), seria preciso habilitar CORS nos serviços (por exemplo, com `flask-cors`).