// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get navigationDiscover => 'Descubrir';

  @override
  String get navigationRecommend => 'Para ti';

  @override
  String get navigationProfile => 'Perfil';

  @override
  String get navigationBack => 'Atrás';

  @override
  String get catalogMoreFailed =>
      'No se pudieron cargar más series. Inténtalo de nuevo.';

  @override
  String get catalogLoadFailed =>
      'No se pudieron cargar las series. Comprueba tu conexión e inténtalo de nuevo.';

  @override
  String get catalogEmpty => 'Por ahora no hay series disponibles.';

  @override
  String get catalogRetry => 'Volver a intentar';

  @override
  String get catalogSearchMore => 'Buscar más series';

  @override
  String get catalogLoadMore => 'Cargar más';

  @override
  String libraryEpisodeSelected(int episode) {
    return 'Episodio $episode seleccionado';
  }

  @override
  String get libraryEpisodeUnlocked => 'Episodio desbloqueado';

  @override
  String get libraryRemovedFromList => 'Eliminada de Mi lista';

  @override
  String get libraryAddedToList => 'Añadida a Mi lista';

  @override
  String get libraryPlaybackPreview => 'Vista previa de reproducción';

  @override
  String get searchButton => 'Buscar';

  @override
  String get discoverContinueWatching => 'Seguir viendo';

  @override
  String get discoverViewAll => 'VER TODO';

  @override
  String get discoverFindYourMood => 'Elige según tu ánimo';

  @override
  String get discoverMadeForYou => 'PARA TI';

  @override
  String get discoverAllGenres => 'Todos';

  @override
  String get discoverStoriesForYou => 'Historias para ti';

  @override
  String discoverGenreStories(String genre) {
    return 'Historias de $genre';
  }

  @override
  String get discoverCuratedDaily => 'SELECCIÓN DIARIA';

  @override
  String get discoverEditorsPick => 'SELECCIÓN EDITORIAL';

  @override
  String discoverShortEpisodeCount(String genre, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episodios cortos',
      one: '$count episodio corto',
    );
    return '$genre · $_temp0';
  }

  @override
  String get discoverStartWatching => 'Empezar a ver';

  @override
  String get discoverTopPick => 'DESTACADA';

  @override
  String discoverEpisodeBadge(int count) {
    return '$count EP';
  }

  @override
  String discoverEpisodeCount(String genre, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episodios',
      one: '$count episodio',
    );
    return '$genre · $_temp0';
  }

  @override
  String get discoverTapToWatch => 'Toca para empezar a ver';

  @override
  String discoverResumeEpisode(int episode) {
    return 'Reanudar el episodio $episode';
  }

  @override
  String get searchTitle => 'Descubre historias';

  @override
  String get searchTitleOrGenre => 'Buscar títulos o géneros';

  @override
  String get searchClear => 'Borrar búsqueda';

  @override
  String get searchExplore => 'Explorar';

  @override
  String get searchResults => 'Resultados de búsqueda';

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
      'No se encontraron historias. Prueba con otra búsqueda.';

  @override
  String get playerFallbackDescription =>
      'Un momento inesperado lo cambia todo. Descubre la historia, episodio a episodio.';

  @override
  String get playerPausePreview => 'Pausar avance';

  @override
  String get playerPlayPreview => 'Reproducir avance';

  @override
  String get playerPause => 'Pausar';

  @override
  String get playerPlay => 'Reproducir';

  @override
  String get playerRetryPlayback => 'Reintentar reproducción';

  @override
  String get playerLoadingEpisode => 'Cargando episodio…';

  @override
  String get playerBack => 'Volver';

  @override
  String get playerNowPlaying => 'EN REPRODUCCIÓN';

  @override
  String get playerEpisodes => 'Episodios';

  @override
  String get playerPreviewProgress => 'Progreso del avance';

  @override
  String get playerPlaybackProgress => 'Progreso de reproducción';

  @override
  String playerProgressPercent(int percent) {
    return '$percent %';
  }

  @override
  String get playerMyList => 'Mi lista';

  @override
  String get playerNext => 'Siguiente';

  @override
  String get playerAllEpisodes => 'Todos los episodios';

  @override
  String playerEpisodeBadge(String number) {
    return 'EPISODIO $number';
  }

  @override
  String get playerYourStory => 'TU HISTORIA';

  @override
  String playerEpisodeSummary(String title, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episodios',
      one: '1 episodio',
    );
    return '$title · $_temp0';
  }

  @override
  String playerCurrentEpisode(int episode) {
    return 'Episodio actual: $episode';
  }

  @override
  String playerEpisodeCell(int episode) {
    return 'Episodio $episode';
  }

  @override
  String playerLockedEpisodeCell(int episode) {
    return 'Episodio $episode, bloqueado';
  }

  @override
  String playerFreeEpisodes(int freeEpisodes, int firstAdEpisode) {
    return 'Los episodios 1–$freeEpisodes son gratis. Mira un anuncio para desbloquear cada episodio a partir del $firstAdEpisode.';
  }

  @override
  String get playerClose => 'Cerrar';

  @override
  String playerUnlockEpisode(String number) {
    return 'Desbloquear episodio $number';
  }

  @override
  String get playerUnlockDescription =>
      'Mira un anuncio breve para desbloquear este episodio y continuar la historia.';

  @override
  String get playerPreparingAd => 'Preparando anuncio…';

  @override
  String get playerWatchAdToUnlock => 'Ver anuncio para desbloquear';

  @override
  String get playerAdUnavailable =>
      'El anuncio no está disponible o se cerró antes de terminar. Inténtalo de nuevo.';

  @override
  String get profileSpace => 'TU ESPACIO';

  @override
  String get profileTitle => 'Hazlo tuyo.';

  @override
  String get profilePlusKicker => 'SHORTFLICK PLUS';

  @override
  String get profilePlusTitle => 'Más historias. Menos espera.';

  @override
  String get profilePlusBody =>
      'Descubre las ventajas de la suscripción y sigue disfrutando de las historias.';

  @override
  String get profileExplorePlus => 'Descubre Plus';

  @override
  String get profileWatchHistory => 'Historial de reproducción';

  @override
  String get profileMyList => 'Mi lista';

  @override
  String get profileDarkAppearance => 'Apariencia oscura';

  @override
  String get profileOn => 'Activada';

  @override
  String get profileOff => 'Desactivada';

  @override
  String get profileLanguage => 'Idioma';

  @override
  String get profileRewards => 'Recompensas';

  @override
  String get webPageLoadFailed =>
      'No se pudo cargar la página. Comprueba tu conexión e inténtalo de nuevo.';

  @override
  String get profileClearCache => 'Borrar caché';

  @override
  String get profileCacheSize => '24 MB';

  @override
  String get profileCacheCleared => 'Caché borrada · vista previa';

  @override
  String get profileHelpFeedback => 'Ayuda y comentarios';

  @override
  String get profileAbout => 'Acerca de';

  @override
  String get profilePlusName => 'ShortFlick Plus';

  @override
  String get profileHeading => 'Perfil';

  @override
  String get profileAboutTitle => 'Historias que merecen un momento.';

  @override
  String get profileAboutBody => 'Dramas cortos para donde te lleve la vida.';

  @override
  String get profilePrivacyPolicy => 'Política de privacidad';

  @override
  String get profilePrivacyPreview => 'Política de privacidad · vista previa';

  @override
  String get profileTerms => 'Términos del servicio';

  @override
  String get profileTermsPreview => 'Términos del servicio · vista previa';

  @override
  String get profileVersion => 'Versión';

  @override
  String get profilePrototype => 'Prototipo';

  @override
  String get profileHistoryIntro => 'Continúa justo donde te quedaste.';

  @override
  String get profileListIntro =>
      'Tus historias favoritas, todas en un mismo lugar.';

  @override
  String get profileHistoryEmpty =>
      'Tu historial está vacío. Empieza una historia para verla aquí.';

  @override
  String get profileListEmpty =>
      'Tu lista está vacía. Guarda una historia mientras la ves para encontrarla aquí.';

  @override
  String get profilePlanKicker => 'APROVECHA CADA MOMENTO';

  @override
  String get profilePlanTitle => 'Tu próxima historia favorita te espera.';

  @override
  String get profilePlanBody =>
      'Disfruta de más episodios y momentos sin interrupciones.';

  @override
  String get profileChoosePlan => 'Elige tu plan';

  @override
  String get profileWeekly => 'Semanal';

  @override
  String get profileWeeklyDesc => 'Acceso flexible';

  @override
  String get profileWeeklyPrice => 'US\$ 4.99 / semana';

  @override
  String get profileMonthly => 'Mensual';

  @override
  String get profileMonthlyDesc => 'Más historias, mejor precio';

  @override
  String get profileMonthlyPrice => 'US\$ 12.99 / mes';

  @override
  String profileContinuePlan(String plan) {
    return 'Continuar · $plan';
  }

  @override
  String get profileSubscriptionPreview =>
      'Vista previa de la suscripción · no se realizó ninguna compra';

  @override
  String get profilePlanDisclaimer =>
      'Precios y planes de ejemplo para el prototipo. No se realiza ningún pago.';

  @override
  String get profileFeedbackGeneral => 'Comentarios generales';

  @override
  String get profileFeedbackPlayback => 'Problema de reproducción';

  @override
  String get profileFeedbackBilling => 'Suscripción y facturación';

  @override
  String get profileFeedbackOther => 'Otro';

  @override
  String get profileFeedbackToast => 'Vista previa · comentarios no enviados';

  @override
  String get profileFeedbackTitle => 'Te escuchamos.';

  @override
  String get profileFeedbackIntro => 'Cuéntanos qué podemos mejorar.';

  @override
  String get profileFeedbackTopic => 'Tema';

  @override
  String get profileFeedbackBody => 'Tus comentarios';

  @override
  String get profileFeedbackHint => 'Comparte tus ideas';

  @override
  String get profileFeedbackRequired => 'Escribe tus comentarios.';

  @override
  String get profileFeedbackEmail => 'Correo electrónico (opcional)';

  @override
  String get profileFeedbackEmailHint => 'Para recibir una respuesta';

  @override
  String get profileFeedbackEmailInvalid =>
      'Introduce un correo electrónico válido.';

  @override
  String get profileFeedbackSubmit => 'Enviar comentarios';

  @override
  String get profileFeedbackDisclaimer =>
      'Solo vista previa. Los comentarios no se envían ni se guardan.';
}
