// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get navigationDiscover => 'Keşfet';

  @override
  String get navigationRecommend => 'Sana özel';

  @override
  String get navigationProfile => 'Profil';

  @override
  String get navigationBack => 'Geri';

  @override
  String get catalogMoreFailed => 'Daha fazla dizi yüklenemedi. Tekrar dene.';

  @override
  String get catalogLoadFailed =>
      'Diziler yüklenemedi. Bağlantını kontrol edip tekrar dene.';

  @override
  String get catalogEmpty => 'Şu anda izlenebilecek dizi yok.';

  @override
  String get catalogRetry => 'Tekrar dene';

  @override
  String get catalogSearchMore => 'Daha fazla dizi ara';

  @override
  String get catalogLoadMore => 'Daha fazla yükle';

  @override
  String libraryEpisodeSelected(int episode) {
    return '$episode. bölüm seçildi';
  }

  @override
  String get libraryEpisodeUnlocked => 'Bölümün kilidi açıldı';

  @override
  String get libraryRemovedFromList => 'Listenden kaldırıldı';

  @override
  String get libraryAddedToList => 'Listene eklendi';

  @override
  String get libraryPlaybackPreview => 'Oynatma ön izlemesi';

  @override
  String get searchButton => 'Ara';

  @override
  String get discoverContinueWatching => 'İzlemeye devam et';

  @override
  String get discoverViewAll => 'TÜMÜNÜ GÖR';

  @override
  String get discoverStoriesForYou => 'Sana özel diziler';

  @override
  String get discoverCuratedDaily => 'GÜNLÜK SEÇKİ';

  @override
  String get discoverEditorsPick => 'EDİTÖRÜN SEÇİMİ';

  @override
  String discoverEpisodeTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bölüm',
      one: '$count bölüm',
    );
    return '$_temp0';
  }

  @override
  String get discoverStartWatching => 'İzlemeye başla';

  @override
  String get discoverTopPick => 'ÖNE ÇIKAN';

  @override
  String discoverEpisodeBadge(int count) {
    return '$count BÖLÜM';
  }

  @override
  String discoverEpisodeCount(String genre, int count) {
    return '$genre · $count bölüm';
  }

  @override
  String get discoverTapToWatch => 'İzlemeye başlamak için dokun';

  @override
  String discoverResumeEpisode(int episode) {
    return '$episode. bölümden devam et';
  }

  @override
  String get searchTitle => 'Dizileri keşfet';

  @override
  String get searchTitleOrGenre => 'Dizi adına veya türe göre ara';

  @override
  String get searchClear => 'Aramayı temizle';

  @override
  String get searchExplore => 'Keşfet';

  @override
  String get searchResults => 'Arama sonuçları';

  @override
  String searchResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sonuç',
      one: '$count sonuç',
    );
    return '$_temp0';
  }

  @override
  String get searchNoResults => 'Dizi bulunamadı. Farklı bir arama dene.';

  @override
  String get playerFallbackDescription =>
      'Beklenmedik bir an her şeyi değiştirir. Hikâyeyi bölüm bölüm keşfet.';

  @override
  String get playerPausePreview => 'Ön izlemeyi duraklat';

  @override
  String get playerPlayPreview => 'Ön izlemeyi oynat';

  @override
  String get playerPause => 'Duraklat';

  @override
  String get playerPlay => 'Oynat';

  @override
  String get playerRetryPlayback => 'Tekrar dene';

  @override
  String get playerLoadingEpisode => 'Bölüm yükleniyor…';

  @override
  String get playerBack => 'Geri';

  @override
  String get playerEpisodes => 'Bölümler';

  @override
  String get playerPreviewProgress => 'Ön izleme konumu';

  @override
  String get playerPlaybackProgress => 'Oynatma konumu';

  @override
  String playerProgressPercent(int percent) {
    return '%$percent';
  }

  @override
  String get playerMyList => 'Listem';

  @override
  String get playerNext => 'Sonraki';

  @override
  String get playerAllEpisodes => 'Tüm bölümler';

  @override
  String playerEpisodeBadge(String number) {
    return 'BÖLÜM $number';
  }

  @override
  String get playerYourStory => 'HİKÂYEN';

  @override
  String playerEpisodeSummary(String title, int count) {
    return '$title · $count bölüm';
  }

  @override
  String playerCurrentEpisode(int episode) {
    return 'Şu anki bölüm: $episode';
  }

  @override
  String playerEpisodeCell(int episode) {
    return '$episode. bölüm';
  }

  @override
  String playerLockedEpisodeCell(int episode) {
    return '$episode. bölüm, kilitli';
  }

  @override
  String playerFreeEpisodes(int freeEpisodes, int firstAdEpisode) {
    return '1–$freeEpisodes. bölümler ücretsiz. $firstAdEpisode. bölümden itibaren her bölümün kilidini açmak için reklam izle.';
  }

  @override
  String get playerClose => 'Kapat';

  @override
  String playerUnlockEpisode(String number) {
    return '$number. bölümün kilidini aç';
  }

  @override
  String get playerUnlockDescription =>
      'Bu bölümün kilidini açıp hikâyeye devam etmek için kısa bir reklam izle.';

  @override
  String get playerPreparingAd => 'Reklam hazırlanıyor…';

  @override
  String get playerWatchAdToUnlock => 'Kilidi açmak için reklam izle';

  @override
  String get playerAdUnavailable =>
      'Reklam oynatılamadı veya bitmeden kapatıldı. Tekrar dene.';

  @override
  String get profileSpace => 'SENİN ALANIN';

  @override
  String get profileTitle => 'Kendine göre ayarla.';

  @override
  String get profilePlusKicker => 'SHORTFLICK PLUS';

  @override
  String get profilePlusTitle => 'Daha çok dizi, daha az bekleme.';

  @override
  String get profilePlusBody =>
      'Üyelik avantajlarını keşfet ve dizileri izlemeye devam et.';

  @override
  String get profileExplorePlus => 'Plus’ı keşfet';

  @override
  String get profileWatchHistory => 'İzleme geçmişi';

  @override
  String get profileMyList => 'Listem';

  @override
  String get profileDarkAppearance => 'Koyu tema';

  @override
  String get profileOn => 'Açık';

  @override
  String get profileOff => 'Kapalı';

  @override
  String get profileLanguage => 'Dil';

  @override
  String get webPageLoadFailed =>
      'Sayfa yüklenemedi. Bağlantını kontrol edip tekrar dene.';

  @override
  String get profileClearCache => 'Önbelleği temizle';

  @override
  String get profileCacheClearing => 'Temizleniyor…';

  @override
  String get profileCacheCleared => 'Önbellek temizlendi';

  @override
  String get profileCacheClearFailed => 'Önbellek temizlenemedi. Tekrar dene.';

  @override
  String get profileHelpFeedback => 'Yardım ve geri bildirim';

  @override
  String get profileAbout => 'Hakkında';

  @override
  String get profilePlusName => 'ShortFlick Plus';

  @override
  String get profileHeading => 'Profil';

  @override
  String get profileAboutTitle => 'Vakit ayırmaya değer hikâyeler.';

  @override
  String get profileAboutBody => 'Nereye gidersen git, kısa diziler yanında.';

  @override
  String get profilePrivacyPolicy => 'Gizlilik politikası';

  @override
  String get profilePrivacyPreview => 'Gizlilik politikası · ön izleme';

  @override
  String get profileTerms => 'Hizmet koşulları';

  @override
  String get profileTermsPreview => 'Hizmet koşulları · ön izleme';

  @override
  String get profileVersion => 'Sürüm';

  @override
  String get profilePrototype => 'Prototip';

  @override
  String get profileHistoryIntro => 'Kaldığın yerden devam et.';

  @override
  String get profileListIntro => 'En sevdiğin diziler bir arada.';

  @override
  String get profileHistoryEmpty =>
      'İzleme geçmişin boş. Burada görmek için bir dizi izlemeye başla.';

  @override
  String get profileListEmpty =>
      'Listen boş. Burada bulmak için izlediğin bir diziyi listene ekle.';

  @override
  String get profilePlanKicker => 'HER ANI DEĞERLENDİR';

  @override
  String get profilePlanTitle => 'Yeni favori dizin seni bekliyor.';

  @override
  String get profilePlanBody => 'Daha fazla bölümü kesintisiz izle.';

  @override
  String get profileChoosePlan => 'Planını seç';

  @override
  String get profileWeekly => 'Haftalık';

  @override
  String get profileWeeklyDesc => 'Esnek erişim';

  @override
  String get profileWeeklyPrice => '\$4.99 / hafta';

  @override
  String get profileMonthly => 'Aylık';

  @override
  String get profileMonthlyDesc => 'Daha çok dizi, daha uygun fiyat';

  @override
  String get profileMonthlyPrice => '\$12.99 / ay';

  @override
  String profileContinuePlan(String plan) {
    return 'Devam et · $plan';
  }

  @override
  String get profileSubscriptionPreview =>
      'Abonelik ön izlemesi · satın alma yapılmadı';

  @override
  String get profilePlanDisclaimer =>
      'Fiyatlar ve planlar prototip için örnek olarak gösterilir. Ödeme alınmaz.';

  @override
  String get profileFeedbackGeneral => 'Genel geri bildirim';

  @override
  String get profileFeedbackPlayback => 'Oynatma sorunu';

  @override
  String get profileFeedbackBilling => 'Abonelik ve faturalandırma';

  @override
  String get profileFeedbackOther => 'Diğer';

  @override
  String get profileFeedbackToast => 'Ön izleme · geri bildirim gönderilmedi';

  @override
  String get profileFeedbackTitle => 'Seni dinliyoruz.';

  @override
  String get profileFeedbackIntro =>
      'Neyi daha iyi yapabileceğimizi bize anlat.';

  @override
  String get profileFeedbackTopic => 'Konu';

  @override
  String get profileFeedbackBody => 'Geri bildirimin';

  @override
  String get profileFeedbackHint => 'Fikirlerini paylaş';

  @override
  String get profileFeedbackRequired => 'Geri bildirimini yaz.';

  @override
  String get profileFeedbackEmail => 'E-posta (isteğe bağlı)';

  @override
  String get profileFeedbackEmailHint => 'Sana yanıt verebilmemiz için';

  @override
  String get profileFeedbackEmailInvalid => 'Geçerli bir e-posta adresi gir.';

  @override
  String get profileFeedbackSubmit => 'Geri bildirimi gönder';

  @override
  String get profileFeedbackDisclaimer =>
      'Yalnızca ön izleme. Geri bildirim gönderilmez veya kaydedilmez.';
}
