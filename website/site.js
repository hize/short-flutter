"use strict";

(() => {
  const translations = {
    en: {
      htmlLang: "en",
      title: "ShortFlick — Short drama series",
      skip: "Skip to content",
      navLabel: "Main navigation",
      navStories: "Stories",
      navFeatures: "Features",
      navGet: "Get the app",
      languageLabel: "Site language",
      heroOverline: "SHORT DRAMA SERIES",
      heroFirst: "Big drama.",
      heroSecond: "Small screen.",
      heroBody:
        "Watch short drama series in bite-sized episodes. Find a story you love, then pick up right where you left off.",
      androidCta: "Download for Android",
      heroExplore: "Explore stories",
      storyTitle: "Find your next story.",
      storyBody: "Sample stories about second chances and secrets that change everything.",
      genreRomance: "Romance",
      genreDrama: "Drama",
      genreComedy: "Comedy",
      genreMystery: "Mystery",
      featureTitle: "Watch your way.",
      featureFindTitle: "Find a new favorite",
      featureFindBody:
        "Search by title or genre. Swipe through Recommend to find your next series.",
      featureSaveTitle: "Continue where you left off",
      featureSaveBody:
        "Save favorites to My list. Your watch history and last selected episode stay on your device.",
      featureLanguageTitle: "Make it yours",
      featureLanguageBody:
        "ShortFlick follows your device language when supported, unless you choose one. Pick English, Spanish, Brazilian Portuguese or Turkish, and choose light or dark mode.",
      previewTitle: "Inside ShortFlick.",
      previewDiscoverAlt: "Discover screen with a carousel of short drama series",
      previewEpisodesAlt: "Episode picker showing the current episode and available episodes",
      previewHistoryAlt: "Profile screen with Watch history, My list and app settings",
      downloadTitle: "Coming soon.",
      downloadBody:
        "ShortFlick is coming to Android and iOS. Check back for downloads.",
      iosCta: "Download for iOS",
      releaseDialogTitle: "Downloads aren’t available yet.",
      releaseDialogMessage: "Stay tuned for ShortFlick on Android and iOS.",
      releaseDialogClose: "Close",
      watchTitle: "How do episode unlocks work?",
      watchBody:
        "Episodes 1–6 are free to watch. Starting with episode 7, a short ad unlocks each next episode.",
      feedbackTitle: "How do I send feedback?",
      feedbackBody:
        "In the app, open Profile and choose Help & feedback to send a suggestion or report a problem.",
      footerLinks: "Footer links",
      footerTerms: "User Agreement",
      footerPrivacy: "Privacy Policy",
      footerContact: "Email us",
    },
    es: {
      htmlLang: "es",
      title: "ShortFlick — Series dramáticas cortas",
      skip: "Saltar al contenido",
      navLabel: "Navegación principal",
      navStories: "Historias",
      navFeatures: "Funciones",
      navGet: "Descargar la app",
      languageLabel: "Idioma del sitio",
      heroOverline: "SERIES DRAMÁTICAS CORTAS",
      heroFirst: "Gran drama.",
      heroSecond: "Pantalla pequeña.",
      heroBody:
        "Ve series dramáticas en episodios cortos. Encuentra una historia que te encante y continúa justo donde la dejaste.",
      androidCta: "Descargar para Android",
      heroExplore: "Explorar historias",
      storyTitle: "Encuentra tu próxima historia.",
      storyBody: "Historias de muestra sobre segundas oportunidades y secretos que lo cambian todo.",
      genreRomance: "Romance",
      genreDrama: "Drama",
      genreComedy: "Comedia",
      genreMystery: "Misterio",
      featureTitle: "Mira a tu manera.",
      featureFindTitle: "Encuentra una nueva favorita",
      featureFindBody:
        "Busca por título o género. Desliza en Para ti para descubrir tu próxima serie.",
      featureSaveTitle: "Continúa donde lo dejaste",
      featureSaveBody:
        "Guarda tus favoritas en Mi lista. Tu dispositivo guarda tu historial y el último episodio que seleccionaste.",
      featureLanguageTitle: "Hazla tuya",
      featureLanguageBody:
        "ShortFlick sigue el idioma de tu dispositivo si está disponible, salvo que elijas otro. Puedes usar inglés, español, portugués de Brasil o turco, y elegir entre el modo claro y el oscuro.",
      previewTitle: "Así es ShortFlick.",
      previewDiscoverAlt: "Pantalla Descubrir con un carrusel de series dramáticas cortas",
      previewEpisodesAlt: "Selector con el episodio actual y los episodios disponibles",
      previewHistoryAlt: "Pantalla Perfil con el historial de reproducción, Mi lista y los ajustes",
      downloadTitle: "Próximamente.",
      downloadBody:
        "ShortFlick llegará a Android y iOS. Vuelve más adelante para descargarla.",
      iosCta: "Descargar para iOS",
      releaseDialogTitle: "Las descargas aún no están disponibles.",
      releaseDialogMessage: "Mantente al tanto del lanzamiento de ShortFlick para Android y iOS.",
      releaseDialogClose: "Cerrar",
      watchTitle: "¿Cómo desbloqueo los episodios?",
      watchBody:
        "Los episodios del 1 al 6 son gratuitos. A partir del episodio 7, mira un anuncio breve para desbloquear cada episodio.",
      feedbackTitle: "¿Cómo envío comentarios?",
      feedbackBody:
        "En la app, abre Perfil y elige Ayuda y comentarios para enviar una sugerencia o informar de un problema.",
      footerLinks: "Enlaces del pie de página",
      footerTerms: "Acuerdo de usuario",
      footerPrivacy: "Política de privacidad",
      footerContact: "Escríbenos",
    },
    pt: {
      htmlLang: "pt-BR",
      title: "ShortFlick — Séries curtas de drama",
      skip: "Pular para o conteúdo",
      navLabel: "Navegação principal",
      navStories: "Histórias",
      navFeatures: "Recursos",
      navGet: "Baixar o app",
      languageLabel: "Idioma do site",
      heroOverline: "SÉRIES CURTAS DE DRAMA",
      heroFirst: "Muito drama.",
      heroSecond: "Tela pequena.",
      heroBody:
        "Assista a séries de drama em episódios curtinhos. Encontre uma história que você vai adorar e continue de onde parou.",
      androidCta: "Baixar para Android",
      heroExplore: "Explorar histórias",
      storyTitle: "Encontre sua próxima história.",
      storyBody: "Histórias de exemplo sobre segundas chances e segredos que mudam tudo.",
      genreRomance: "Romance",
      genreDrama: "Drama",
      genreComedy: "Comédia",
      genreMystery: "Mistério",
      featureTitle: "Assista do seu jeito.",
      featureFindTitle: "Encontre uma nova favorita",
      featureFindBody:
        "Busque por título ou gênero. Deslize em Para você para descobrir sua próxima série.",
      featureSaveTitle: "Continue de onde parou",
      featureSaveBody:
        "Salve suas favoritas em Minha lista. Seu histórico e o último episódio que você selecionou ficam no seu dispositivo.",
      featureLanguageTitle: "Deixe o app do seu jeito",
      featureLanguageBody:
        "O ShortFlick usa o idioma do seu dispositivo quando ele está disponível, a menos que você escolha outro. Você pode usar inglês, espanhol, português do Brasil ou turco e alternar entre os modos claro e escuro.",
      previewTitle: "Por dentro do ShortFlick.",
      previewDiscoverAlt: "Tela Descobrir com um carrossel de séries curtas de drama",
      previewEpisodesAlt: "Seletor com o episódio atual e os episódios disponíveis",
      previewHistoryAlt: "Tela Perfil com histórico de reprodução, Minha lista e configurações",
      downloadTitle: "Em breve.",
      downloadBody:
        "O ShortFlick vai chegar ao Android e iOS. Volte mais tarde para baixar.",
      iosCta: "Baixar para iOS",
      releaseDialogTitle: "Os downloads ainda não estão disponíveis.",
      releaseDialogMessage: "Acompanhe o lançamento do ShortFlick para Android e iOS.",
      releaseDialogClose: "Fechar",
      watchTitle: "Como desbloqueio os episódios?",
      watchBody:
        "Os episódios de 1 a 6 são gratuitos. A partir do episódio 7, assista a um anúncio breve para desbloquear cada episódio.",
      feedbackTitle: "Como envio feedback?",
      feedbackBody:
        "No app, abra Perfil e toque em Ajuda e feedback para enviar uma sugestão ou relatar um problema.",
      footerLinks: "Links do rodapé",
      footerTerms: "Contrato de usuário",
      footerPrivacy: "Política de privacidade",
      footerContact: "Envie um e-mail",
    },
    tr: {
      htmlLang: "tr",
      title: "ShortFlick — Kısa dram dizileri",
      skip: "İçeriğe geç",
      navLabel: "Ana gezinme",
      navStories: "Diziler",
      navFeatures: "Özellikler",
      navGet: "Uygulamayı indir",
      languageLabel: "Site dili",
      heroOverline: "KISA DRAM DİZİLERİ",
      heroFirst: "Büyük dram.",
      heroSecond: "Küçük ekran.",
      heroBody:
        "Dram dizilerini kısa bölümlerle izle. Seveceğin bir hikâye bul ve kaldığın yerden devam et.",
      androidCta: "Android için indir",
      heroExplore: "Dizileri keşfet",
      storyTitle: "Yeni hikâyeni bul.",
      storyBody: "İkinci şanslar ve her şeyi değiştiren sırlar üzerine örnek hikâyeler.",
      genreRomance: "Romantik",
      genreDrama: "Dram",
      genreComedy: "Komedi",
      genreMystery: "Gizem",
      featureTitle: "Dilediğin gibi izle.",
      featureFindTitle: "Yeni favorini bul",
      featureFindBody:
        "Dizi adına veya türe göre ara. Yeni diziler keşfetmek için Sana özel bölümünde kaydır.",
      featureSaveTitle: "Kaldığın yerden devam et",
      featureSaveBody:
        "Favorilerini Listem’e kaydet. İzleme geçmişin ve son seçtiğin bölüm cihazında saklanır.",
      featureLanguageTitle: "Kendine göre ayarla",
      featureLanguageBody:
        "Bir dil seçmediğinde ShortFlick, destekleniyorsa cihazının dilini kullanır. İngilizce, İspanyolca, Brezilya Portekizcesi veya Türkçeyi seçebilir, açık ve koyu tema arasında geçiş yapabilirsin.",
      previewTitle: "ShortFlick’e yakından bak.",
      previewDiscoverAlt: "Kısa dram dizilerinin kaydırılabildiği Keşfet ekranı",
      previewEpisodesAlt: "Şu anki bölümü ve diğer bölümleri gösteren bölüm seçici",
      previewHistoryAlt: "İzleme geçmişi, Listem ve uygulama ayarlarını gösteren Profil ekranı",
      downloadTitle: "Çok yakında.",
      downloadBody:
        "ShortFlick Android ve iOS’a geliyor. İndirmek için daha sonra tekrar uğra.",
      iosCta: "iOS için indir",
      releaseDialogTitle: "İndirme henüz kullanıma açılmadı.",
      releaseDialogMessage: "ShortFlick’in Android ve iOS sürümleri için takipte kal.",
      releaseDialogClose: "Kapat",
      watchTitle: "Bölümlerin kilidini nasıl açarım?",
      watchBody:
        "İlk 6 bölümü ücretsiz izleyebilirsin. 7. bölümden itibaren her bölümün kilidini kısa bir reklam izleyerek açabilirsin.",
      feedbackTitle: "Nasıl geri bildirim gönderirim?",
      feedbackBody:
        "Öneri göndermek veya bir sorunu bildirmek için uygulamada Profil sekmesini aç ve Yardım ve geri bildirim seçeneğine dokun.",
      footerLinks: "Alt bilgi bağlantıları",
      footerTerms: "Kullanıcı Sözleşmesi",
      footerPrivacy: "Gizlilik Politikası",
      footerContact: "E-posta gönder",
    },
  };

  const selector = document.querySelector("[data-language]");
  const description = document.querySelector('meta[name="description"]');
  const textElements = document.querySelectorAll("[data-i18n]");
  const labeledElements = document.querySelectorAll("[data-i18n-label]");
  const previewImages = document.querySelectorAll("[data-preview]");
  const legalLinks = document.querySelectorAll("[data-legal-link]");
  const releaseDialog = document.querySelector("[data-release-dialog]");
  const legalDirectories = { en: "", es: "es/", pt: "pt-br/", tr: "tr/" };
  const preferenceKey = "shortflick.site.language";

  function supportedLanguage(value) {
    if (!value) return null;
    const language = value.trim().toLowerCase().split(/[-_]/)[0];
    return Object.hasOwn(translations, language) ? language : null;
  }

  function rememberedLanguage() {
    try {
      return supportedLanguage(window.localStorage.getItem(preferenceKey));
    } catch {
      return null;
    }
  }

  function applyLanguage(language) {
    const messages = translations[language];
    document.documentElement.lang = messages.htmlLang;
    document.title = messages.title;
    description?.setAttribute("content", messages.heroBody);

    for (const node of textElements) {
      const message = messages[node.dataset.i18n];
      if (typeof message === "string") node.textContent = message;
    }
    for (const node of labeledElements) {
      const message = messages[node.dataset.i18nLabel];
      if (typeof message === "string") node.setAttribute("aria-label", message);
    }
    const previewLanguage = language === "tr" ? "tr" : "en";
    for (const image of previewImages) {
      image.alt = messages[image.dataset.i18nAlt];
      const source = `assets/preview/${previewLanguage}-${image.dataset.preview}.jpg`;
      if (image.getAttribute("src") !== source) image.setAttribute("src", source);
    }
    for (const link of legalLinks) {
      link.href = `${legalDirectories[language]}${link.dataset.legalLink}.html`;
    }

    if (selector) {
      const option = Array.from(selector.options).find(
        (item) => supportedLanguage(item.value) === language,
      );
      if (option) selector.value = option.value;
    }
  }

  const requested = supportedLanguage(
    new URLSearchParams(window.location.search).get("lang"),
  );
  const browserLanguage = supportedLanguage(window.navigator.language);
  applyLanguage(requested ?? rememberedLanguage() ?? browserLanguage ?? "en");

  selector?.addEventListener("change", () => {
    const language = supportedLanguage(selector.value);
    if (!language) return;
    applyLanguage(language);

    try {
      window.localStorage.setItem(preferenceKey, language);
    } catch {
      // Local files and private browser sessions can disable browser storage.
    }

    try {
      const url = new URL(window.location.href);
      url.searchParams.set("lang", language);
      window.history.replaceState(window.history.state, "", url);
    } catch {
      // The language still applies when a local file cannot change its query.
    }
  });

  if (typeof releaseDialog?.showModal === "function") {
    for (const trigger of document.querySelectorAll("[data-release-trigger]")) {
      trigger.addEventListener("click", (event) => {
        event.preventDefault();
        if (releaseDialog.open) return;
        trigger.focus({ preventScroll: true });
        releaseDialog.showModal();
      });
    }
  }
})();
