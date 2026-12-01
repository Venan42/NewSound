# NewSound – Front-end 📱

Aplicativo **Flutter/Dart** do NewSound. Consome os serviços web do [back-end](../backend/README.md) por HTTP/JSON; não há mais nenhum dado estático em arquivos JSON.

---

## 🛠️ Tecnologias

| Pacote | Uso |
|---|---|
| **Flutter** / **Dart** `^3.13.1` | Framework e linguagem |
| **provider** | Gerenciamento de estado global reativo (`ChangeNotifier`) |
| **http** | Chamadas REST ao back-end |
| **flutter_svg** | Ícones vetoriais da interface |

> O código importa `package:http/http.dart`; confirme que `http` está listado em `dependencies` no `pubspec.yaml` (`flutter pub add http`).

---

## 📁 Estrutura de `lib/`

```text
lib/
├── main.dart                    # MaterialApp, tema, AppBar (conta e carrinho), troca de telas
├── gerenciador_estado.dart      # Estado global: navegação, catálogo, login e carrinho
├── api/
│   ├── configuracao.dart        # Endereço do servidor e portas dos serviços
│   └── servicos.dart            # Cliente REST (todas as chamadas ao back-end)
├── componentes/
│   ├── avaliacao_estrelas.dart  # Estrelas + média (com meia estrela)
│   ├── cartao_equipamento.dart  # Cartão do catálogo
│   └── imagem_equipamento.dart  # Imagem de rede com loading e ícone de fallback
├── login/
│   └── usuario.dart             # Modelo Usuario e usuarioMock
├── telas/
│   ├── equipamentos.dart        # Catálogo em grid com lazy-loading circular
│   ├── especificacoes.dart      # Detalhe, comentários (lazy-loading) e novo comentário
│   └── carrinho.dart            # Carrinho e finalização da compra
└── utilitarios/
    └── formatacao.dart          # formatarPreco(4235) → "R$ 4.235,00"
```

---

## 🧩 Como o app funciona

### Navegação

Não usa `Navigator`: o `GerenciadorEstado` guarda qual tela está em exibição (`EmExibicao.telaEquipamentos`, `telaEspecificacoes`, `telaCarrinho`) e o `TelaPrincipal` (em `main.dart`) mostra o widget correspondente, mantendo a mesma `AppBar`. O botão de conta (login/logout) fica à esquerda e o carrinho, com contador de itens, à direita.

### Estado global (`GerenciadorEstado`)

| Área | O que guarda | Principais métodos |
|---|---|---|
| Navegação | tela atual e id do equipamento aberto | `exibirEquipamentos()`, `exibirEspecificacoes(id)`, `exibirCarrinho()` |
| Catálogo | lista de equipamentos, `carregando`, `temMais`, `erro`, posição da rolagem | `carregarMaisEquipamentos()`, `atualizarEquipamentoNoCatalogo()` |
| Login | usuário (mock) e `estaLogado` | `login()`, `logout()` |
| Carrinho | itens e valor total (vindos do servidor) | `adicionarCarrinho()`, `removerDoCarrinho()`, `finalizarCompra()` |

Ao fazer login, o app busca no servidor o **carrinho** e as **compras** do usuário. O login vale mesmo que essa busca falhe, e a tela avisa o erro.

### 🔄 Lazy-loading

O app nunca baixa a lista inteira; pede uma página por vez conforme o usuário rola.

**Catálogo (`telas/equipamentos.dart`)**
- Páginas de **6** equipamentos: `GET /equipamentos?ultimo_id=<id do último>&limite=6`.
- Quando faltam menos de **300 px** para o fim da rolagem (`extentAfter < 300`), pede a próxima página. Também pede mais se a primeira página não encher a tela.
- `carregarMaisEquipamentos()` ignora chamadas enquanto já está carregando.
- A posição da rolagem é guardada no estado, então o usuário volta ao mesmo ponto ao retornar do detalhe.
- Rodapé com indicador de carregamento e, em caso de falha, mensagem com botão **"Tentar novamente"**.

**Catálogo circular**
- O back-end devolve, depois do último equipamento, o primeiro em diante; por isso o app só considera que acabou se a página vier **vazia**.
- O mesmo equipamento pode aparecer várias vezes na lista. Ao postar um comentário, `atualizarEquipamentoNoCatalogo()` atualiza média e total em **todos** os cartões repetidos.
- A lista cresce enquanto o usuário rola; para este projeto isso não é problema.

**Comentários (`telas/especificacoes.dart`)**
- Páginas de **5**, do mais novo para o mais antigo: `GET /comentarios?equipamento=<id>&antes_de=<id do último>&limite=5`.
- Mesmo gatilho de rolagem do catálogo. Aqui a página menor que 5 indica o fim.
- Ao publicar, o comentário novo é inserido no topo e a média do equipamento é recarregada.

### Comentários só para quem comprou

A tela de especificações só libera o formulário se o usuário estiver logado e tiver o equipamento em `compras` (`usuarioComprou(id)`). O servidor valida a mesma regra e responde `403` caso contrário.

### Carrinho e compras

O carrinho vive no **servidor**. Cada unidade é uma linha; remover usa o **id da linha** (`item['id']`), não o do equipamento. **Efetuar compra** chama `POST /compras`, atualiza as compras do usuário e esvazia o carrinho.

### Tratamento de erros

`api/servicos.dart` converte qualquer falha em `ErroServico` com mensagem amigável: timeout de **10 s** ("O servidor demorou demais…"), sem conexão ("Não foi possível conectar…") ou a mensagem `erro` enviada pelo back-end. As telas exibem essas mensagens em `SnackBar` ou no rodapé do catálogo.

---

## 🌐 Configuração do servidor

`lib/api/configuracao.dart` monta as URLs dos serviços:

| Serviço | Porta | URL de exemplo |
|---|---|---|
| Equipamentos | 5001 | `http://10.0.2.2:5001` |
| Comentários | 5002 | `http://10.0.2.2:5002` |
| Compras | 5003 | `http://10.0.2.2:5003` |
| Imagens (Nginx) | 5010 | `http://10.0.2.2:5010/<arquivo>` |

O endereço do servidor é escolhido assim:

1. Se `--dart-define=SERVIDOR=<endereço>` for informado, usa esse valor.
2. No **emulador Android**: `10.0.2.2` (o `localhost` do computador).
3. Nas demais plataformas (desktop, iOS Simulator): `127.0.0.1`.

```bash
flutter run                                   # emulador Android ou desktop
flutter run --dart-define=SERVIDOR=192.168.0.10   # celular físico (IP do PC na rede)
```

No celular físico, o aparelho e o computador devem estar na **mesma rede** e o firewall do computador deve permitir as portas 5001, 5002, 5003 e 5010.

## 🚀 Como rodar

1. Suba o back-end (veja [backend/README.md](../backend/README.md)):
   ```bash
   cd backend && cp .env.example .env && docker compose up --build
   ```
2. Em outro terminal:
   ```bash
   cd frontend
   flutter pub get
   flutter run
   ```

### Login de teste

O login continua **simulado**: no menu da conta, escolha **Login** para entrar como `Usuário Mock` (`mock@email.com`). Faça login para usar o carrinho; compre um equipamento para liberar os comentários dele.

---

## 🖼️ Assets

`assets/imgs/` contém só os ícones SVG da interface (declarada no `pubspec.yaml`). As **imagens dos equipamentos** vêm do servidor de arquivos (`ImagemEquipamento` usa `Image.network`, com indicador de carregamento e ícone de nota musical se falhar).
