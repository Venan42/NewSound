-- =====================================================================
-- NewSound - criação do banco e carga inicial
-- Executado automaticamente pelo MySQL no primeiro start do container
-- (somente quando o volume de dados está vazio).
-- Para recriar do zero:  docker compose down -v && docker compose up --build
-- =====================================================================

SET NAMES utf8mb4;

CREATE DATABASE IF NOT EXISTS newsound
  CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE newsound;

-- ---------------------------------------------------------------------
-- Equipamentos (catálogo). A imagem guarda apenas o NOME do arquivo;
-- o arquivo em si fica na pasta servicos/imagens (container "arquivos").
-- ---------------------------------------------------------------------
CREATE TABLE equipamentos (
  id             INT AUTO_INCREMENT PRIMARY KEY,
  tipo           VARCHAR(50)   NOT NULL,
  titulo         VARCHAR(200)  NOT NULL,
  preco          DECIMAL(10,2) NOT NULL,
  descricao      TEXT          NOT NULL,
  especificacoes TEXT          NOT NULL,
  imagem         VARCHAR(255)  NOT NULL
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Comentários e avaliações (nota de 1 a 5)
-- ---------------------------------------------------------------------
CREATE TABLE comentarios (
  id             INT AUTO_INCREMENT PRIMARY KEY,
  equipamento_id INT          NOT NULL,
  usuario_nome   VARCHAR(100) NOT NULL,
  usuario_email  VARCHAR(150) NOT NULL,
  nota           TINYINT      NOT NULL,
  texto          TEXT         NOT NULL,
  data           DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT chk_comentarios_nota CHECK (nota BETWEEN 1 AND 5),
  CONSTRAINT fk_comentarios_equipamento
    FOREIGN KEY (equipamento_id) REFERENCES equipamentos (id),
  INDEX idx_comentarios_equipamento (equipamento_id, id)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Compras: uma compra possui vários itens; cada unidade comprada é uma
-- linha em itens_compra (o mesmo equipamento pode se repetir).
-- ---------------------------------------------------------------------
CREATE TABLE compras (
  id            INT AUTO_INCREMENT PRIMARY KEY,
  usuario_email VARCHAR(150) NOT NULL,
  data          DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_compras_usuario (usuario_email)
) ENGINE=InnoDB;

CREATE TABLE itens_compra (
  id             INT AUTO_INCREMENT PRIMARY KEY,
  compra_id      INT NOT NULL,
  equipamento_id INT NOT NULL,
  CONSTRAINT fk_itens_compra
    FOREIGN KEY (compra_id) REFERENCES compras (id) ON DELETE CASCADE,
  CONSTRAINT fk_itens_equipamento
    FOREIGN KEY (equipamento_id) REFERENCES equipamentos (id)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Carrinho: itens que o usuário colocou e ainda não comprou. Uma linha por
-- unidade (o mesmo equipamento pode se repetir). 
-- ---------------------------------------------------------------------
CREATE TABLE carrinho_itens (
  id             INT AUTO_INCREMENT PRIMARY KEY,
  usuario_email  VARCHAR(150) NOT NULL,
  equipamento_id INT          NOT NULL,
  adicionado_em  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_carrinho_equipamento
    FOREIGN KEY (equipamento_id) REFERENCES equipamentos (id),
  INDEX idx_carrinho_usuario (usuario_email)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- Carga inicial: equipamentos
-- ---------------------------------------------------------------------
INSERT INTO equipamentos (id, tipo, titulo, preco, descricao, especificacoes, imagem) VALUES
(1, 'Guitarra', 'Guitarra Elétrica Jackson JS32 Dinky', 4235.00, 'A Jackson® JS Series Dinky® Arch Top JS32 DKA apresenta corpo em Poplar com topo arqueado e braço em Maple parafusado com reforço de grafite. Seus captadores humbucking de alto ganho com ímãs de cerâmica entregam sonoridade clara e potente para estilos musicais mais agressivos.', '- Corpo: Choupo (Poplar)\n- Braço: Bordo (Maple)\n- Escala: Amaranto com 24 trastes Jumbo\n- Captadores: 2 Humbuckers Jackson de alta saída\n- Ponte: Tremolo Floyd Rose de duplo bloqueio\n- Orientação: Destro', 'jackson_s32_dinky.png'),
(2, 'Guitarra', 'Guitarra Semi-acústica Giannini GAE06 DLX', 2150.00, 'A guitarra semi-acústica GAE06 DLX da linha Sonic Deluxe Giannini destaca-se pelo cuidado nos detalhes estéticos. Ela apresenta corpo em Maple, braço colado em formato ''C'' e proporciona conforto, ergonomia e um timbre encorpado ideal para jazz e blues.', '- Corpo: Maple (Semi-acústica)\n- Braço: Maple (Colado, formato ''C'')\n- Escala: Rosewood com 22 trastes médio jumbo\n- Captadores: 2 Humbuckers cerâmicos\n- Ponte: Tune-O-Matic\n- Orientação: Destro', 'gianinni_gae06_dlx.png'),
(3, 'Guitarra', 'Guitarra Elétrica Fender Signature Tom Morello Arm The Homeless', 18040.00, 'Inspirada no modelo icônico de Tom Morello, esta guitarra canaliza desde frases de jazz até riffs de metal abrasadores. Possui headstock personalizado em formato de taco de hóquei, sistema de tremolo Gotoh com trava dupla e a famosa arte provocativa ''Arm The Homeless''.', '- Corpo: Alder\n- Braço: Maple (Headstock ''taco de hóquei'')\n- Escala: Rosewood com 22 trastes médios jumbo\n- Captadores: EMG H (Braço) e EMG 85 (Ponte)\n- Ponte: Tremolo Gotoh com trava dupla\n- Orientação: Destro', 'fender_arm_the_homeless.png'),
(4, 'Guitarra', 'Guitarra Elétrica Fender Squier Jazzmaster Classic Vibe 60s', 2075.00, 'A Classic Vibe ''60s Jazzmaster® é uma homenagem fiel aos modelos da década de 1960. Ela produz o inegável timbre Jazzmaster graças aos seus captadores alnico single-coil, oferecendo um braço em formato de ''C'' fino e confortável com toque clássico.', '- Corpo: Choupo (Poplar)\n- Braço: Ácer (Maple, formato ''C'')\n- Escala: Loureiro indiano com 21 trastes\n- Captadores: 2 Fender Designed Alnico Single-Coil\n- Ponte: Vibrato flutuante estilo vintage sem bloqueio\n- Orientação: Destra', 'fender_squier_jazzmaster_60s.png'),
(5, 'Guitarra', 'Guitarra Headless Voik 600 VOIDLINE Ghost Fade', 1899.00, 'A guitarra headless Voik 600 une design futurista e alta performance, ideal para músicos que buscam conforto e ergonomia. Sua ponte monorail com afinadores integrados oferece excelente estabilidade e um acabamento premium.', '- Corpo: Mogno\n- Braço: Bordo torrado (Roasted Maple)\n- Escala: Bordo torrado com 24 trastes\n- Captadores: 2 Humbuckers\n- Ponte: Sistema Headless Individual (Monorail)\n- Orientação: Destro', 'voik_600_voidline_ghost_fade.png'),
(6, 'Bateria', 'Bateria Eletrônica Kit Completo', 1077.00, 'Desenvolvida especialmente para iniciantes e estudantes, esta bateria eletrônica dobrável oferece uma experiência de toque semelhante à de uma bateria acústica. Acompanha pads responsivos e módulos com centenas de sons, ideal para praticar em casa com baixo nível de ruído.', '- Tambores: 4 Pads de 8 polegadas\n- Pratos: 3 Pads de 10 polegadas\n- Módulo de som: 120 sons integrados e 20 kits pré-configurados\n- Conectividade: USB MIDI, Entrada AUX e Saída para fones de ouvido\n- Extras: Metrônomo integrado e estrutura metálica dobrável', 'bateria_eletronica.png'),
(7, 'Bateria', 'Bateria Acústica Nagano Performance Blue', 10777.00, 'A Bateria Nagano Performance Classic Full Cobalt Blue apresenta um kit com configuração expandida e timbres versáteis do agudo ao grave. Os tambores são construídos com cascos híbridos e acompanham um kit de ferragens duplas de excelente robustez.', '- Cascos: Híbridos em Birch e Mahogany\n- Tons e Surdos: Tons de 8", 10" e 12"; Surdos de 14" e 16"\n- Bumbo e Caixa: Bumbo 22x18" e Caixa 14x7"\n- Ferragens: Pedal, máquina de hi-hat, estantes e banco inclusos\n- Peles: Remo Pinstripe UT e Ambassador Coated UT', 'nagano_performance_blue.png'),
(8, 'Contrabaixo', 'Contrabaixo Elétrico Yamaha Trbx305', 4450.00, 'O Contrabaixo Yamaha TRBX305 de 5 cordas combina um visual arrojado na cor vermelha envernizada com um circuito ativo avançado. Seus captadores duplos cerâmicos entregam um som moderno e altamente ajustável através do equalizador de 2 bandas integrado.', '- Corpo: Mahogany\n- Braço: Maple (Bolt-on, formato "C")\n- Escala: Rosewood com 24 trastes\n- Captadores: 2 Double Coil Cerâmicos\n- Circuito: Ativo com equalizador de 2 bandas\n- Cordas: 5 cordas', 'yamaha_trbx_305.png'),
(9, 'Contrabaixo', 'Contrabaixo Elétrico Strinberg JBS-40', 1229.00, 'O Strinberg JBS40 Jazz Bass oferece a essência clássica dos baixos estilo Jazz com uma excelente relação custo-benefício. Apresenta controles de volume e tonalidade simples com captadores passivos, sendo uma ótima escolha para estudantes e músicos intermediários.', '- Corpo: Basswood (Tília)\n- Braço: Maple (Bolt-on, formato "C")\n- Escala: Rosewood com 21 trastes\n- Captadores: 2 Single-Coil estilo Jazz Bass (SS)\n- Circuito: Passivo\n- Cordas: 4 cordas', 'strinberg_jbs_40.png'),
(10, 'Amplificador', 'Amplificador de Guitarra Meteoro Vulcano Space Jr', 471.00, 'Um amplificador do tipo combo transistor leve, compacto e resistente. O Meteoro Space Junior possui dois canais que permitem a transição entre sons limpos e distorcidos, ideal para estudos diários de guitarra.', '- Tipo: Amplificador Combo Transistor\n- Potência/Canais: 2 canais\n- Conectores: Entrada P10 / Saída P10\n- Voltagem: 110V/220V\n- Peso: 4.1 kg', 'meteoro_vulcano.png'),
(11, 'Amplificador', 'Amplificador de Guitarra Fender Champion Li', 2970.00, 'O Fender Champion Li é um amplificador prático de alta qualidade, característico do design icônico da Fender. Com controles fáceis de usar e saída de som excepcional, ele conta com canais versáteis e reverb embutido para dar profundidade ao timbre.', '- Tipo: Amplificador Combo Transistor\n- Potência/Canais: 2 canais\n- Conectores: Entrada Jack\n- Efeitos: Reverb integrado\n- Peso: 8.6 kg', 'fender_champion_li.png'),
(12, 'Instrumento de sopro', 'Flauta Doce Soprano Yamaha Yrs23g', 47.00, 'A Flauta Doce Soprano Yamaha YRS-23G é amplamente recomendada por educadores musicais de todo o mundo. Construída em resina ABS durável, ela utiliza o sistema germânico que facilita o aprendizado das primeiras notas para jovens estudantes.', '- Tipo: Flauta Doce Soprano (Afinação em Dó)\n- Sistema de Digitação: Germânico\n- Material: Resina ABS de alta durabilidade\n- Construção: Corpo dividido em 3 partes\n- Indicação: Estudantes, iniciantes e musicalização infantil', 'yamaha_soprano.png'),
(13, 'Teclado', 'Teclado Sintetizador Roland XPS-10X 61', 4599.00, 'O Roland XPS-10X BK é um sintetizador prático e profissional, oferecendo mais de 1600 timbres variados e de altíssima qualidade. Com pads multifuncionais e opção de carregamento de expansões, entrega muita versatilidade para palcos e estúdios.', '- Teclas: 61 teclas sensíveis à velocidade\n- Polifonia: 128 vozes\n- Sons: Mais de 1600 timbres integrados e suporte a expansões World\n- Recursos Adicionais: 8 pads multifuncionais, sequencer de 8 pistas e player de áudio\n- Conectividade: Porta USB-C (Áudio e MIDI)', 'roland_xps_10x_61.png'),
(14, 'Pedaleira', 'Pedaleira Multiefeitos Boss Me 90', 4748.00, 'A BOSS ME-90 é uma pedaleira multiefeitos focada na praticidade, permitindo ajustar efeitos rapidamente através de knobs. Construída com tecnologia de modelagem AIRD de 32 bits, ela traz qualidade de estúdio e flexibilidade de gravação por meio de sua interface USB.', '- Tipo: Pedaleira multiefeitos para guitarra\n- Processamento: 32 bits em ponto flutuante com conversão de 24 bits\n- Memória: 36 patches de usuário e 36 presets\n- Recursos: Modelagem AIRD, suporte a IRs e pedal de expressão integrado\n- Conectividade: USB-C e conector para adaptador Bluetooth opcional', 'boss_me_90.png');

-- ---------------------------------------------------------------------
-- Carga inicial: comentários (e-mails fictícios, datas espaçadas)
-- ---------------------------------------------------------------------
INSERT INTO comentarios (equipamento_id, usuario_nome, usuario_email, nota, texto, data) VALUES
(1, 'Rafael M.', 'rafael.m@email.com', 5, 'Excelente instrumento, superou minhas expectativas. Recomendo!', '2026-10-01 08:00:00'),
(1, 'Lucas P.', 'lucas.p@email.com', 5, 'Chegou bem embalado e funciona perfeitamente. Compraria de novo.', '2026-10-01 19:00:00'),
(1, 'Diego F.', 'diego.f@email.com', 4, 'Ótimo para quem está começando ou quer algo confiável nos ensaios.', '2026-10-02 06:00:00'),
(2, 'Camila S.', 'camila.s@email.com', 4, 'Muito bom pelo preço, acabamento bonito e som de qualidade.', '2026-10-02 17:00:00'),
(2, 'Ana Beatriz', 'ana.beatriz@email.com', 3, 'É bom, mas esperava um pouco mais pelo valor. Atende o básico.', '2026-10-03 04:00:00'),
(3, 'Lucas P.', 'lucas.p@email.com', 5, 'Chegou bem embalado e funciona perfeitamente. Compraria de novo.', '2026-10-03 15:00:00'),
(3, 'Diego F.', 'diego.f@email.com', 4, 'Ótimo para quem está começando ou quer algo confiável nos ensaios.', '2026-10-04 02:00:00'),
(3, 'Marcos T.', 'marcos.t@email.com', 4, 'Bom custo-benefício. Só precisei fazer um pequeno ajuste inicial.', '2026-10-04 13:00:00'),
(4, 'Ana Beatriz', 'ana.beatriz@email.com', 3, 'É bom, mas esperava um pouco mais pelo valor. Atende o básico.', '2026-10-05 00:00:00'),
(4, 'Juliana R.', 'juliana.r@email.com', 5, 'Qualidade impecável, o som é muito claro. Vale cada centavo.', '2026-10-05 11:00:00'),
(5, 'Diego F.', 'diego.f@email.com', 4, 'Ótimo para quem está começando ou quer algo confiável nos ensaios.', '2026-10-05 22:00:00'),
(5, 'Marcos T.', 'marcos.t@email.com', 4, 'Bom custo-benefício. Só precisei fazer um pequeno ajuste inicial.', '2026-10-06 09:00:00'),
(5, 'Camila S.', 'camila.s@email.com', 4, 'Muito bom pelo preço, acabamento bonito e som de qualidade.', '2026-10-06 20:00:00'),
(6, 'Juliana R.', 'juliana.r@email.com', 5, 'Qualidade impecável, o som é muito claro. Vale cada centavo.', '2026-10-07 07:00:00'),
(6, 'Rafael M.', 'rafael.m@email.com', 5, 'Excelente instrumento, superou minhas expectativas. Recomendo!', '2026-10-07 18:00:00'),
(7, 'Marcos T.', 'marcos.t@email.com', 4, 'Bom custo-benefício. Só precisei fazer um pequeno ajuste inicial.', '2026-10-08 05:00:00'),
(7, 'Camila S.', 'camila.s@email.com', 4, 'Muito bom pelo preço, acabamento bonito e som de qualidade.', '2026-10-08 16:00:00'),
(7, 'Ana Beatriz', 'ana.beatriz@email.com', 3, 'É bom, mas esperava um pouco mais pelo valor. Atende o básico.', '2026-10-09 03:00:00'),
(8, 'Rafael M.', 'rafael.m@email.com', 5, 'Excelente instrumento, superou minhas expectativas. Recomendo!', '2026-10-09 14:00:00'),
(8, 'Lucas P.', 'lucas.p@email.com', 5, 'Chegou bem embalado e funciona perfeitamente. Compraria de novo.', '2026-10-10 01:00:00'),
(9, 'Camila S.', 'camila.s@email.com', 4, 'Muito bom pelo preço, acabamento bonito e som de qualidade.', '2026-10-10 12:00:00'),
(9, 'Ana Beatriz', 'ana.beatriz@email.com', 3, 'É bom, mas esperava um pouco mais pelo valor. Atende o básico.', '2026-10-10 23:00:00'),
(9, 'Juliana R.', 'juliana.r@email.com', 5, 'Qualidade impecável, o som é muito claro. Vale cada centavo.', '2026-10-11 10:00:00'),
(10, 'Lucas P.', 'lucas.p@email.com', 5, 'Chegou bem embalado e funciona perfeitamente. Compraria de novo.', '2026-10-11 21:00:00'),
(10, 'Diego F.', 'diego.f@email.com', 4, 'Ótimo para quem está começando ou quer algo confiável nos ensaios.', '2026-10-12 08:00:00'),
(11, 'Ana Beatriz', 'ana.beatriz@email.com', 3, 'É bom, mas esperava um pouco mais pelo valor. Atende o básico.', '2026-10-12 19:00:00'),
(11, 'Juliana R.', 'juliana.r@email.com', 5, 'Qualidade impecável, o som é muito claro. Vale cada centavo.', '2026-10-13 06:00:00'),
(11, 'Rafael M.', 'rafael.m@email.com', 5, 'Excelente instrumento, superou minhas expectativas. Recomendo!', '2026-10-13 17:00:00'),
(12, 'Diego F.', 'diego.f@email.com', 4, 'Ótimo para quem está começando ou quer algo confiável nos ensaios.', '2026-10-14 04:00:00'),
(12, 'Marcos T.', 'marcos.t@email.com', 4, 'Bom custo-benefício. Só precisei fazer um pequeno ajuste inicial.', '2026-10-14 15:00:00'),
(13, 'Juliana R.', 'juliana.r@email.com', 5, 'Qualidade impecável, o som é muito claro. Vale cada centavo.', '2026-10-15 02:00:00'),
(13, 'Rafael M.', 'rafael.m@email.com', 5, 'Excelente instrumento, superou minhas expectativas. Recomendo!', '2026-10-15 13:00:00'),
(13, 'Lucas P.', 'lucas.p@email.com', 5, 'Chegou bem embalado e funciona perfeitamente. Compraria de novo.', '2026-10-16 00:00:00'),
(14, 'Marcos T.', 'marcos.t@email.com', 4, 'Bom custo-benefício. Só precisei fazer um pequeno ajuste inicial.', '2026-10-16 11:00:00'),
(14, 'Camila S.', 'camila.s@email.com', 4, 'Muito bom pelo preço, acabamento bonito e som de qualidade.', '2026-10-16 22:00:00');