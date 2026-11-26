// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get navigationDiscover => 'Descobrir';

  @override
  String get navigationRecommend => 'Para você';

  @override
  String get navigationProfile => 'Perfil';

  @override
  String get navigationBack => 'Voltar';

  @override
  String get catalogMoreFailed =>
      'Não foi possível carregar mais séries. Tente novamente.';

  @override
  String get catalogLoadFailed =>
      'Não foi possível carregar as séries. Verifique sua conexão e tente novamente.';

  @override
  String get catalogEmpty => 'Nenhuma série disponível no momento.';

  @override
  String get catalogRetry => 'Tentar novamente';

  @override
  String get catalogSearchMore => 'Buscar mais séries';

  @override
  String get catalogLoadMore => 'Carregar mais';

  @override
  String libraryEpisodeSelected(int episode) {
    return 'Episódio $episode selecionado';
  }

  @override
  String get libraryEpisodeUnlocked => 'Episódio desbloqueado';

  @override
  String get libraryRemovedFromList => 'Removida de Minha lista';

  @override
  String get libraryAddedToList => 'Adicionada a Minha lista';

  @override
  String get libraryPlaybackPreview => 'Prévia de reprodução';

  @override
  String get searchButton => 'Buscar';

  @override
  String get discoverContinueWatching => 'Continue assistindo';

  @override
  String get discoverViewAll => 'VER TUDO';

  @override
  String get discoverFindYourMood => 'Escolha pelo seu humor';

  @override
  String get discoverMadeForYou => 'PARA VOCÊ';

  @override
  String get discoverAllGenres => 'Todos';

  @override
  String get discoverStoriesForYou => 'Histórias para você';

  @override
  String discoverGenreStories(String genre) {
    return 'Histórias de $genre';
  }

  @override
  String get discoverCuratedDaily => 'SELEÇÃO DIÁRIA';

  @override
  String get discoverEditorsPick => 'ESCOLHA DA EQUIPE';

  @override
  String discoverShortEpisodeCount(String genre, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episódios curtos',
      one: '$count episódio curto',
    );
    return '$genre · $_temp0';
  }

  @override
  String get discoverStartWatching => 'Assistir agora';

  @override
  String get discoverTopPick => 'DESTAQUE';

  @override
  String discoverEpisodeBadge(int count) {
    return '$count EP';
  }

  @override
  String discoverEpisodeCount(String genre, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episódios',
      one: '$count episódio',
    );
    return '$genre · $_temp0';
  }

  @override
  String get discoverTapToWatch => 'Toque para assistir';

  @override
  String discoverResumeEpisode(int episode) {
    return 'Retomar episódio $episode';
  }

  @override
  String get searchTitle => 'Descubra histórias';

  @override
  String get searchTitleOrGenre => 'Buscar títulos ou gêneros';

  @override
  String get searchClear => 'Limpar busca';

  @override
  String get searchExplore => 'Explorar';

  @override
  String get searchResults => 'Resultados da busca';

  @override
  String searchResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count resultados',
      one: '$count resultado',
    );
    return '$_temp0';
  }

  @override
  String get searchNoResults =>
      'Nenhuma história encontrada. Tente outra busca.';

  @override
  String get playerFallbackDescription =>
      'Um momento inesperado muda tudo. Descubra a história, um episódio de cada vez.';

  @override
  String get playerPausePreview => 'Pausar prévia';

  @override
  String get playerPlayPreview => 'Reproduzir prévia';

  @override
  String get playerPause => 'Pausar';

  @override
  String get playerPlay => 'Reproduzir';

  @override
  String get playerRetryPlayback => 'Tentar reproduzir novamente';

  @override
  String get playerLoadingEpisode => 'Carregando episódio…';

  @override
  String get playerBack => 'Voltar';

  @override
  String get playerNowPlaying => 'EM REPRODUÇÃO';

  @override
  String get playerEpisodes => 'Episódios';

  @override
  String get playerPreviewProgress => 'Progresso da prévia';

  @override
  String get playerPlaybackProgress => 'Progresso da reprodução';

  @override
  String playerProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get playerMyList => 'Minha lista';

  @override
  String get playerNext => 'Próximo';

  @override
  String get playerAllEpisodes => 'Todos os episódios';

  @override
  String playerEpisodeBadge(String number) {
    return 'EPISÓDIO $number';
  }

  @override
  String get playerYourStory => 'SUA HISTÓRIA';

  @override
  String playerEpisodeSummary(String title, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episódios',
      one: '1 episódio',
    );
    return '$title · $_temp0';
  }

  @override
  String playerCurrentEpisode(int episode) {
    return 'Episódio atual: $episode';
  }

  @override
  String playerEpisodeCell(int episode) {
    return 'Episódio $episode';
  }

  @override
  String playerLockedEpisodeCell(int episode) {
    return 'Episódio $episode, bloqueado';
  }

  @override
  String playerFreeEpisodes(int freeEpisodes, int firstAdEpisode) {
    return 'Os episódios 1–$freeEpisodes são gratuitos. Assista a um anúncio para desbloquear cada episódio a partir do $firstAdEpisode.';
  }

  @override
  String get playerClose => 'Fechar';

  @override
  String playerUnlockEpisode(String number) {
    return 'Desbloquear episódio $number';
  }

  @override
  String get playerUnlockDescription =>
      'Assista a um anúncio breve para desbloquear este episódio e continuar a história.';

  @override
  String get playerPreparingAd => 'Preparando anúncio…';

  @override
  String get playerWatchAdToUnlock => 'Assistir a um anúncio para desbloquear';

  @override
  String get playerAdUnavailable =>
      'O anúncio não está disponível ou foi fechado antes do fim. Tente novamente.';

  @override
  String get profileSpace => 'SEU ESPAÇO';

  @override
  String get profileTitle => 'Deixe do seu jeito.';

  @override
  String get profilePlusKicker => 'SHORTFLICK PLUS';

  @override
  String get profilePlusTitle => 'Mais histórias. Menos espera.';

  @override
  String get profilePlusBody =>
      'Conheça os benefícios da assinatura e continue assistindo às histórias.';

  @override
  String get profileExplorePlus => 'Conheça o Plus';

  @override
  String get profileWatchHistory => 'Histórico de reprodução';

  @override
  String get profileMyList => 'Minha lista';

  @override
  String get profileDarkAppearance => 'Modo escuro';

  @override
  String get profileOn => 'Ativado';

  @override
  String get profileOff => 'Desativado';

  @override
  String get profileLanguage => 'Idioma';

  @override
  String get profileRewards => 'Recompensas';

  @override
  String get webPageLoadFailed =>
      'Não foi possível carregar a página. Verifique sua conexão e tente novamente.';

  @override
  String get profileClearCache => 'Limpar cache';

  @override
  String get profileCacheSize => '24 MB';

  @override
  String get profileCacheCleared => 'Cache limpo · prévia';

  @override
  String get profileHelpFeedback => 'Ajuda e feedback';

  @override
  String get profileAbout => 'Sobre';

  @override
  String get profilePlusName => 'ShortFlick Plus';

  @override
  String get profileHeading => 'Perfil';

  @override
  String get profileAboutTitle => 'Histórias que valem um momento.';

  @override
  String get profileAboutBody => 'Dramas curtos para onde a vida levar você.';

  @override
  String get profilePrivacyPolicy => 'Política de privacidade';

  @override
  String get profilePrivacyPreview => 'Política de privacidade · prévia';

  @override
  String get profileTerms => 'Termos de serviço';

  @override
  String get profileTermsPreview => 'Termos de serviço · prévia';

  @override
  String get profileVersion => 'Versão';

  @override
  String get profilePrototype => 'Protótipo';

  @override
  String get profileHistoryIntro => 'Continue de onde parou.';

  @override
  String get profileListIntro => 'Suas histórias favoritas em um só lugar.';

  @override
  String get profileHistoryEmpty =>
      'Seu histórico está vazio. Comece a assistir a uma história para vê-la aqui.';

  @override
  String get profileListEmpty =>
      'Sua lista está vazia. Salve uma história enquanto assiste para encontrá-la aqui.';

  @override
  String get profilePlanKicker => 'APROVEITE CADA MOMENTO';

  @override
  String get profilePlanTitle =>
      'Sua próxima história favorita espera por você.';

  @override
  String get profilePlanBody => 'Assista a mais episódios sem interrupções.';

  @override
  String get profileChoosePlan => 'Escolha seu plano';

  @override
  String get profileWeekly => 'Semanal';

  @override
  String get profileWeeklyDesc => 'Acesso flexível';

  @override
  String get profileWeeklyPrice => 'US\$ 4,99 / semana';

  @override
  String get profileMonthly => 'Mensal';

  @override
  String get profileMonthlyDesc => 'Mais histórias, melhor preço';

  @override
  String get profileMonthlyPrice => 'US\$ 12,99 / mês';

  @override
  String profileContinuePlan(String plan) {
    return 'Continuar · $plan';
  }

  @override
  String get profileSubscriptionPreview =>
      'Prévia da assinatura · nenhuma compra foi realizada';

  @override
  String get profilePlanDisclaimer =>
      'Preços e planos de exemplo para o protótipo. Nenhum pagamento é efetuado.';

  @override
  String get profileFeedbackGeneral => 'Feedback geral';

  @override
  String get profileFeedbackPlayback => 'Problema de reprodução';

  @override
  String get profileFeedbackBilling => 'Assinatura e cobrança';

  @override
  String get profileFeedbackOther => 'Outro';

  @override
  String get profileFeedbackToast => 'Prévia · feedback não enviado';

  @override
  String get profileFeedbackTitle => 'Queremos ouvir você.';

  @override
  String get profileFeedbackIntro => 'Conte como podemos melhorar.';

  @override
  String get profileFeedbackTopic => 'Assunto';

  @override
  String get profileFeedbackBody => 'Seu feedback';

  @override
  String get profileFeedbackHint => 'Compartilhe suas ideias';

  @override
  String get profileFeedbackRequired => 'Escreva seu feedback.';

  @override
  String get profileFeedbackEmail => 'E-mail (opcional)';

  @override
  String get profileFeedbackEmailHint => 'Para receber uma resposta';

  @override
  String get profileFeedbackEmailInvalid => 'Informe um e-mail válido.';

  @override
  String get profileFeedbackSubmit => 'Enviar feedback';

  @override
  String get profileFeedbackDisclaimer =>
      'Apenas uma prévia. O feedback não é enviado nem salvo.';
}
