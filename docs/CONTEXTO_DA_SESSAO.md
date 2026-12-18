# Contexto detalhado da sessão (histórico para o Claude Code)

Resumo do que foi feito e decidido na conversa anterior (Claude na nuvem). Sem senhas nem tokens.

## O que foi entregue
- APP-06 verificada e corrigida; APP-07 a APP-12 implementadas na branch `app-07-a-12`. `flutter analyze`: 0 erros (15 avisos antigos); `flutter test`: 3 passaram. O Hélio rodou o app no celular e disse que funcionou. Ele NÃO confirmou ter testado o modo relógio nem a selfie.
- Depois: tema sóbrio e novo visual (branch `app-visual`), ainda sem merge.

## Arquivos principais (lib/)
- `services/api_config.dart`: `kApiBaseUrl`, único lugar da URL da API (usado por auth, sync, marcacao, relogio, espelho e solicitacao services).
- `services/database_helper.dart` (versão 8): tabela `marcacao` completa no `_onCreate` (id, tipo, dataHora, horaAparelhoEpochMs, desvioRelogioMs, latitude, longitude, setorId, metodoConfirmacao, digitalConfirmada, selfiePath, selfieEnviada, enviada, usuarioId, offline, statusServidor, motivoRecusa, erroEnvio, falhaDefinitiva, tentativas); `cache_json` e `solicitacao_local` criadas por `_criarTabelasV8`; `_onUpgrade` com blocos `<7` e `<8`. `getMarcacoesHoje` filtra por dono.
- `services/marcacao_service.dart`: fila v2 (`ResumoEnvio`, `mudancas`, guarda `_emAndamento`, `enviarPendentes({manual})`).
- `widgets/fila_envio_card.dart`: card "N marcações ainda não subiram" com motivos e "Enviar agora / Tentar de novo".
- `screens/home_screen.dart`: ouve a conectividade e envia sozinho; relógio atual; lista do dia com situação; logout conta pendências reais.
- `services/auth_service.dart`: guarda hash da senha da conta de setor (`verificarSenhaDoGestor`), limpo no logout.
- `services/sync_service.dart`: delega ao `RelogioService` para USUARIO_SETOR; salva cache da agenda.
- `screens/relogio_screen.dart`, `screens/porta_de_entrada.dart` (splash e login passam por ela), `services/relogio_service.dart`.
- `services/espelho_service.dart` + `screens/espelho_screen.dart` (APP-09); `screens/escala_screen.dart` (APP-10); `services/solicitacao_service.dart`, `screens/nova_solicitacao_screen.dart`, `screens/solicitacoes_screen.dart` (APP-11/12, anexo só imagem da galeria, até 5 MB).
- `utils/formato.dart`; `theme/app_theme.dart` (tema da `app-visual`).

## Erros já resolvidos (não repetir)
- Versão do banco 6 com migração `<7`; `CREATE TABLE marcacao` duplicado; selfie enviada a endpoint inexistente; três IPs diferentes no código. Tudo corrigido.
- Regex que também casava linha comentada: ancorar o padrão em `(?m)^[ \t]*...` antes de substituir em lote.
- Itens de fila precisam de dono (`usuarioId`), senão a marcação de um usuário podia subir na conta de outro.
- `use_build_context_synchronously` no logout: usar `if (!mounted) return;` após `await`.
- Em sequências de comandos git/shell, parar no primeiro erro (`&&`). `git checkout` e `git commit` falham na pasta conectada por não poderem apagar arquivos nem ter identidade; commits e checkouts são feitos pelo Hélio no PowerShell dele.

## Decisões e desvios do contrato
- Os cards dizem que selfie/anexo "sobe separado", mas a API não tem endpoint separado; no app a selfie vai em `POST /marcacoes` (campo `foto`). Documentado como desvio.
- Modo relógio sem senha por funcionário (a API não consegue verificar). Saída com senha do gestor por hash local.
- O app chama `GET /me/espelho?mes=`, que NÃO existe na API ainda; sem ele usa cache e avisa.

## Auditoria do pitch (feita contra os 3 repositórios no GitHub)
- Errado: "selfie enviada à parte"; numeração "WEB-01..11, APP-01..06" (API e web estão no WEB-12; no `main` do app só o APP-05 está mergeado); "tempo real" (relatórios são por período); "biometria e selfie" na demo (a API aceita DIGITAL ou FOTO conforme a política); "rosto" (biometria é a do aparelho).
- Dashboard do painel web ainda mostra texto placeholder ("próximas etapas (WEB 02 em diante)"). README do web ainda cita "WEB 01" e `com.mobdata.meuponto`; há pastas soltas `src/src` e `src/main/java` no repo web.
- Conferido e correto: stack, 5 camadas, isolamento por empresa (token com empresa/perfil/usuário), turno que vira a meia-noite, UUID de offline, log de fechamento FECHADO/REABERTO.

## Eventos recentes do ambiente
- Docker reinstalado: o banco voltou vazio (tabelas criadas pela API com `ddl-auto: update`). Criado `superadmin` direto no banco (bcrypt via pgcrypto) e rodado o `seed-pontocerto.ps1` para recadastrar tudo (empresa fictícia "Mercantil Nova Esperança Ltda", RH, gestor, setores Loja/Estoque/Administrativo/Vigilância, escalas, 6 funcionários, a conta do Hélio e o relógio da Loja). Coordenadas do setor: as que o Hélio informou ao script.
- IP do computador mudou para 192.168.1.109 (já em `api_config.dart`, sem commit).
- O primeiro `flutter run` falhou pedindo o NDK 28.2.13676358; a instalação foi orientada pelo SDK Manager do Android Studio. O Hélio ainda não confirmou que o app abriu e logou depois disso.
- Ainda não confirmado: se o `seed-pontocerto.ps1` chegou a rodar até "Pronto." e se o login de `maria.silva` funcionou no app.
