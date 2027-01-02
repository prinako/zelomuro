// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get appName => 'Zelomuro';

  @override
  String get appFullTitle => 'Zelomuro – Privacy Guardian';

  @override
  String get appTagline => 'Seus dados. Suas regras.';

  @override
  String get onDeviceBadge => '100% Local · Sem Nuvem';

  @override
  String get navDashboard => 'Início';

  @override
  String get navApps => 'Apps';

  @override
  String get navFirewall => 'Firewall';

  @override
  String get navActivity => 'Atividade';

  @override
  String get navSettings => 'Ajustes';

  @override
  String get simulatedBannerTitle => 'Prévia simulada';

  @override
  String get simulatedBannerBody =>
      'Estes números e eventos são dados sintéticos de protótipo. O monitoramento real de rede chega no marco 2.';

  @override
  String get simulatedTag => 'Simulado';

  @override
  String get unavailableTag => 'Indisponível';

  @override
  String get comingInMilestone2 => 'Previsto para o marco 2';

  @override
  String get statusObserved => 'Observado';

  @override
  String get statusInferredRisk => 'Risco inferido';

  @override
  String get statusOsLimit => 'Limite do SO';

  @override
  String get statusBlocked => 'Bloqueado';

  @override
  String get statusGap => 'Lacuna de monitoramento';

  @override
  String get actionRetry => 'Tentar novamente';

  @override
  String get actionSkip => 'Pular';

  @override
  String get actionNext => 'Próximo';

  @override
  String get actionGetStarted => 'Abrir o Zelomuro';

  @override
  String get actionDone => 'Concluir';

  @override
  String get actionCancel => 'Cancelar';

  @override
  String get actionClearSearch => 'Limpar busca';

  @override
  String get actionInspectApp => 'Inspecionar app';

  @override
  String get actionReviewRules => 'Revisar regras';

  @override
  String get actionOpenAndroidSettings => 'Abrir Ajustes do Android';

  @override
  String get actionOpenPrivacySettings => 'Abrir configurações de privacidade';

  @override
  String get actionRefresh => 'Atualizar';

  @override
  String get onboardingTitle1 => 'Veja o que os apps podem acessar';

  @override
  String get onboardingBody1 =>
      'O Zelomuro analisa os apps visíveis neste perfil e mostra permissões solicitadas e concedidas para câmera, microfone, contatos, fotos e localização.';

  @override
  String get onboardingTitle2 => 'Tudo permanece neste dispositivo';

  @override
  String get onboardingBody2 =>
      'Sem conta, sem nuvem, sem telemetria e sem DNS de terceiros. Quando ativado, o Android VpnService local filtra o tráfego somente neste dispositivo. Políticas e histórico opcional ficam em cofre criptografado local; o registro opcional de fluxos fica apenas na memória.';

  @override
  String get onboardingTitle3 => 'Transparência sobre limites';

  @override
  String get onboardingBody3 =>
      'Uma permissão concedida não prova uso. Apps permitidos ainda podem enviar dados, e bloquear uma conexão não desfaz envios anteriores.';

  @override
  String onboardingStepSemantics(int current, int total) {
    return 'Etapa $current de $total';
  }

  @override
  String get dashboardProtectionTitle => 'Proteção indisponível';

  @override
  String get dashboardProtectionSubtitle =>
      'O firewall local ainda não foi implementado';

  @override
  String get dashboardProtectionBody =>
      'Nenhum tráfego está sendo interceptado ou bloqueado. O firewall via Android VpnService está planejado para o marco 2. O Zelomuro nunca exibe proteção ativa quando o túnel não está disponível.';

  @override
  String get dashboardEnableProtection => 'Ativar proteção';

  @override
  String get dashboardProtectionUnavailableNote =>
      'Indisponível no marco 1 (apenas inventário).';

  @override
  String get dashboardMetricMonitored => 'Apps monitorados';

  @override
  String get dashboardMetricMonitoredReal => 'Contagem real do inventário';

  @override
  String get dashboardMetricMonitoredLoading => 'Carregando…';

  @override
  String get dashboardMetricMonitoredError => 'Indisponível';

  @override
  String dashboardMetricMonitoredSubtitle(int systemCount) {
    return '$systemCount do sistema visíveis';
  }

  @override
  String get dashboardMetricBlocked => 'Bloqueios (24h)';

  @override
  String get dashboardMetricTrackers => 'Rastreadores';

  @override
  String get dashboardMetricTraffic => 'Tráfego (24h)';

  @override
  String get dashboardTrafficTitle => 'Tráfego de rede (simulado)';

  @override
  String dashboardTrafficCaption(
    String hour,
    String down,
    String up,
    int blocked,
  ) {
    return '$hour · $down ↓ · $up ↑ · $blocked bloqueados';
  }

  @override
  String get dashboardRange1h => '1H';

  @override
  String get dashboardRange6h => '6H';

  @override
  String get dashboardRange24h => '24H';

  @override
  String get dashboardTapBarHint => 'Toque em uma barra para inspecionar';

  @override
  String get dashboardNow => 'Agora';

  @override
  String get dashboardAttentionTitle => 'Requer atenção (simulado)';

  @override
  String get dashboardRecentEventsTitle => 'Eventos recentes (simulado)';

  @override
  String get appsTitle => 'Apps';

  @override
  String get appsSearchHint => 'Buscar por nome ou pacote';

  @override
  String get appsShowSystem => 'Mostrar apps do sistema';

  @override
  String get appsSortLabel => 'Ordenar';

  @override
  String get appsSortName => 'Nome (A–Z)';

  @override
  String get appsSortGrants => 'Mais permissões sensíveis';

  @override
  String get appsSummaryTitle => 'Permissões sensíveis concedidas';

  @override
  String appsCoverageNotice(int count) {
    return 'Exibindo $count apps visíveis para o Zelomuro. As regras de visibilidade do Android podem ocultar outros apps neste perfil.';
  }

  @override
  String get appsGrantDoesNotProveUse =>
      'Uma permissão concedida não prova que o app a utiliza. O Android não permite que apps leiam o histórico de câmera ou microfone de outros apps — confira o Painel de privacidade.';

  @override
  String get appsLoading => 'Lendo apps instalados do Android…';

  @override
  String get appsEmpty => 'Nenhum app corresponde ao filtro atual.';

  @override
  String get appsErrorTitle => 'Não foi possível carregar o inventário';

  @override
  String get appsErrorBody =>
      'O Android não retornou os dados dos pacotes. Verifique se o app está rodando no Android e tente novamente.';

  @override
  String get appsSystemBadge => 'Sistema';

  @override
  String get appsNoSensitiveGrants => 'Nenhuma permissão revisada concedida';

  @override
  String appsGrantsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count concedidas',
      one: '1 concedida',
      zero: '0 concedidas',
    );
    return '$_temp0';
  }

  @override
  String get appsRefreshOnReturnNote =>
      'O inventário é atualizado automaticamente ao voltar dos Ajustes do Android.';

  @override
  String get appDetailTitle => 'Detalhes do app';

  @override
  String get appDetailPackage => 'Pacote';

  @override
  String get appDetailVersion => 'Versão';

  @override
  String get appDetailTargetSdk => 'SDK alvo';

  @override
  String get appDetailInstalled => 'Instalado em';

  @override
  String get appDetailUpdated => 'Atualizado em';

  @override
  String get appDetailTypeUser => 'App do usuário';

  @override
  String get appDetailTypeSystem => 'App do sistema';

  @override
  String get appDetailPermissionsTitle => 'Permissões revisadas';

  @override
  String get appDetailPermissionsNote =>
      'O Zelomuro não pode revogar permissões diretamente. Abra os Ajustes do Android para alterá-las; a lista atualiza ao voltar.';

  @override
  String get appDetailPrivacyDashboardGuidance =>
      'O Android não oferece um atalho público para apps abrirem o Painel de privacidade diretamente. Abra as configurações de privacidade e acesse Configurações › Segurança e privacidade › Privacidade › Painel de privacidade.';

  @override
  String get appDetailNotFound =>
      'Este app não está mais instalado ou visível neste perfil.';

  @override
  String get appDetailSettingsUnavailable =>
      'O Android não conseguiu abrir essa tela de ajustes neste dispositivo.';

  @override
  String get appDetailVersionUnknown => 'Desconhecida';

  @override
  String get appDetailBackgroundLocation =>
      'Inclui acesso à localização em segundo plano';

  @override
  String get appDetailLegacyStorage =>
      'Concedida pela permissão legada de armazenamento';

  @override
  String get permCamera => 'Câmera';

  @override
  String get permMicrophone => 'Microfone';

  @override
  String get permContacts => 'Contatos';

  @override
  String get permPhotos => 'Fotos e vídeos';

  @override
  String get permLocation => 'Localização';

  @override
  String get permStateAllowed => 'Permitida';

  @override
  String get permStateAllowedPrecise => 'Permitida (precisa)';

  @override
  String get permStateLimited => 'Limitada';

  @override
  String get permStateLimitedPhotos => 'Limitada (fotos selecionadas)';

  @override
  String get permStateLimitedLocation => 'Limitada (aproximada)';

  @override
  String get permStateNotAllowed => 'Não permitida agora';

  @override
  String get permStateNotAllowedDetail =>
      'Solicitada, negada no momento ou configurada para perguntar sempre';

  @override
  String get permStateNotRequested => 'Não solicitada';

  @override
  String get permStateUnknown => 'Desconhecida';

  @override
  String get permStateUnknownDetail =>
      'Não foi possível determinar o estado pelo PackageManager';

  @override
  String get firewallTitle => 'Firewall';

  @override
  String get firewallUnavailableTitle => 'Firewall local indisponível';

  @override
  String get firewallUnavailableBody =>
      'A filtragem por app com Android VpnService chega no marco 2. Nenhum túnel VPN é criado e nenhum tráfego é bloqueado nesta versão.';

  @override
  String get firewallDisclosureTitle => 'Limites importantes';

  @override
  String get firewallDisclosureBody =>
      'Mesmo quando o firewall estiver disponível, apps permitidos ainda podem enviar dados aos seus destinos. Bloquear uma conexão não desfaz envios anteriores.';

  @override
  String get firewallSampleRulesTitle =>
      'Políticas por app planejadas (simulado)';

  @override
  String get firewallWifiLabel => 'Wi-Fi';

  @override
  String get firewallMobileLabel => 'Móvel';

  @override
  String get firewallRuleHint => 'Controles desabilitados até o marco 2.';

  @override
  String get activityTitle => 'Atividade';

  @override
  String get activityUnavailableNote =>
      'O registro real de rede e o histórico persistente ainda não existem. Os itens abaixo são exemplos sintéticos que mostram como eventos observados, riscos inferidos e lacunas serão separados.';

  @override
  String get activityFilterAll => 'Tudo';

  @override
  String get activityFilterObserved => 'Observado';

  @override
  String get activityFilterInferred => 'Inferido';

  @override
  String get activityFilterGaps => 'Lacunas';

  @override
  String get settingsTitle => 'Ajustes';

  @override
  String get settingsAppearanceSection => 'Aparência e idioma';

  @override
  String get settingsTheme => 'Tema';

  @override
  String get settingsThemeSystem => 'Padrão do sistema';

  @override
  String get settingsThemeLight => 'Claro';

  @override
  String get settingsThemeDark => 'Escuro';

  @override
  String get settingsLanguage => 'Idioma';

  @override
  String get settingsLanguageSystem => 'Padrão do sistema';

  @override
  String get settingsLanguageEn => 'English (US)';

  @override
  String get settingsLanguagePtBr => 'Português (Brasil)';

  @override
  String get settingsInMemoryNote =>
      'Tema e idioma ficam apenas na memória no marco 1 e voltam ao padrão ao reiniciar o app.';

  @override
  String get settingsHistorySection => 'Histórico e dados';

  @override
  String get settingsHistoryPause => 'Pausar registro de eventos';

  @override
  String get settingsHistoryExpiry => 'Expiração automática';

  @override
  String get settingsHistoryDelete => 'Apagar histórico salvo';

  @override
  String get settingsHistoryUnavailable =>
      'Nenhum histórico é salvo no marco 1.';

  @override
  String get settingsPrivacySection => 'Privacidade e transparência';

  @override
  String get settingsPrivacyStatement => 'Compromissos de privacidade';

  @override
  String get settingsPrivacyStatementSub =>
      'Sem servidor, sem telemetria, sem INTERNET na release';

  @override
  String get settingsOnboardingReplay => 'Rever introdução';

  @override
  String get settingsOnboardingReplaySub =>
      'Releia os objetivos e limites do Zelomuro';

  @override
  String get settingsAbout => 'Sobre o Zelomuro';

  @override
  String get settingsAboutSub => 'Versão, slogan e licenças de código aberto';

  @override
  String get privacyTitle => 'Compromissos de privacidade';

  @override
  String get privacyBodyNoCloud =>
      'O Zelomuro não tem servidor, contas, analytics, SDKs de anúncio, telemetria, relatório remoto de falhas nem configuração remota.';

  @override
  String get privacyBodyNoNetwork =>
      'A versão release de inventário não solicita a permissão android.permission.INTERNET. Fontes e recursos são empacotados localmente.';

  @override
  String get privacyBodyInMemory =>
      'No marco 1, o inventário de apps, o cache de ícones, o tema e o idioma ficam somente na memória. Backups do Android e transferências de dispositivo estão desativados.';

  @override
  String get privacyBodyLimits =>
      'Este app não observa o uso de sensores dentro de outros apps, não inspeciona tráfego criptografado e não garante detecção de spyware.';

  @override
  String get aboutTitle => 'Sobre';

  @override
  String aboutVersion(String version) {
    return 'Versão $version';
  }

  @override
  String get aboutDescription =>
      'Um guardião de privacidade local para Android feito para ajudar você a ver o que os apps instalados podem acessar, entender os limites com honestidade e manter o controle dos seus dados.';

  @override
  String get aboutReferenceSite =>
      'Site de referência (não acessado automaticamente): zelomuro.prinako.online';

  @override
  String get aboutLicenses => 'Licenças de código aberto e fontes';

  @override
  String get aboutLicenseStatus =>
      'Licença do projeto: Apache License 2.0 (fontes empacotadas sob SIL OFL 1.1).';

  @override
  String get simAttnSocialTitle => 'Luminary Social (exemplo)';

  @override
  String get simAttnSocialDetail =>
      '14 picos de envio em segundo plano com a tela apagada. Permissão de microfone concedida (uso real não é observável por apps).';

  @override
  String get simAttnShopTitle => 'QuickCart (exemplo)';

  @override
  String get simAttnShopDetail =>
      'Contatou 6 domínios rastreadores conhecidos em 24h; 412 requisições bloqueadas por regras locais.';

  @override
  String get simEventTrackerTitle => 'Bloqueado metrics.adpulse.example';

  @override
  String get simEventTrackerSub => 'QuickCart (exemplo) · há 2m';

  @override
  String get simEventSpikeTitle => 'Pico de envio em segundo plano (18,4 MB)';

  @override
  String get simEventSpikeSub => 'DocuScan (exemplo) · há 19m';

  @override
  String get simEventSystemTitle => 'App protegido pelo sistema excluído';

  @override
  String get simEventSystemSub => 'Android OS · há 1h';

  @override
  String get simEventGapTitle => 'Monitoramento pausado com túnel parado';

  @override
  String get simEventGapSub => 'Nenhum evento registrado entre 11:20 e 11:45';

  @override
  String get simEventPermTitle =>
      'Permissão de localização mudou entre varreduras';

  @override
  String get simEventPermSub => 'VeloMap (exemplo) · há 3h';

  @override
  String get simEventAllowedTitle => 'Permitido api.weather.example (HTTPS)';

  @override
  String get simEventAllowedSub => 'SkyBrief (exemplo) · há 4h';

  @override
  String get fwStateStopped => 'Firewall desligado';

  @override
  String get fwStateStarting => 'Iniciando firewall…';

  @override
  String get fwStateActive => 'VPN local ativa';

  @override
  String get fwStateStopping => 'Parando firewall…';

  @override
  String get fwStateRevoked => 'Permissão de VPN revogada';

  @override
  String get fwStateError => 'Erro no firewall';

  @override
  String get fwHeroActiveSubtitle =>
      'Filtrando tráfego localmente via Android VpnService';

  @override
  String get fwHeroStoppedSubtitle =>
      'Nenhum tráfego está sendo filtrado agora';

  @override
  String get fwHeroRevokedSubtitle =>
      'Outra VPN ou os ajustes do Android pararam o túnel';

  @override
  String get fwHeroErrorSubtitle =>
      'Não foi possível criar a interface VPN local';

  @override
  String get fwHeroStartingSubtitle => 'Estabelecendo interface VPN local…';

  @override
  String get fwHeroStoppingSubtitle => 'Fechando interface VPN local…';

  @override
  String get fwStartAction => 'Ativar firewall';

  @override
  String get fwStopAction => 'Parar firewall';

  @override
  String fwActiveRulesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count apps bloqueados',
      one: '1 app bloqueado',
      zero: 'Nenhum app bloqueado',
    );
    return '$_temp0';
  }

  @override
  String fwNetworkLabel(String network) {
    return 'Rede: $network';
  }

  @override
  String get fwNetworkWifi => 'Wi-Fi';

  @override
  String get fwNetworkCellular => 'Móvel';

  @override
  String get fwNetworkOther => 'Outra';

  @override
  String get fwNetworkNone => 'Sem rede';

  @override
  String get fwPermissionDenied =>
      'A permissão de VPN não foi concedida. O firewall continua desligado.';

  @override
  String get fwStartFailed =>
      'Não foi possível iniciar o firewall local neste dispositivo.';

  @override
  String get fwConsentTitle => 'Ativar firewall VPN local?';

  @override
  String get fwConsentBody1 =>
      'O Zelomuro cria um túnel Android VpnService somente neste dispositivo para filtrar conexões de saída conforme suas regras. Nenhum tráfego vai para servidores do desenvolvedor ou DNS de terceiros.';

  @override
  String get fwConsentBody2 =>
      'O Android permite apenas uma VPN ativa por perfil. Ativar o Zelomuro desconectará outra VPN ativa.';

  @override
  String get fwConsentBody3 =>
      'Apps permitidos ainda podem enviar dados aos seus destinos. Bloquear uma conexão não desfaz envios anteriores. DNS criptografado e IPs compartilhados limitam a identificação de domínios.';

  @override
  String get fwConsentConfirm => 'Continuar';

  @override
  String get fwRulesTitle => 'Regras de acesso por app';

  @override
  String get fwRulesInMemoryNote =>
      'As regras ficam apenas na memória no marco 2 e são apagadas se o app reiniciar ou for reinstalado.';

  @override
  String get fwRuleAllowed => 'Permitido';

  @override
  String get fwRuleBlocked => 'Bloqueado';

  @override
  String fwRuleToggleTooltip(String appName) {
    return 'Permitir ou bloquear acesso de rede para $appName';
  }

  @override
  String get fwSelfExcludedNote =>
      'O próprio Zelomuro é excluído do túnel VPN para evitar loops de roteamento.';

  @override
  String get fwTrackersMetricTitle => 'Listas de rastreadores';

  @override
  String get fwTrackersMetricUnavailable => 'Marco 3';

  @override
  String get flowLogTitle => 'Registro de conexões ao vivo (opcional)';

  @override
  String get flowLogEnable => 'Registrar metadados de conexão';

  @override
  String get flowLogEnableSub =>
      'Desligado por padrão. Mantém até 500 entradas somente na memória — nunca o conteúdo dos pacotes.';

  @override
  String get flowLogClear => 'Limpar registro';

  @override
  String get flowLogDisabledState => 'Registro de conexões desligado';

  @override
  String get flowLogDisabledSub =>
      'Ative o registro acima para inspecionar metadados enquanto o firewall estiver ativo.';

  @override
  String get flowLogEmptyState => 'Nenhuma conexão registrada ainda';

  @override
  String get flowLogEmptySub =>
      'Ative o firewall e gere tráfego para inspecionar metadados observados aqui.';

  @override
  String get flowLogFilterAll => 'Tudo';

  @override
  String get flowLogFilterAllowed => 'Permitido';

  @override
  String get flowLogFilterBlocked => 'Bloqueado';

  @override
  String get flowLogFilterUnknown => 'UID desconhecido';

  @override
  String get flowAttributionUnknown => 'UID desconhecido';

  @override
  String flowAttributionShared(int count) {
    return 'UID compartilhado ($count apps)';
  }

  @override
  String get flowAttributionUnsupported => 'Limite do SO (API < 29)';

  @override
  String get flowLogHistoryLimitNote =>
      'Histórico persistente pesquisável, linha do tempo de permissões e alertas chegam nos marcos 3–4.';

  @override
  String get flowReasonUserBlock => 'Bloqueado pela sua regra';

  @override
  String get flowReasonSharedBlock => 'Bloqueado (regra de UID compartilhado)';

  @override
  String get flowReasonDefaultAllow => 'Permitido por padrão';

  @override
  String get flowReasonUnknownAllow => 'Permitido (UID desconhecido)';

  @override
  String get flowReasonSharedAllow => 'Permitido (UID compartilhado)';

  @override
  String get flowReasonApiLimit => 'Permitido (limite de atribuição do SO)';

  @override
  String get flowReasonReinstallReset =>
      'Permitido (regra limpa na reinstalação)';

  @override
  String get flowDomainUnavailable =>
      'Domínio não observável (DNS criptografado ou IP direto)';

  @override
  String get dashboardMetricAllowed => 'Fluxos permitidos';

  @override
  String get dashboardMetricSessionTraffic => 'Tráfego da sessão';

  @override
  String get dashboardMetricLiveBadge => 'Sessão ao vivo';

  @override
  String get dashboardFirewallBodyOff =>
      'Ative o firewall local via Android VpnService para aplicar regras por app. O Zelomuro nunca mostra proteção ativa quando o túnel está desligado.';

  @override
  String get dashboardFirewallBodyOn =>
      'Conexões de saída são filtradas localmente usando seu DNS do sistema. Apps permitidos ainda podem enviar dados aos seus destinos.';

  @override
  String get privacyBodyNoNetworkM2 =>
      'O marco 2 adiciona android.permission.INTERNET apenas para que o VpnService local encaminhe tráfego de apps permitidos por sockets protegidos ao destino real. O Zelomuro não faz requisições próprias, não tem servidor e não substitui seu DNS.';

  @override
  String get privacyBodyInMemoryM2 =>
      'Regras do firewall, contadores de bytes, registro opcional de fluxos (máx. 500 entradas, desligado por padrão), inventário, cache de ícones, tema e idioma ficam somente na memória. Backups e transferências estão desativados.';

  @override
  String get settingsPrivacyStatementSubM2 =>
      'Sem servidor, sem telemetria, encaminhamento VPN local';

  @override
  String get m3TrackerCardTitle => 'Proteção contra rastreadores (lista local)';

  @override
  String m3TrackerRulesLoaded(int count) {
    return '$count regras locais carregadas · sem downloads';
  }

  @override
  String m3TrackerBlockedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count consultas bloqueadas',
      one: '1 consulta bloqueada',
      zero: '0 consultas bloqueadas',
    );
    return '$_temp0';
  }

  @override
  String get m3TrackerToggleLabel =>
      'Bloquear domínios rastreadores empacotados';

  @override
  String get m3TrackerToggleSub =>
      'Aplica-se somente a consultas DNS UDP/53 não criptografadas com a VPN local ativa. Não inspeciona DNS Privado (DoT), DoH, DNS TCP, IPs diretos nem tráfego HTTPS/TLS criptografado.';

  @override
  String get m3AlertsTitle => 'Alertas explicáveis';

  @override
  String m3AlertBlockedExplanation(String rule) {
    return 'Uma conexão correspondeu a uma lista local de rastreadores ($rule). Foi bloqueada. Revise a regra ou permita este destino.';
  }

  @override
  String m3AlertOverriddenNote(String rule) {
    return 'Permitido pela sua exceção ($rule). Você pode bloquear novamente.';
  }

  @override
  String get m3AlertUncertaintyNote =>
      'Uma correspondência de rastreador não prova spyware nem quais dados foram enviados.';

  @override
  String get m3AllowDomain => 'Permitir domínio';

  @override
  String get m3ReblockDomain => 'Bloquear novamente';

  @override
  String get m3AlertsEmpty => 'Nenhum alerta de rastreador nesta sessão ainda.';

  @override
  String get m3OverridesTitle => 'Exceções de rastreadores permitidos';

  @override
  String get m3OverridesEmpty => 'Nenhum domínio rastreador liberado.';

  @override
  String get m3RemoveOverride => 'Remover';

  @override
  String get m3TimelineTitle => 'Linha do tempo local';

  @override
  String get m3TimelineSearchHint => 'Buscar eventos, apps ou domínios';

  @override
  String get m3FilterAlerts => 'Alertas';

  @override
  String get m3PauseHistorySub =>
      'Interrompe o registro de novas mudanças de inventário enquanto pausado.';

  @override
  String get m3ClearHistory => 'Limpar histórico';

  @override
  String get m3ClearHistoryDone => 'Histórico limpo.';

  @override
  String get m3HistoryEmpty => 'Nenhum evento registrado ainda.';

  @override
  String get m3HistoryEmptySub =>
      'Mudanças entre varreduras, alertas de rastreador e lacunas da VPN aparecem aqui. O Zelomuro nunca reconstrói eventos anteriores ao monitoramento.';

  @override
  String get m3EventInstalled => 'App instalado';

  @override
  String get m3EventUpdated => 'App atualizado';

  @override
  String get m3EventRemoved => 'App removido';

  @override
  String get m3EventPermissionChanged => 'Permissão alterada entre varreduras';

  @override
  String get m3GapStopped => 'VPN parada — tráfego sem monitoramento';

  @override
  String get m3GapRevoked => 'VPN revogada — tráfego sem monitoramento';

  @override
  String get m3GapOngoing => 'Lacuna em aberto';

  @override
  String get m3AppTimelineTitle => 'Linha do tempo do app';

  @override
  String get m3AppTimelineEmpty =>
      'Nenhuma mudança ou alerta observado para este app nesta sessão.';

  @override
  String get m3PersistentStorageLabel => 'Armazenamento criptografado em disco';

  @override
  String get m3PersistentStorageSub =>
      'Chega no marco 4. Todos os dados do marco 3 ficam apenas na memória.';

  @override
  String get m4VaultTitle => 'Armazenamento criptografado e regras';

  @override
  String m4VaultActiveSub(String size) {
    return 'AES-256-GCM com chave no Android Keystore · $size';
  }

  @override
  String get m4VaultHealthOk => 'Cofre íntegro';

  @override
  String get m4VaultHealthCorrupted => 'Cofre corrompido';

  @override
  String get m4VaultHealthKeyError => 'Erro no Keystore';

  @override
  String get m4VaultHealthIoError => 'Erro de leitura/escrita';

  @override
  String get m4ExpiryLabel => 'Expiração automática';

  @override
  String get m4Expiry24h => '24 horas';

  @override
  String get m4Expiry7d => '7 dias';

  @override
  String get m4Expiry30d => '30 dias';

  @override
  String get m4LimitLabel => 'Limite de entradas';

  @override
  String m4LimitEntries(int count) {
    return '$count entradas';
  }

  @override
  String get m4SecureScreenTitle => 'Ocultar nos Recentes e bloquear capturas';

  @override
  String get m4SecureScreenSub =>
      'Aplica FLAG_SECURE do Android para proteger listas e registros.';

  @override
  String m4RuleListActive(String listId) {
    return 'Lista ativa: $listId';
  }

  @override
  String get m4ImportRules => 'Importar regras assinadas (offline)';

  @override
  String get m4ImportRulesSub =>
      'Valida assinatura ECDSA P-256 e formato localmente; mantém as regras anteriores em caso de falha.';

  @override
  String get m4ResetRules => 'Restaurar regras empacotadas';

  @override
  String m4ImportSuccess(int count, String listId) {
    return '$count regras assinadas importadas ($listId).';
  }

  @override
  String get m4ImportCancelled => 'Importação cancelada.';

  @override
  String get m4ImportInvalidFormat =>
      'Formato inválido. As regras anteriores foram mantidas.';

  @override
  String get m4ImportInvalidSignature =>
      'Falha na assinatura digital. As regras anteriores foram mantidas.';

  @override
  String get m4ImportTooLarge =>
      'Arquivo excede o limite de 512 KB. As regras anteriores foram mantidas.';

  @override
  String get m4ImportReadError =>
      'Não foi possível ler o arquivo selecionado. As regras anteriores foram mantidas.';

  @override
  String m4ResetRulesDone(int count) {
    return 'Regras empacotadas restauradas ($count).';
  }

  @override
  String get m4WipeAllTitle => 'Apagar todos os dados salvos';

  @override
  String get m4WipeAllSub =>
      'Remove com segurança preferências, histórico, regras importadas e a chave do Keystore.';

  @override
  String get m4WipeConfirmTitle => 'Apagar todos os dados locais?';

  @override
  String get m4WipeConfirmBody =>
      'Isso sobrescreve e remove os arquivos criptografados do Zelomuro, limpa alertas e registros da memória e apaga a chave do Android Keystore. Não pode ser desfeito.';

  @override
  String get m4WipeConfirmAction => 'Apagar tudo';

  @override
  String get m4WipeDone =>
      'Todos os dados locais criptografados foram apagados.';

  @override
  String get m4EncryptedPersistenceNote =>
      'O armazenamento criptografado local está ativo. Backups e transferências continuam desativados.';

  @override
  String get privacyBodyInMemoryM4 =>
      'Preferências, políticas do firewall, regras importadas e histórico de inventário ficam em um cofre AES-256-GCM cuja chave aleatória é protegida pelo Android Keystore. O registro opcional de metadados (máx. 500 entradas) fica apenas na memória. Backups, transferências e prévias na tela de bloqueio estão desativados.';

  @override
  String get fwRulesPersistedNote =>
      'As regras ficam salvas no cofre local criptografado AES-256-GCM do Zelomuro, são preservadas em atualizações, reinícios do app e do dispositivo, e são limpas se um app for desinstalado ou reinstalado com novo UID ou data de instalação.';

  @override
  String get fwUnsupportedApiTitle =>
      'Bloqueio por app indisponível nesta versão do Android';

  @override
  String get fwUnsupportedApiBody =>
      'O Android 8–9 (API < 29) não fornece atribuição de conexão por app (getConnectionOwnerUid). Os controles por app ficam desativados neste dispositivo. O bloqueio de rastreadores em DNS UDP/53 não criptografado continua disponível com a VPN local ativa.';

  @override
  String fwUnidentifiedTrafficNotice(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pacotes não puderam ser atribuídos a um app',
      one: '1 pacote não pôde ser atribuído a um app',
    );
    return '$_temp0 (permitido por padrão; o Zelomuro nunca adivinha um app a partir do IP).';
  }

  @override
  String trafficStatsReceived(String bytes) {
    return 'Recebido $bytes';
  }

  @override
  String trafficStatsForwarded(String bytes) {
    return 'Encaminhado $bytes';
  }

  @override
  String trafficStatsBlocked(String bytes) {
    return 'Bloqueado $bytes';
  }

  @override
  String trafficStatsAttempted(String bytes) {
    return 'Tentado $bytes';
  }

  @override
  String trafficFlowBlockedBytes(String bytes) {
    return '$bytes tentado (bloqueado)';
  }

  @override
  String trafficFlowForwardedBytes(String bytes) {
    return '$bytes encaminhado';
  }

  @override
  String get privacyPolicyLinkTitle => 'Política de privacidade online';

  @override
  String get privacyPolicyLinkSub =>
      'Abre https://prinako.github.io/zelomuro/privacy.html no navegador apenas quando tocado.';

  @override
  String get privacyPolicyOpenFailed =>
      'Não foi possível abrir o navegador neste dispositivo.';

  @override
  String get enhancedSectionTitle => 'Monitoramento e controles avançados';

  @override
  String get enhancedMonitorCardTitle => 'Monitor de atividade (Android 11+)';

  @override
  String get enhancedMonitorRunning => 'Sonda shell em execução';

  @override
  String get enhancedMonitorStopped => 'Monitor avançado parado';

  @override
  String get enhancedMonitorRangeSession => 'Sessão';

  @override
  String get enhancedMonitorRangeToday => 'Hoje';

  @override
  String get enhancedMonitorRangeWeek => '7 dias';

  @override
  String get enhancedMonitorRangeMonth => '30 dias';

  @override
  String get enhancedMonitorHeatmapTitle => 'Mapa de calor de atenção';

  @override
  String get enhancedMonitorAttentionTitle => 'Requer atenção';

  @override
  String get enhancedMonitorNoAnomalies =>
      'Nenhuma anomalia detectada neste período.';

  @override
  String get enhancedMonitorOpenPermissions => 'Central de permissões';

  @override
  String get monitorStartAction => 'Iniciar monitor';

  @override
  String get monitorStopAction => 'Parar monitor';

  @override
  String get permissionsCenterTitle => 'Central de Permissões (25)';

  @override
  String get permChangedAppsTitle => 'Apps alterados (Desfazer)';

  @override
  String permChangedCount(int count) {
    return '$count alteração(ões) ativa(s) feita(s) pelo Zelomuro';
  }

  @override
  String get permUndoAction => 'Desfazer';

  @override
  String get permUndoConfirmTitle => 'Desfazer alterações?';

  @override
  String permUndoConfirmBody(String pkg, int count) {
    return 'Restaurar $count alteração(ões) registrada(s) para $pkg?';
  }

  @override
  String get permNetworkRestrictedTitle =>
      'Restrições de rede sem VPN (chain3)';

  @override
  String get permChain3BlockedSubtitle =>
      'Bloqueado pelo firewall Connectivity do Android';

  @override
  String get permSectionCommon => 'Permissões comuns (12)';

  @override
  String get permSectionBackground => 'Rede e segundo plano (5)';

  @override
  String get permSectionSpecial => 'Permissões especiais (6)';

  @override
  String get permSectionSystem => 'Acesso ao sistema (2 · somente leitura)';

  @override
  String get permSystemReadOnly => 'Gerenciado pelas configurações do Android';

  @override
  String permAppsAllowedCount(int count) {
    return '$count app(s) permitido(s)';
  }

  @override
  String get appProfileTitle => 'Perfil e controles do app';

  @override
  String get appProfileUnavailable => 'Perfil indisponível para este pacote.';

  @override
  String get appManageControlsTitle =>
      'Controles do app (requer sonda shell ativa)';

  @override
  String get appActionForceStop => 'Forçar parada';

  @override
  String get appActionRestrictBg => 'Restringir 2º plano';

  @override
  String get appActionDisable => 'Desativar';

  @override
  String get appActionEnable => 'Ativar';

  @override
  String get appActionSuspend => 'Suspender';

  @override
  String get appActionBackupApk => 'Backup APK';

  @override
  String get appActionUninstall => 'Desinstalar';

  @override
  String get appSameSignerTitle => 'Mesmo certificado de assinatura';

  @override
  String get appNativeLibsTitle => 'Bibliotecas nativas (.so)';

  @override
  String appComponentsTitle(int count) {
    return 'Componentes ($count)';
  }

  @override
  String appConfirmAction(String action, String pkg) {
    return 'Aplicar $action em $pkg?';
  }

  @override
  String appConfirmDestructive(String action, String pkg) {
    return 'Tem certeza que deseja $action $pkg? Algumas ações exigem confirmação e podem remover dados do app.';
  }

  @override
  String get connectionSetupTitle => 'Configuração de conexão (4 modos)';

  @override
  String connectionIdentityLabel(String identity) {
    return 'Identidade de execução: $identity';
  }

  @override
  String get connMethodWireless => 'Depuração sem fio (Recomendado)';

  @override
  String get connMethodWirelessDesc =>
      'Pareie uma vez no Wi-Fi com código de 6 dígitos. Sem PC ou Root.';

  @override
  String get connMethodNetwork => 'Depuração por rede (TCP local)';

  @override
  String get connMethodNetworkDesc =>
      'Conecta a uma porta ADB 127.0.0.1 existente em redes confiáveis.';

  @override
  String get connMethodShizuku => 'Shizuku';

  @override
  String get connMethodShizukuDesc =>
      'Reutiliza um serviço Shizuku ativo para operações shell ou root.';

  @override
  String get connMethodRoot => 'Root (su)';

  @override
  String get connMethodRootDesc =>
      'O monitor reduz para uid 2000 via iniciador Rust seguro.';

  @override
  String get connectionWirelessPairingTitle => 'Parear depuração sem fio';

  @override
  String get connectionWirelessPairingHint =>
      'Abra Opções do desenvolvedor → Depuração sem fio → Parear com código. Você também pode usar tela dividida ou o bloco Zelomuro Pair.';

  @override
  String get connectionPairingCodeLabel => 'Código de 6 dígitos';

  @override
  String get connectionPairSubmit => 'Parear';

  @override
  String get connectionDiscoverAction => 'Descobrir serviço';

  @override
  String get connectionNetworkPortWarning =>
      'Conecte-se apenas em redes locais confiáveis. O Zelomuro usa exclusivamente 127.0.0.1.';

  @override
  String get connectionPortLabel => 'Porta ADB local';

  @override
  String get connectionSavePort => 'Salvar';

  @override
  String get connectionRequestShizuku => 'Solicitar permissão Shizuku';

  @override
  String get fwVpnModeTitle => 'Modo do túnel';

  @override
  String get fwVpnModeFull => 'Firewall completo';

  @override
  String get fwVpnModeDnsOnly => 'Somente registro DNS';

  @override
  String get fwDnsLoggingToggle => 'Registrar domínios DNS (memória)';

  @override
  String get fwDnsLoggingSub =>
      'Registra domínios consultados localmente para correlação. Sem conteúdo de pacotes.';

  @override
  String get fwDnsLogEmpty => 'Nenhuma consulta DNS registrada ainda.';

  @override
  String get activityTabTimeline => 'Linha do tempo';

  @override
  String get activityTabByApp => 'Por App';

  @override
  String get activityTabByType => 'Por Tipo';

  @override
  String get activityTabPermissions => 'Permissões';

  @override
  String get settingsExportLogsTitle => 'Exportar atividade local (ZIP)';

  @override
  String get settingsExportLogsSub =>
      'Gera CSV + summary.md via Storage Access Framework do Android.';

  @override
  String get settingsNotifSummaryToggle =>
      'Mostrar resumo na notificação do monitor';

  @override
  String get settingsNotifAttentionToggle => 'Alertas de atenção';

  @override
  String get settingsAllowPreinstalledToggle =>
      'Permitir remover apps pré-instalados';

  @override
  String get settingsAutoRefreezeToggle =>
      'Re-congelar apps reativados automaticamente';

  @override
  String get settingsExpertModeToggle =>
      'Modo especialista (desbloqueia ações avançadas)';
}
