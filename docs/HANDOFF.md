# Passagem de contexto — PontoCerto (app Flutter)

Escrito em 18/12/2026 pelo Claude da conversa anterior (nuvem), para o Claude Code continuar de onde paramos. Leia este arquivo, `CLAUDE.md` e `docs/CONTEXTO_DA_SESSAO.md`.
Aviso de honestidade: o início da conversa foi resumido automaticamente antes de eu escrever isto. Os fatos antigos abaixo vêm desse resumo, não da conversa palavra por palavra. Onde há incerteza, está marcado.

## 1. Quem é o Hélio e como ajudar
- José Hélio da Silva Junior, estudante de Sistemas de Informação (UFRPE-UAST). Faz o app Flutter do PontoCerto num grupo de 3.
- Português, direto, prático. Iniciante em ambiente (Docker, Git, Android Studio): um passo por vez, comando pronto, explicando onde digitar.
- Quer saber o que foi TESTADO e o que só foi escrito. Nunca declarar "pronto" sem evidência.
- Quer arquivo completo quando a mudança é grande. Detesta resultado com "cara de IA" (gradiente, sombra, slogan, ícone em bolinha) e dados falsos tipo "Teste".
- Não mexe na API. Se o backend precisa mudar, redigir a mensagem para ele mandar ao grupo.
- Windows + PowerShell. Commits: vários `-m`, sem heredoc, sem acentos. `git add` sempre com caminhos explícitos.

## 2. Linha do tempo
- Antes de 23/11: o Hélio vinha fazendo o app tarefa por tarefa (APP-01 a APP-12, cards em `DocumentacaoProntaIA.md`). Verifiquei a APP-06, achei e corrigi bugs (versão do banco, tabela duplicada, selfie em endpoint inexistente, três IPs) e implementei APP-07 a APP-12 na branch `app-07-a-12` (commit 8b174b7). Ele rodou o app no celular: "funcionou".
- Ele abandonou outro projeto (padrões de projeto/lanchonete): "é só entregar". Entrega do app: branch, commit, descrição de PR, mensagem de 4 itens para o grupo da API.
- 23/11: auditoria do pitch (slides PDF e roteiro .md) contra os 3 repositórios. Arquivo `auditoria-pitch-ponto-certo.md` entregue.
- 25/11: README completo do app (arquivo entregue; pode não ter sido colocado no repositório) e redesign. A 1ª versão ficou "genérica de IA"; ele reclamou; refiz sóbria (tema liso, relógio grande, lista do dia, navegação em linhas). Branch `app-visual`, commit 8d811fa, já no GitHub.
- 27/11: o Hélio reinstalou o Docker; o banco ficou vazio. Subi a API (tabelas criadas pelo `ddl-auto`), criei o `superadmin` (senha de dev, local), e escrevi o `seed-pontocerto.ps1` (dados realistas). O arquivo não estava no computador dele; eu o gravei em `Claude outputs/`. IP do PC mudou para 192.168.1.109. O build falhou por falta do NDK 28.2.13676358; guiei a instalação. Último estado conhecido: o login de `maria.silva` deu 401 porque o seed ainda não tinha rodado; depois ele passou as coordenadas do setor para o script.
- 28/11 a 17/12: não sei o que aconteceu. Perguntar ao Hélio se o seed rodou, se o app abriu e logou, e o que mais mudou.
- 18/12: pediu para migrar tudo para o Claude Code. Criei `CLAUDE.md` e os arquivos em `docs/`.

## 3. Estado atual
Confirmado (evidência na conversa):
- `flutter analyze` 0 erros e `flutter test` com 3 testes passando (na `app-07-a-12`, antes do redesign).
- App da `app-07-a-12` rodou no celular (Hélio disse que funcionou).
- Branches `app-07-a-12` e `app-visual` existem no GitHub (`app-visual` = 8d811fa).
- Login do `superadmin` na API local retornou 200 com token.
Não confirmado:
- O redesign (`app-visual`) NUNCA foi compilado nem rodado: nem eu nem o Hélio vimos as telas. Pode ter erro de compilação (`CardThemeData`/`DialogThemeData` exigem Flutter recente) ou de layout. Rodar `flutter analyze` primeiro.
- Se o `seed-pontocerto.ps1` terminou com "Pronto." e se o login no app funciona.
- Modo relógio de setor e selfie nunca foram testados no aparelho.
- Fila offline: testada por leitura de código, não em campo.
Mudanças locais sem commit: `lib/services/api_config.dart` (IP). Não commitar.

## 4. Plano
Fase A — validar o que existe (primeiro, antes de escrever código novo)
1. `flutter analyze` e `flutter test` na `app-visual`; corrigir o que aparecer.
2. Confirmar o banco: `select usuario, perfil from tb_usuario;` deve listar ~10 usuários. Se só houver `superadmin`, rodar o seed (pede senha do superadmin, latitude, longitude, nome e usuário).
3. `flutter run` no celular; logar com `maria.silva` (senha de dev do seed); olhar as telas novas e anotar o que ficou estranho.
4. Roteiro de teste no aparelho: bater entrada; ver a lista do dia; desligar a internet, bater ponto (offline), religar e ver a fila subir; testar o setor Vigilância (exige selfie, bloqueia fora do perímetro); entrar com `relogio.loja` e testar o modo relógio; abrir Histórico, Minha escala e Meus pedidos; criar um pedido com anexo.
Fase B — entregar o código
5. Ordem dos merges (as branches são empilhadas): `app-06` → `app-07-a-12` → `app-visual`. Verificar o estado de `app-04` e `app-06` no GitHub antes. Abrir PRs no modelo da APP-02 (ver `CLAUDE.md`).
6. Colocar o `README.md` novo (se ainda não foi) e avisar o grupo.
7. Enviar ao grupo da API a mensagem com as 4 lacunas (espelho do funcionário, motivo de pendência, senha por funcionário no totem, token longo do relógio).
Fase C — apresentação
8. Corrigir roteiro e slides conforme a auditoria (selfie dentro do POST, numeração só após merges, "tempo real" vs relatórios por período, "biometria ou selfie", Dashboard web placeholder). Pedir ao Wictor limpar o repo web (README e `src/src`).
9. Gravar a demo a partir da branch já mergeada. O roteiro lista as tarefas de entrega: gravar vídeo, editar, enviar no grupo da disciplina, anexar no Kanban, publicar no LinkedIn marcando o professor. Só o grupo faz isso. Prazo da entrega: DESCONHECIDO, perguntar.
Fase D — polimento (se sobrar tempo)
10. Ícone do launcher (precisa de imagem; `flutter_launcher_icons`). Prints no README. Limpar avisos antigos do analyze. Mais testes unitários (fila, migração do banco).

## 5. Decisões abertas (perguntar ao Hélio)
- Manter ou remover os trailers `Co-Authored-By` nos commits.
- Prazo de entrega e do pitch.
- Se quer ícone próprio e qual.
- Se o redesign agrada ou o que ajustar.

## 6. Armadilhas conhecidas
- `kApiBaseUrl` é const: trocar IP exige restart completo.
- A pasta conectada ao Claude da nuvem não deixa apagar arquivos; `git checkout/commit` por lá falham. No Claude Code local isso não deve ocorrer.
- Finais de linha: a maioria CRLF; `main.dart` e `AndroidManifest.xml` LF. Edição em lote deve preservar o original.
- Não imprimir nem commitar senhas. As senhas de dev estão no seed (fora do git).
- Rodar o seed duas vezes no mesmo banco dá "Usuário já cadastrado".
- A API local é `http://localhost:8080`; o celular usa o IP do PC na mesma rede Wi-Fi e o Windows pode bloquear a porta 8080 (firewall).

## 7. Texto de retomada (colar na primeira mensagem do Claude Code)
> Leia `CLAUDE.md`, `docs/CONTEXTO_DA_SESSAO.md` e `docs/HANDOFF.md`. Continue o projeto PontoCerto de onde parou, na Fase A do plano. Comece rodando `flutter analyze` na branch atual e me diga o resultado. Fale em português, passo a passo, e diga sempre o que foi testado e o que não foi.
