// Site copy in pt-BR and English. Voice of the app: short lines, no exclamation, no emoji,
// buttons start with a verb (docs/design/app-design-system.md).

export type Lang = "pt" | "en";

export const CONTACT_EMAIL = "contact@hardtosubmit.com";

/** Where each page lives in each language. The privacy URLs go to Garmin and never change (#159). */
export const routes = {
  home: { pt: "/", en: "/en/" },
  privacy: { pt: "/privacidade", en: "/privacy" },
  support: { pt: "/suporte", en: "/en/support" },
} as const;

export type Page = keyof typeof routes;

export const copy = {
  pt: {
    htmlLang: "pt-BR",
    description:
      "App de iPhone para a preparação física do jiu-jitsu. Registre série por série; cada série vira XP, nível, patente e atributos.",
    nav: { privacy: "Privacidade", support: "Suporte", switchLabel: "English" },
    soon: "Em breve na App Store",
    hero: {
      image: "/screens/home.png",
      imageAlt: "Tela inicial com patente, XP, a Batalha e o treino em andamento",
      title: ["Treine.", "Não bata."],
      lead: "Preparação física para jiu-jitsu, série por série. Cada série concluída vira XP, nível, patente e atributos.",
    },
    how: {
      label: "Como funciona",
      items: [
        {
          title: "Temporadas e arcos",
          body: "Organize o ano em temporadas. Cada arco tem seus treinos e semanas e libera o próximo quando termina. A Manutenção fica sempre à mão.",
        },
        {
          title: "Treino ativo",
          body: "Carga e repetições de cada série, o que você fez da última vez e o timer de descanso com aviso. Rápido antes de ser bonito.",
        },
        {
          title: "Patentes",
          body: "Cada série dá XP. O XP sobe o nível, e o nível sobe a patente: de Recruta a Herói de Guerra. No nível 100 vem o prestígio.",
        },
        {
          title: "Atributos",
          body: "Cada bloco do treino alimenta os seus: força, explosão, gás, core e mobilidade. Veja onde você está forte e onde falta.",
        },
      ],
    },
    ranks: {
      label: "Patentes",
      list: [
        ["E", "Recruta", "1"],
        ["D", "Soldado", "5"],
        ["C", "Cabo", "10"],
        ["B", "Sargento", "15"],
        ["A", "Tenente", "22"],
        ["S", "Comandante", "30"],
        ["S+", "Major", "40"],
        ["SS", "Coronel", "52"],
        ["SS+", "General", "66"],
        ["H", "Herói de Guerra", "82"],
      ],
      levelLabel: "Nível",
      prestige: {
        title: "Prestígio",
        body: "Ao completar o nível 99, o atleta ganha uma estrela de prestígio e recomeça como Recruta. Não há limite de voltas.",
      },
    },
    attributes: {
      label: "Atributos",
      list: [
        ["FOR", "Força"],
        ["EXP", "Explosão"],
        ["GÁS", "Resistência"],
        ["COR", "Core"],
        ["MOB", "Mobilidade"],
      ],
    },
    screens: {
      label: "No app",
      items: [
        { src: "/screens/workout.png", alt: "Treino ativo com séries, cargas e repetições" },
        { src: "/screens/arcs.png", alt: "Arcos da temporada em ordem" },
        { src: "/screens/profile.png", alt: "Perfil com patente, nível e páginas da conta" },
      ],
    },
    more: {
      label: "Mais",
      items: [
        ["Limite Quebrado", "Recorde pessoal marcado na hora."],
        ["Sequência", "Semanas seguidas batendo a meta."],
        ["A Batalha", "A competição que fecha a temporada."],
        ["Offline", "Registra sem sinal e sincroniza depois."],
      ],
    },
    integrations: {
      label: "Integrações",
      body: "Garmin, em breve: corridas e outras atividades do relógio entram no diário e dão XP.",
    },
    closing: "Lembre do objetivo.",
    footer: { rights: "Hard To Submit", contact: "Contato" },
  },
  en: {
    htmlLang: "en",
    description:
      "iPhone app for jiu-jitsu strength and conditioning. Log every set; each set becomes XP, level, rank and attributes.",
    nav: { privacy: "Privacy", support: "Support", switchLabel: "Português" },
    soon: "Coming soon to the App Store",
    hero: {
      image: "/screens/home.png",
      imageAlt: "Home screen with rank, XP, the Battle and the workout in progress",
      title: ["Train.", "Never tap."],
      lead: "Strength and conditioning for jiu-jitsu, set by set. Every completed set becomes XP, level, rank and attributes.",
    },
    how: {
      label: "How it works",
      items: [
        {
          title: "Seasons and arcs",
          body: "Plan the year in seasons. Each arc has its workouts and weeks and unlocks the next when it ends. Maintenance is always at hand.",
        },
        {
          title: "Active workout",
          body: "Load and reps for every set, what you did last time and a rest timer that tells you when to go. Fast before pretty.",
        },
        {
          title: "Ranks",
          body: "Every set gives XP. XP raises your level, and your level raises your rank: from Recruit to War Hero. At level 100 comes prestige.",
        },
        {
          title: "Attributes",
          body: "Each block of the workout feeds its own: strength, power, conditioning, core and mobility. See where you are strong and where you fall short.",
        },
      ],
    },
    ranks: {
      label: "Ranks",
      list: [
        ["E", "Recruit", "1"],
        ["D", "Private", "5"],
        ["C", "Corporal", "10"],
        ["B", "Sergeant", "15"],
        ["A", "Lieutenant", "22"],
        ["S", "Commander", "30"],
        ["S+", "Major", "40"],
        ["SS", "Colonel", "52"],
        ["SS+", "General", "66"],
        ["H", "War Hero", "82"],
      ],
      levelLabel: "Level",
      prestige: {
        title: "Prestige",
        body: "Complete level 99 and you earn a prestige star and start again as a Recruit. There is no limit to the laps.",
      },
    },
    attributes: {
      label: "Attributes",
      list: [
        ["STR", "Strength"],
        ["PWR", "Power"],
        ["GAS", "Conditioning"],
        ["COR", "Core"],
        ["MOB", "Mobility"],
      ],
    },
    screens: {
      label: "In the app",
      items: [
        { src: "/screens/workout.png", alt: "Active workout with sets, loads and reps" },
        { src: "/screens/arcs.png", alt: "The season's arcs in order" },
        { src: "/screens/profile.png", alt: "Profile with rank, level and account pages" },
      ],
    },
    more: {
      label: "More",
      items: [
        ["Limit Broken", "Personal records, marked as they happen."],
        ["Streak", "Weeks in a row hitting your goal."],
        ["The Battle", "The competition that closes the season."],
        ["Offline", "Logs without signal and syncs later."],
      ],
    },
    integrations: {
      label: "Integrations",
      body: "Garmin, coming soon: runs and other watch activities land in your log and give XP.",
    },
    closing: "Remember the goal.",
    footer: { rights: "Hard To Submit", contact: "Contact" },
  },
} as const;
