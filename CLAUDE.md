# PontoCerto — app Flutter (`meu_ponto`)

Guia para o Claude Code continuar este projeto sem perder o histórico. Não contém senhas nem tokens.

## Contexto
- Projeto acadêmico (UFRPE-UAST): Projeto de Banco de Dados + Desenvolvimento para Dispositivos Móveis.
- Grupo: José Hélio da Silva Junior (app Flutter, é quem trabalha aqui), Wictor Belarmino da Silva (web), Luís Miguel Belfort Lucena Vila Nova.
- Sistema de ponto eletrônico multiempresa. Repositórios na org GitHub `PBD-M-PontoEletronico`: `ponto-certo-app` (este), `ponto-certo-web` (React/TS/Vite/Tailwind), `ponto-certo-api` (Java 21, Spring Boot 4, JWT, PostgreSQL).
- Caminhos locais (Windows): app `C:\Users\helio\StudioProjects\meu_ponto`, API `C:\Users\helio\IdeaProjects\ponto-certo-api`.
- O trabalho é feito por tarefas APP-01 a APP-12, seguindo os cards do documento `DocumentacaoProntaIA.md` do grupo.

## Como trabalhar com o Hélio
- Responder em português, direto e prático. Ele é iniciante em configuração de ambiente (Docker, Git, Android Studio): dar passos detalhados, um comando por vez.
- Dizer com clareza o que foi testado e o que só foi escrito. Não inflar o status.
- Quando o código muda bastante, entregar o arquivo completo (colagem de trechos já quebrou antes).
- Ele NÃO altera a API: pedidos ao backend são redigidos para ele enviar ao grupo.
- Visual sóbrio, sem "cara de IA": sem gradiente, sombra decorativa, ícones em bolinhas coloridas ou slogans. Ele rejeitou isso explicitamente.
- Dados de demonstração devem parecer reais (nomes, cargos, setores), sem "Teste" nem "Sem setor alocado".

## Convenções de git (PowerShell no Windows)
- Commits com vários `-m`, sem heredoc, sem acentos.
- Trailers `Co-Authored-By` são opcionais; ele ainda não decidiu se mantém.
- Descrição de PR/kanban no modelo da APP-02: título "APP NN — Nome ✅ Concluída", "Implementado em Flutter (branch X, PR aberto):", lista simples, "Pendências fora do escopo desta tarefa:". Sem tabelas nem cabeçalhos markdown nesse modelo.
- Nunca commitar: `lib/services/api_config.dart` com IP local, `application.yaml` e `docker-compose.yml` da API, a pasta `Claude outputs/`, nem `seed-pontocerto.ps1`.
- Usar `git add` com caminhos explícitos, nunca `git add .`.
- Preservar o final de linha original de cada arquivo (maioria CRLF; `main.dart` e `AndroidManifest.xml` são LF no repositório).

## Estado das branches
- `main`: APP-05 mergeado.
- `app-04`, `app-06`: existem, sem merge.
- `app-07-a-12` (commit 8b174b7): fila de envio, modo relógio de setor, histórico/espelho, escala, pedidos. PR ainda não aberto.
- `app-visual`: tema sóbrio (`lib/theme/app_theme.dart`), novo visual de splash, login e home, nome do app "PontoCerto", descrição do pubspec. Criada a partir da `app-07-a-12`. Conferir `git status`: pode haver mudanças sem commit.
- A API e o web já têm WEB-12 mergeado.

## Comandos
- `flutter analyze` (esperado: 0 erros; sobraram avisos antigos de info) e `flutter test` (3 testes em `test/widget_test.dart`).
- `flutter run` no aparelho (SM A556E). O build exige o NDK `28.2.13676358` instalado no Android Studio (SDK Manager > SDK Tools > Show Package Details).
- Nada aqui foi compilado pelo Claude na nuvem (sem Flutter lá). Quem valida é `flutter analyze/test/run` na máquina dele.

## Arquitetura do app
- Offline-first com sqflite (banco versão 8). A tabela `marcacao` nunca é apagada, só recebe ALTER. Tabelas de cache são limpas no logout (`limparTudo()`, inclui `cache_json`). Marcações têm dono (`usuarioId`).
- Fila de envio (`marcacao_service.dart`): UUID v4 por marcação, reenvio com o mesmo id é idempotente. A selfie vai no mesmo `POST /marcacoes` (campo `foto`), não à parte. 401 para a fila; 400/403/409/413 são falha definitiva; erro de rede mantém na fila.
- Modo relógio de setor (`USUARIO_SETOR`): lista de funcionários, selfie obrigatória, marcação no nome do funcionário, saída com senha do gestor (hash local). Não há senha por funcionário porque a API ainda não permite verificar.
- URL da API só em `lib/services/api_config.dart` (`kApiBaseUrl`). É const: trocar exige restart completo, não hot reload.
- Segredos em `flutter_secure_storage`. Dependências diretas incluem http, connectivity_plus, geolocator, local_auth, image_picker, flutter_image_compress, path_provider, crypto.

## Contrato da API (resumo)
- `POST /auth/login`; `GET /me/abertura?identificadorDispositivo=` (modo PESSOAL ou RELOGIO_SETOR).
- `POST /marcacoes` multipart (id UUID, selfie em `foto`). Status VALIDA | PENDENTE_ANALISE | RECUSADA. Validação em camadas: dispositivo, setor, perímetro GPS, selfie/biometria, alocação.
- `POST /solicitacoes` multipart (JUSTIFICATIVA|AJUSTE, anexo PDF/PNG/JPG até 5 MB); `GET /solicitacoes/minhas`. 400 = regra de negócio, 409 = pedido duplicado.
- `/usuarios/{id}/espelho`, `/relatorios/**` e `/fechamentos/**` são só para RH. Token JWT dura 24 h. Erros vêm em `ErrorResponseDTO`.
- Perfis: SUPERADMIN, RH_ADMIN, GESTOR, FUNCIONARIO, USUARIO_SETOR.

## Lacunas do backend (para o grupo)
1. `GET /me/espelho?mes=yyyy-MM` para o funcionário logado (o app já chama; hoje cai no cache).
2. Campo com o motivo das marcações PENDENTE_ANALISE no espelho.
3. Forma de verificar a senha de cada funcionário no totem sem desativar o celular dele.
4. Token de longa duração para USUARIO_SETOR.

## Ambiente local
- Postgres no Docker: contêiner `postgres-pontocerto`, banco `pontocerto_db` (volume `ponto-certo-api_postgres-data`). API em `http://localhost:8080`.
- Cadastro inicial: usuário `superadmin` inserido no banco e o script `seed-pontocerto.ps1` (fica em `Claude outputs/`, não é commitado) cria empresa, RH, gestor, 4 setores, escalas, funcionários e o relógio da Loja. Rodar uma vez por banco.
- No celular, o IP do computador na mesma rede Wi-Fi vai em `api_config.dart` (último usado: 192.168.1.109).

## Pendências
- Commitar e dar push das mudanças da `app-visual`; abrir os PRs das branches do app.
- Enviar ao grupo a mensagem com as 4 lacunas do backend.
- Ícone do launcher ainda é o padrão do Flutter.
- Corrigir o pitch (roteiro e slides): selfie não é "enviada à parte"; numeração WEB-01..12 / APP-01..12 só vale após os merges; Dashboard do painel web ainda é placeholder; "tempo real" é exagero; ver `Claude outputs/` e o README do app.
- Testar no aparelho o modo relógio e a selfie (ainda não confirmados).

## Histórico detalhado
@docs/CONTEXTO_DA_SESSAO.md
@docs/HANDOFF.md
