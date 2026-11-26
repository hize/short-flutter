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
        "Explore by genre or search for a title. Swipe through Recommend to find your next series.",
      featureSaveTitle: "Continue where you left off",
      featureSaveBody:
        "Save favorites to My list. Your watch history and last selected episode stay on your device.",
      featureLanguageTitle: "Make it yours",
      featureLanguageBody:
        "Switch between English, Spanish and Brazilian Portuguese, and choose light or dark mode.",
      downloadTitle: "Get ShortFlick.",
      downloadBody:
        "Download the Android APK or try ShortFlick in the iOS Simulator.",
      androidNote: "Android 7.0 or later",
      iosCta: "Download iOS Simulator build",
      iosNote: "Requires Xcode on a Mac",
      installationTitle: "How do I install it?",
      installAndroid:
        "Android: Open the APK on your device and follow the installation prompts.",
      installIos:
        "iOS Simulator: Unzip the download and drag Runner.app into a running Simulator on your Mac.",
      watchTitle: "How do episode unlocks work?",
      watchBody:
        "Episodes 1–6 are free to watch. Starting with episode 7, a short ad unlocks each next episode.",
      footerLinks: "Footer links",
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
        "Explora por género o busca un título. Desliza en Para ti para descubrir tu próxima serie.",
      featureSaveTitle: "Continúa donde lo dejaste",
      featureSaveBody:
        "Guarda tus favoritas en Mi lista. Tu dispositivo guarda tu historial y el último episodio que seleccionaste.",
      featureLanguageTitle: "Hazla tuya",
      featureLanguageBody:
        "Elige entre inglés, español y portugués de Brasil, y cambia entre el modo claro y el oscuro.",
      downloadTitle: "Descarga ShortFlick.",
      downloadBody:
        "Descarga el APK de Android o prueba ShortFlick en el simulador de iOS.",
      androidNote: "Android 7.0 o posterior",
      iosCta: "Descargar para el simulador de iOS",
      iosNote: "Requiere Xcode en una Mac",
      installationTitle: "¿Cómo la instalo?",
      installAndroid:
        "Android: abre el APK en tu dispositivo y sigue las instrucciones de instalación.",
      installIos:
        "Simulador de iOS: descomprime la descarga y arrastra Runner.app a un simulador abierto en tu Mac.",
      watchTitle: "¿Cómo desbloqueo los episodios?",
      watchBody:
        "Los episodios del 1 al 6 son gratuitos. A partir del episodio 7, mira un anuncio breve para desbloquear cada episodio.",
      footerLinks: "Enlaces del pie de página",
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
        "Explore por gênero ou busque um título. Deslize em Para você para descobrir sua próxima série.",
      featureSaveTitle: "Continue de onde parou",
      featureSaveBody:
        "Salve suas favoritas em Minha lista. Seu histórico e o último episódio que você selecionou ficam no seu dispositivo.",
      featureLanguageTitle: "Deixe o app do seu jeito",
      featureLanguageBody:
        "Escolha entre inglês, espanhol e português do Brasil e alterne entre os modos claro e escuro.",
      downloadTitle: "Baixe o ShortFlick.",
      downloadBody:
        "Baixe o APK para Android ou experimente o ShortFlick no Simulador do iOS.",
      androidNote: "Android 7.0 ou posterior",
      iosCta: "Baixar para o Simulador do iOS",
      iosNote: "Requer o Xcode em um Mac",
      installationTitle: "Como faço para instalar?",
      installAndroid:
        "Android: abra o APK no seu dispositivo e siga as instruções de instalação.",
      installIos:
        "Simulador do iOS: descompacte o arquivo e arraste Runner.app para um Simulador aberto no seu Mac.",
      watchTitle: "Como desbloqueio os episódios?",
      watchBody:
        "Os episódios de 1 a 6 são gratuitos. A partir do episódio 7, assista a um anúncio breve para desbloquear cada episódio.",
      footerLinks: "Links do rodapé",
    },
  };

  const selector = document.querySelector("[data-language]");
  const description = document.querySelector('meta[name="description"]');
  const textElements = document.querySelectorAll("[data-i18n]");
  const labeledElements = document.querySelectorAll("[data-i18n-label]");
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
  applyLanguage(requested ?? rememberedLanguage() ?? "en");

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
})();
