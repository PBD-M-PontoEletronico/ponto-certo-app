import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/sync_service.dart';
import '../services/database_helper.dart';
import '../services/localizacao_service.dart';
import '../utils/uuid.dart';
import 'login_screen.dart';
import '../theme/app_theme.dart';
import '../widgets/offline_banner.dart';
import '../services/biometria_service.dart';
import '../services/selfie_service.dart';
import '../services/marcacao_service.dart';
import 'dart:async' show StreamSubscription, unawaited;
import '../services/conectivity_service.dart';
import '../widgets/fila_envio_card.dart';
import '../services/solicitacao_service.dart';
import 'espelho_screen.dart';
import 'escala_screen.dart';
import 'solicitacoes_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Sequência fixa de marcações do dia (card A03).
  static const List<String> _sequenciaTipos = [
    'ENTRADA',
    'SAIDA_INTERVALO',
    'RETORNO_INTERVALO',
    'SAIDA',
  ];

  static const Map<String, String> _rotulos = {
    'ENTRADA': 'Entrada',
    'SAIDA_INTERVALO': 'Saída (intervalo)',
    'RETORNO_INTERVALO': 'Retorno (intervalo)',
    'SAIDA': 'Saída',
  };

  final AuthService _authService = AuthService();
  final SyncService _syncService = SyncService();
  final DatabaseHelper _dbHelper = DatabaseHelper();
  final LocalizacaoService _localizacaoService = LocalizacaoService();
  final BiometriaService _biometriaService = BiometriaService();
  final SelfieService _selfieService = SelfieService();
  final MarcacaoService _marcacaoService = MarcacaoService();
  List<Map<String, dynamic>> _escalas = [];
  List<Map<String, dynamic>> _turnos = [];
  List<Map<String, dynamic>> _marcacoesHoje = [];

  String? _nome;
  List<String> _setoresNomes = [];
  DateTime? _ultimaSincronizacao;
  bool _sincronizando = false;
  bool _batendoPonto = false;

  // Desvio do relógio (APP 04). null = nunca conferiu com o servidor.
  int? _desvioMs;
  // Acima disso o app avisa. O card não define o número: combinar com o grupo.
  static const int _limiteDesvioMs = 5 * 60 * 1000; // 5 min

  StreamSubscription<bool>? _conectividadeSub;

  @override
  void initState() {
    super.initState();
    _carregarDadosLocais();
    // APP 07: ao abrir e sempre que a rede volta, a fila sobe sozinha.
    unawaited(_marcacaoService.enviarPendentes());
    unawaited(SolicitacaoService().enviarPendentes());
    _conectividadeSub =
        ConnectivityService().onConnectivityChanged().listen((online) {
      if (online) {
        unawaited(_marcacaoService.enviarPendentes());
        unawaited(SolicitacaoService().enviarPendentes());
      }
    });
    MarcacaoService.mudancas.addListener(_carregarDadosLocais);
  }

  @override
  void dispose() {
    _conectividadeSub?.cancel();
    MarcacaoService.mudancas.removeListener(_carregarDadosLocais);
    super.dispose();
  }

  Future<void> _carregarDadosLocais() async {
    final nome = await _authService.getNome();
    final setores = await _dbHelper.getSetores();
    final escalas = await _dbHelper.getEscalas();
    final turnos = await _dbHelper.getTurnos();
    final marcacoesHoje = await _dbHelper.getMarcacoesHoje();
    final ultimaSync = await _dbHelper.getUltimaSincronizacao();
    final desvio = await _dbHelper.getDesvioRelogioMs();

    if (mounted) {
      setState(() {
        _nome = nome;
        _setoresNomes = setores.map((s) => s['nome'] as String).toList();
        _escalas = escalas;
        _turnos = turnos;
        _marcacoesHoje = marcacoesHoje;
        _ultimaSincronizacao = ultimaSync;
        _desvioMs = desvio;
      });
    }
  }

  Future<void> _atualizarAgora() async {
    setState(() => _sincronizando = true);

    final sucesso = await _syncService.sincronizar();

    if (!mounted) return;

    setState(() => _sincronizando = false);

    if (sucesso) {
      await _carregarDadosLocais();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Dados atualizados com sucesso.')),
        );
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Não foi possível atualizar. Verifique sua conexão.'),
          ),
        );
      }
    }
  }

  String? get _proximoTipo {
    if (_marcacoesHoje.length >= _sequenciaTipos.length) return null;
    return _sequenciaTipos[_marcacoesHoje.length];
  }

  String _formatarDistancia(double metros) => metros >= 1000
      ? '${(metros / 1000).toStringAsFixed(1)} km'
      : '${metros.round()} m';

  Future<void> _baterPonto() async {
    final tipo = _proximoTipo;
    if (tipo == null) return;

    // Instante do toque: é ESTE horário que é mostrado e gravado.
    final agora = DateTime.now();
    final desvio = _desvioMs;
    final avisoRelogio = _textoAvisoRelogio(desvio);

    // --- Perímetro (APP 05). A política veio do servidor; o app só
    // aplica. Quem decide de verdade é o servidor, que recalcula. ---
    final politica = await _dbHelper.getPoliticaSetor();
    final setores = await _dbHelper.getSetores();
    Map<String, dynamic>? setor;
    if (politica != null) {
      for (final s in setores) {
        if (s['id'] == politica['setorId']) setor = s;
      }
    }
    final ignorarLocalizacao =
        politica != null && politica['ignorarLocalizacao'] == 1;
    final setorLat = (setor?['latitude'] as num?)?.toDouble();
    final setorLng = (setor?['longitude'] as num?)?.toDouble();
    final precisaGps = politica != null &&
        !ignorarLocalizacao &&
        setorLat != null &&
        setorLng != null;
    final raio = politica != null ? politica['raioMetros'] as int : 0;
    final bloqueiaFora =
        politica != null && politica['politicaForaPerimetro'] == 'BLOQUEAR';

    double? lat;
    double? lng;
    double? distanciaCalc;
    String? problemaCalc;
    var acaoCalc = AcaoConfiguracao.nenhuma;

    if (precisaGps) {
      setState(() => _batendoPonto = true);
      final r = await _localizacaoService.capturar();
      if (!mounted) return;
      setState(() => _batendoPonto = false);
      lat = r.latitude;
      lng = r.longitude;
      problemaCalc = r.problema;
      acaoCalc = r.acao;
      if (lat != null && lng != null) {
        distanciaCalc = LocalizacaoService.distanciaMetros(
            setorLat, setorLng, lat, lng);
      }
    }

    // Cópias final: seguras para usar dentro dos diálogos.
    final double? distancia = distanciaCalc;
    final String? problemaGps = problemaCalc;
    final AcaoConfiguracao acaoConfig = acaoCalc;
    final bool foraDoPerimetro = distancia != null && distancia > raio;

    if (foraDoPerimetro && bloqueiaFora) {
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Fora do perímetro'),
          content: Text(
            'Você está a ${_formatarDistancia(distancia)} do setor '
                '(limite: $raio m). Este setor não aceita marcação fora do '
                'perímetro. Vá até o local e tente de novo.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Entendi'),
            ),
          ],
        ),
      );
      return;
    }

    if (!mounted) return;

    // Evita bater duas vezes seguidas por engano — exige confirmação.
    final confirmou = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmar marcação'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Registrar "${_rotulos[tipo]}"?'),
            const SizedBox(height: 8),
            Text(
              'Hora que será registrada: ${_formatarHorarioCompleto(agora)}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            if (distancia != null) ...[
              const SizedBox(height: 8),
              Text('Distância até o setor: ${_formatarDistancia(distancia)} '
                  '(limite: $raio m)'),
              Text(
                foraDoPerimetro
                    ? 'Fora do perímetro: a marcação será registrada e '
                    'ficará pendente de análise.'
                    : 'Dentro do perímetro ✓',
                style: TextStyle(
                  fontSize: 12,
                  color: foraDoPerimetro
                      ? Colors.orange.shade800
                      : Colors.green.shade700,
                ),
              ),
            ],
            if (problemaGps != null) ...[
              const SizedBox(height: 8),
              Text(problemaGps, style: const TextStyle(fontSize: 12)),
              const Text(
                'A marcação será registrada sem posição e pode ir para análise.',
                style: TextStyle(fontSize: 12),
              ),
            ],
            if (avisoRelogio != null) ...[
              const SizedBox(height: 8),
              Text(avisoRelogio, style: const TextStyle(fontSize: 12)),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          if (acaoConfig != AcaoConfiguracao.nenhuma)
            TextButton(
              onPressed: () =>
                  _localizacaoService.abrirConfiguracoes(acaoConfig),
              child: const Text('Configurações'),
            ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );

    if (confirmou != true) return;

    setState(() => _batendoPonto = true);

    // --- Biometria (APP 06): desbloqueia antes de registrar. Cancelamento
    // explícito do usuário impede o registro; indisponibilidade de
    // biometria no aparelho NÃO pode travar a marcação. ---
    final resultadoBio = await _biometriaService.autenticar();
    if (resultadoBio == ResultadoBiometria.cancelado) {
      if (mounted) {
        setState(() => _batendoPonto = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Confirmação cancelada. A marcação não foi registrada.')),
        );
      }
      return;
    }

    // --- Selfie (APP 06): só quando a política do setor exige. ---
    String? selfiePath;
    final exigirSelfie = politica != null && politica['exigirSelfie'] == 1;
    if (exigirSelfie) {
      final resultadoSelfie = await _selfieService.capturarEComprimir();
      if (resultadoSelfie.resultado != ResultadoSelfie.capturada) {
        if (mounted) {
          setState(() => _batendoPonto = false);
          final msg = resultadoSelfie.mensagem ??
              'Selfie não registrada. A marcação não foi registrada.';
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
        }
        return;
      }
      selfiePath = resultadoSelfie.caminho;
    }

    // Grava no banco local ANTES de qualquer envio.
    // "offline" = o toque aconteceu sem conexao (vai junto no envio).
    final estavaOnline = await ConnectivityService().isOnline();
    final idFuncionario =
        (await _dbHelper.getFuncionario())?['id'] as String?;
    final marcacao = {
      'id': gerarUuidV4(),
      'tipo': tipo,
      'dataHora': agora.toIso8601String(),
      'horaAparelhoEpochMs': agora.millisecondsSinceEpoch,
      'desvioRelogioMs': desvio,
      'latitude': lat,
      'longitude': lng,
      'setorId': politica?['setorId'],
      'metodoConfirmacao': exigirSelfie ? 'FOTO' : 'DIGITAL',
      'digitalConfirmada': resultadoBio == ResultadoBiometria.autorizado ? 1 : 0,
      'selfiePath': selfiePath,
      'offline': estavaOnline ? 0 : 1,
      // Dono da marcacao: evita que ela suba na conta de outra pessoa se o
      // aparelho trocar de usuario antes do envio.
      'usuarioId': (idFuncionario == null || idFuncionario.isEmpty)
          ? null
          : idFuncionario,
    };

    await _dbHelper.inserirMarcacao(marcacao);
    await _carregarDadosLocais();

    if (mounted) {
      setState(() => _batendoPonto = false);
      final horario =
          '${agora.hour.toString().padLeft(2, '0')}:${agora.minute.toString().padLeft(2, '0')}';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${_rotulos[tipo]} registrada às $horario.')),
      );
    }

    // Dispara o envio sem travar a tela — offline-first: se falhar agora,
    // tenta de novo na próxima sincronização.
    unawaited(_marcacaoService.enviarPendentes());
  }

  String _formatarHorarioCompleto(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:'
          '${d.minute.toString().padLeft(2, '0')}:'
          '${d.second.toString().padLeft(2, '0')}';

  /// null = relógio em hora, nada a avisar.
  String? _textoAvisoRelogio(int? desvio) {
    if (desvio == null) {
      return 'Desvio do relógio desconhecido: o app ainda não conferiu a '
          'hora com o servidor. A marcação será registrada e pode ir para análise.';
    }
    if (desvio.abs() > _limiteDesvioMs) {
      final min = (desvio.abs() / 60000).round();
      final sentido = desvio > 0 ? 'adiantado' : 'atrasado';
      return 'O relógio do aparelho está ~$min min $sentido em relação ao '
          'servidor. A marcação será registrada e vai para análise.';
    }
    return null;
  }

  Widget _buildAvisoRelogio() {
    final aviso = _textoAvisoRelogio(_desvioMs);
    if (aviso == null) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.alerta),
      ),
      child: Text(
        aviso,
        style: const TextStyle(fontSize: 13, color: AppTheme.texto),
      ),
    );
  }

  /// Situacao da marcacao para o funcionario (APP 07): offline, enviada,
  /// o que o servidor decidiu, ou falha. Devolve texto e cor.
  (String, Color) _situacaoCurta(Map<String, dynamic> m) {
    final offline = (m['offline'] as int? ?? 0) == 1;
    final extra = offline ? ' · batida offline' : '';
    if ((m['enviada'] as int? ?? 0) == 1) {
      switch (m['statusServidor'] as String?) {
        case 'VALIDA':
          return ('Válida$extra', AppTheme.sucesso);
        case 'PENDENTE_ANALISE':
          return ('Pendente de análise$extra', AppTheme.alerta);
        case 'RECUSADA':
          final motivo = m['motivoRecusa'] as String?;
          return (
            motivo == null || motivo.isEmpty
                ? 'Recusada'
                : 'Recusada: $motivo',
            AppTheme.erro,
          );
        default:
          return ('Enviada$extra', AppTheme.textoSuave);
      }
    }
    if ((m['falhaDefinitiva'] as int? ?? 0) == 1) {
      return ('Falha no envio', AppTheme.erro);
    }
    return ('Aguardando envio$extra', AppTheme.alerta);
  }

  void _abrir(Widget tela) {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => tela))
        .then((_) => _carregarDadosLocais());
  }

  String _formatarHorario(String dataHoraIso) {
    final data = DateTime.tryParse(dataHoraIso);
    if (data == null) return '--:--';
    return '${data.hour.toString().padLeft(2, '0')}:${data.minute.toString().padLeft(2, '0')}';
  }

  Widget _linhaMarcacao(Map<String, dynamic> m) {
    final tipo = m['tipo'] as String;
    final (situacao, cor) = _situacaoCurta(m);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 64,
            child: Text(
              _formatarHorario(m['dataHora'] as String),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppTheme.texto,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _rotulos[tipo] ?? tipo,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.texto,
                  ),
                ),
                const SizedBox(height: 2),
                Text(situacao, style: TextStyle(fontSize: 13, color: cor)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSecaoPonto() {
    final proximo = _proximoTipo;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildAvisoRelogio(),
        if (proximo != null)
          ElevatedButton.icon(
            onPressed: _batendoPonto ? null : _baterPonto,
            icon: _batendoPonto
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.fingerprint),
            label: Text(
              _batendoPonto ? 'Registrando...' : 'Bater ${_rotulos[proximo]}',
            ),
          )
        else
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Text(
              'Marcações do dia concluídas',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: AppTheme.textoSuave,
              ),
            ),
          ),
        const SizedBox(height: 24),
        const Text(
          'Hoje',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppTheme.textoSuave,
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: _marcacoesHoje.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Nenhuma marcação hoje ainda',
                    style: TextStyle(color: AppTheme.textoSuave),
                  ),
                )
              : Column(
                  children: [
                    for (var i = 0; i < _marcacoesHoje.length; i++) ...[
                      if (i > 0) const Divider(),
                      _linhaMarcacao(_marcacoesHoje[i]),
                    ],
                  ],
                ),
        ),
      ],
    );
  }

  String _formatarModelo(String modelo) {
    switch (modelo) {
      case 'JORNADA_24X72':
        return '24x72';
      case 'JORNADA_12X36':
        return '12x36';
      case 'TURNO_DIURNO':
        return 'Turno diurno';
      case 'COMERCIAL_5X2':
        return 'Comercial 5x2';
      default:
        return modelo;
    }
  }

  List<Widget> _buildEscalasWidgets() {
    if (_escalas.isEmpty) {
      return [
        const Text(
          'Sem escala cadastrada',
          style: TextStyle(color: AppTheme.textoSuave, fontSize: 14),
        ),
      ];
    }

    return _escalas.map((escala) {
      final turnosDaEscala =
      _turnos.where((t) => t['escalaId'] == escala['id']).toList();
      final turnosTexto = turnosDaEscala
          .map((t) => '${t['horaInicio']}–${t['horaFim']}')
          .join(', ');

      final nome = (escala['nome'] as String?)?.isNotEmpty == true
          ? escala['nome']
          : 'Escala';
      final modelo = _formatarModelo(escala['modelo'] as String? ?? '');

      return Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Text(
          '$nome ($modelo)${turnosTexto.isNotEmpty ? " — $turnosTexto" : ""}',
          style: const TextStyle(color: AppTheme.textoSuave, fontSize: 14),
        ),
      );
    }).toList();
  }

  String _formatarDataHora(DateTime data) {
    final dia = data.day.toString().padLeft(2, '0');
    final mes = data.month.toString().padLeft(2, '0');
    final hora = data.hour.toString().padLeft(2, '0');
    final minuto = data.minute.toString().padLeft(2, '0');
    return '$dia/$mes às $hora:$minuto';
  }

  Future<void> _confirmarLogout() async {
    // APP 07: conta de verdade o que ainda nao subiu.
    final int marcacoesPendentes = await _dbHelper.contarNaoEnviadas();
    if (!mounted) return;

    final temPendencias = marcacoesPendentes > 0;
    final mensagem = temPendencias
        ? 'Você tem $marcacoesPendentes marcação(ões) que ainda não foram '
        'enviadas ao servidor. Elas serão enviadas assim que você logar '
        'novamente com internet. Deseja mesmo sair?'
        : 'Tem certeza que deseja sair da sua conta?';

    final confirmou = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sair'),
        content: Text(mensagem),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Sair'),
          ),
        ],
      ),
    );

    if (confirmou == true) {
      // Apaga o cache local (funcionário, setor, escala, política).
      // As marcações batidas (`marcacao`) NÃO são apagadas aqui —
      // ver comentário em database_helper.dart.
      await _dbHelper.limparTudo();
      await _authService.logout();

      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
              (route) => false,
        );
      }
    }
  }

  String _dataExtensa() {
    const dias = [
      'segunda-feira', 'terça-feira', 'quarta-feira', 'quinta-feira',
      'sexta-feira', 'sábado', 'domingo',
    ];
    const meses = [
      'janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho', 'julho',
      'agosto', 'setembro', 'outubro', 'novembro', 'dezembro',
    ];
    final agora = DateTime.now();
    return '${dias[agora.weekday - 1]}, ${agora.day} de ${meses[agora.month - 1]}';
  }

  Widget _itemNavegacao(String rotulo, Widget tela) {
    return InkWell(
      onTap: () => _abrir(tela),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          children: [
            Expanded(
              child: Text(
                rotulo,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.texto,
                ),
              ),
            ),
            const Icon(Icons.chevron_right, color: AppTheme.textoSuave),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PontoCerto'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _confirmarLogout,
            tooltip: 'Sair',
          ),
        ],
      ),
      body: Column(
        children: [
          const OfflineBanner(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        _nome != null ? 'Olá, $_nome' : 'Olá',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.texto,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _setoresNomes.isEmpty
                            ? 'Sem setor alocado'
                            : (_setoresNomes.length == 1
                                ? 'Setor: ${_setoresNomes.first}'
                                : 'Setores: ${_setoresNomes.join(', ')}'),
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppTheme.textoSuave,
                        ),
                      ),
                      ..._buildEscalasWidgets(),
                      const SizedBox(height: 28),
                      _RelogioAgora(data: _dataExtensa),
                      const SizedBox(height: 28),
                      _buildSecaoPonto(),
                      const SizedBox(height: 16),
                      const FilaEnvioCard(),
                      const SizedBox(height: 24),
                      Card(
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: [
                            _itemNavegacao('Histórico', const EspelhoScreen()),
                            const Divider(),
                            _itemNavegacao(
                                'Minha escala', const EscalaScreen()),
                            const Divider(),
                            _itemNavegacao(
                                'Meus pedidos', const SolicitacoesScreen()),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        _ultimaSincronizacao != null
                            ? 'Última atualização: ${_formatarDataHora(_ultimaSincronizacao!)}'
                            : 'Nunca sincronizado',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textoSuave,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: _sincronizando ? null : _atualizarAgora,
                        icon: _sincronizando
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.refresh, size: 18),
                        label: Text(
                          _sincronizando ? 'Atualizando...' : 'Atualizar agora',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Hora atual do aparelho, atualizada a cada segundo. E a mesma hora que
/// sera gravada na marcacao, entao o funcionario ve o que vai ser registrado.
class _RelogioAgora extends StatelessWidget {
  final String Function() data;
  const _RelogioAgora({required this.data});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DateTime>(
      stream: Stream.periodic(const Duration(seconds: 1), (_) => DateTime.now()),
      initialData: DateTime.now(),
      builder: (context, snap) {
        final t = snap.data!;
        final hh = t.hour.toString().padLeft(2, '0');
        final mm = t.minute.toString().padLeft(2, '0');
        final ss = t.second.toString().padLeft(2, '0');
        return Column(
          children: [
            Text(
              '$hh:$mm:$ss',
              style: const TextStyle(
                fontSize: 52,
                fontWeight: FontWeight.w700,
                color: AppTheme.texto,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              data(),
              style: const TextStyle(fontSize: 14, color: AppTheme.textoSuave),
            ),
          ],
        );
      },
    );
  }
}
