# NewSound 🎵

Aplicativo mobile de e-commerce de **equipamentos musicais** (guitarras, baterias, contrabaixos, amplificadores, teclados, pedaleiras etc.). O app exibe um catálogo em grid, especificações técnicas detalhadas, avaliações/comentários e um carrinho de compras, tudo alimentado por um **back-end em serviços web, cada um dentro de um container Docker**.

> Projeto da disciplina **Programação Móvel** (IFBA – Campus de Vitória da Conquista).
> **Avaliação I:** app Flutter com dados estáticos em arquivos JSON.
> **Avaliação II (esta versão):** os arquivos JSON foram substituídos **totalmente** por um back-end com serviços web e banco de dados em containers Docker.

---

## 🧭 Visão geral

| Pasta | O que é | Documentação |
|---|---|---|
| [`frontend/`](frontend/) | App **Flutter/Dart** (Provider para estado global) | [frontend/README.md](frontend/README.md) |
| [`backend/`](backend/) | 3 serviços **Flask** + **MySQL** + **Nginx** (imagens), orquestrados com Docker Compose | [backend/README.md](backend/README.md) |

### Funcionalidades

- **Catálogo em grid** com **lazy-loading** (páginas de 6 itens pedidas ao back-end conforme o usuário rola) e **rolagem circular**: ao chegar ao último equipamento, o back-end entrega o primeiro em diante.
- **Detalhe do equipamento**: descrição, especificações, média de avaliações e comentários também com lazy-loading (páginas de 5, do mais novo para o mais antigo).
- **Avaliações e comentários** (nota de 1 a 5): só quem **comprou** o equipamento pode comentar (regra validada no servidor).
- **Carrinho e compras** guardados no servidor: adicionar/remover unidades, finalizar a compra em uma transação única.
- **Imagens** servidas por um servidor de arquivos (Nginx) em container próprio.
- **Login simulado** (usuário mock), como na Avaliação I; o e-mail identifica o carrinho e as compras.

---

## 🏗️ Arquitetura

```mermaid
flowchart LR
    App["📱 App Flutter<br/>(Provider)"]

    subgraph Docker["🐳 Docker Compose (projeto newsound)"]
        EQ["equipamentos<br/>Flask :5001"]
        CO["comentarios<br/>Flask :5002"]
        CP["compras<br/>Flask :5003"]
        AR["arquivos<br/>Nginx :5010"]
        DB[("banco<br/>MySQL 8.4 :5011")]
    end

    App -->|HTTP/JSON| EQ
    App -->|HTTP/JSON| CO
    App -->|HTTP/JSON| CP
    App -->|GET imagens| AR
    EQ --> DB
    CO --> DB
    CP --> DB
```

Regra seguida: **um serviço → um container**, e o banco de dados e o servidor de arquivos também em containers próprios.

### Containers

| Container | Imagem | Porta no host | Função |
|---|---|---|---|
| `banco_newsound` | `mysql:8.4` | 5011 | Banco de dados (volume `dados_banco`) |
| `equipamentos_newsound` | build local (`python:3.12-slim`) | 5001 | Catálogo e detalhe dos equipamentos |
| `comentarios_newsound` | build local (`python:3.12-slim`) | 5002 | Listagem e cadastro de comentários |
| `compras_newsound` | build local (`python:3.12-slim`) | 5003 | Carrinho e compras |
| `arquivos_newsound` | `nginx:alpine` | 5010 | Imagens dos equipamentos |

---

## 🛠️ Tecnologias

**Front-end:** Flutter, Dart, Provider (estado global), `http` (cliente REST), Flutter SVG.
**Back-end:** Python, Flask, mysql-connector-python, MySQL 8.4, Nginx, Docker e Docker Compose.

---

## 📁 Estrutura do repositório

```text
NewSound/
├── README.md                 # este arquivo
├── backend/
│   ├── docker-compose.yml    # sobe banco, 3 serviços e servidor de arquivos
│   ├── .env.example          # credenciais de desenvolvimento
│   ├── banco/init.sql        # criação das tabelas + carga inicial
│   ├── core/                 # código compartilhado pelos serviços
│   ├── servicos/             # equipamentos/, comentarios/, compras/
│   └── imagens/              # imagens servidas pelo Nginx
└── frontend/
    ├── pubspec.yaml
    └── lib/
        ├── main.dart
        ├── gerenciador_estado.dart
        ├── api/              # configuração de URLs e cliente REST
        ├── componentes/      # widgets reutilizáveis
        ├── login/            # modelo de usuário (mock)
        ├── telas/            # Equipamentos, Especificações, Carrinho
        └── utilitarios/      # formatação de preço
```

---

## 🚀 Como rodar

### Pré-requisitos

- [Docker](https://www.docker.com/) com Docker Compose.
- SDK do [Flutter](https://docs.flutter.dev/get-started/install) (Dart `^3.13.1`).
- Emulador Android/iOS, navegador ou dispositivo físico.

### 1. Clonar

```bash
git clone https://github.com/Venan42/NewSound
cd NewSound
```

### 2. Subir o back-end

```bash
cd backend
cp .env.example .env          # Windows (PowerShell): Copy-Item .env.example .env
docker compose up --build
```

Na primeira execução o MySQL cria o banco e carrega os dados iniciais (14 equipamentos e 35 comentários). Para conferir que os serviços estão no ar:

```bash
curl http://localhost:5001/    # {"descricao": "...", "versao": "1.0"}
curl "http://localhost:5001/equipamentos?limite=3"
```

### 3. Rodar o app

```bash
cd ../frontend
flutter pub get
flutter run
```

O app descobre o endereço do servidor automaticamente: `10.0.2.2` no emulador Android (alias do `localhost` do computador) e `127.0.0.1` nas demais plataformas. Em **dispositivo físico**, informe o IP do computador na rede local:

```bash
flutter run --dart-define=SERVIDOR=192.168.0.10
```

Mais detalhes em [frontend/README.md](frontend/README.md) e [backend/README.md](backend/README.md).

### Recriar o banco do zero

```bash
cd backend
docker compose down -v        # apaga o volume do MySQL
docker compose up --build
```

---

## 🔄 O que mudou da Avaliação I para a Avaliação II

| Antes (Avaliação I) | Agora (Avaliação II) |
|---|---|
| `assets/jsons/equipamentos.json` e `comentarios.json` | Tabelas MySQL servidas pelos serviços `equipamentos` e `comentarios` |
| Imagens em `assets/imgs/` empacotadas no app | Imagens no container Nginx (`arquivos`); o banco guarda só o nome do arquivo |
| Carrinho e compras apenas em memória | Carrinho e compras persistidos no servidor (serviço `compras`) |
| Lista completa carregada de uma vez | **Lazy-loading** por cursor: catálogo (6 por vez) e comentários (5 por vez) |
| Catálogo com fim | Catálogo **circular** (volta ao primeiro equipamento depois do último) |

Em `assets/imgs/` permanecem apenas os ícones SVG da interface.

---

## 🔌 Resumo da API

| Serviço | Endpoints |
|---|---|
| equipamentos (`:5001`) | `GET /equipamentos?ultimo_id=&limite=` · `GET /equipamentos/<id>` |
| comentarios (`:5002`) | `GET /comentarios?equipamento=&antes_de=&limite=` · `POST /comentarios` |
| compras (`:5003`) | `GET /carrinho/<email>` · `POST /carrinho` · `DELETE /carrinho/<email>/<id_item>` · `POST /compras` · `GET /compras/<email>` |

Referência completa (parâmetros, corpos, códigos de status) em [backend/README.md](backend/README.md).
