// Arquivo gerado, não editar.
// Fonte: packages/design-tokens/app-tokens.json (v2). Rode `pnpm sync:shared`.
// swift-format-ignore-file

import CoreGraphics
import SwiftUI

/// Cores do app. Use `Color.hts.<nome>`.
public struct HTSColors: Sendable {
    /// Fundo de toda tela.
    public let background = Color(.sRGB, red: 0.043, green: 0.043, blue: 0.059) // #0B0B0F
    /// Cards.
    public let surface = Color(.sRGB, red: 0.106, green: 0.106, blue: 0.125) // #1B1B20
    /// Sobre `surface` ou `background`: botão secundário, botão de ícone, campo, chip.
    public let surfaceRaised = Color(.sRGB, red: 0.169, green: 0.169, blue: 0.196) // #2B2B32
    /// Borda fina de card e divisor, azulada. Decorativa.
    public let line = Color(.sRGB, red: 0.137, green: 0.169, blue: 0.251) // #232B40
    /// Contorno de controle vazio, como o check de série.
    public let lineStrong = Color(.sRGB, red: 0.353, green: 0.353, blue: 0.396) // #5A5A65
    /// Trilho de anel e barra, ponto vazio do calendário.
    public let track = Color(.sRGB, red: 0.227, green: 0.227, blue: 0.263) // #3A3A43
    /// Cor principal (azul): botão principal, progresso, item selecionado, aba ativa.
    public let primary = Color(.sRGB, red: 0.231, green: 0.51, blue: 0.965) // #3B82F6
    /// Texto e ícone sobre `primary`.
    public let onPrimary = Color(.sRGB, red: 0.043, green: 0.043, blue: 0.059) // #0B0B0F
    /// Texto principal.
    public let text = Color(.sRGB, red: 0.949, green: 0.957, blue: 0.973) // #F2F4F8
    /// Texto de apoio (6:1 ou mais sobre `surface`).
    public let secondary = Color(.sRGB, red: 0.639, green: 0.639, blue: 0.682) // #A3A3AE
    /// Placeholder, chevron e ícone discreto (4.5:1 ou mais sobre `surface`).
    public let tertiary = Color(.sRGB, red: 0.522, green: 0.522, blue: 0.569) // #858591
    /// Só erro e exclusão. Nunca destaque.
    public let danger = Color(.sRGB, red: 1, green: 0.42, blue: 0.388) // #FF6B63
    /// Verde: só a borda e o check do card de refeição concluída (ADR 0049).
    public let success = Color(.sRGB, red: 0.133, green: 0.773, blue: 0.369) // #22C55E
    /// Fundo do card de refeição concluída (ADR 0049).
    public let successSurface = Color(.sRGB, red: 0.071, green: 0.149, blue: 0.106) // #12261B
    /// Azul do Garmin: botão Conectar Garmin e selo das atividades importadas.
    public let garmin = Color(.sRGB, red: 0, green: 0.486, blue: 0.765) // #007CC3
    /// Texto sobre `garmin`.
    public let onGarmin = Color(.sRGB, red: 1, green: 1, blue: 1) // #FFFFFF
    /// Borda de campeonato com ouro.
    public let podiumGold = Color(.sRGB, red: 0.98, green: 0.8, blue: 0.082) // #FACC15
    /// Borda de campeonato com prata.
    public let podiumSilver = Color(.sRGB, red: 0.612, green: 0.639, blue: 0.686) // #9CA3AF
    /// Borda de campeonato com bronze.
    public let podiumBronze = Color(.sRGB, red: 0.804, green: 0.498, blue: 0.196) // #CD7F32
    /// Selo do rank E.
    public let rankE = Color(.sRGB, red: 0.612, green: 0.639, blue: 0.686) // #9CA3AF
    /// Selo do rank D.
    public let rankD = Color(.sRGB, red: 0.29, green: 0.871, blue: 0.502) // #4ADE80
    /// Selo do rank C. Verde-água, longe do azul de `primary` e do Garmin.
    public let rankC = Color(.sRGB, red: 0.176, green: 0.831, blue: 0.749) // #2DD4BF
    /// Selo do rank B.
    public let rankB = Color(.sRGB, red: 0.655, green: 0.545, blue: 0.98) // #A78BFA
    /// Selo do rank A.
    public let rankA = Color(.sRGB, red: 0.984, green: 0.573, blue: 0.235) // #FB923C
    /// Selo do rank S.
    public let rankS = Color(.sRGB, red: 0.98, green: 0.8, blue: 0.082) // #FACC15
    /// Fundo da janela de nível (ADR 0048).
    public let window = Color(.sRGB, red: 0.063, green: 0.094, blue: 0.149) // #101826
}

extension Color {
    public static let hts = HTSColors()
}

/// Espaçamentos em pt (base de 4).
public enum HTSSpacing {
    /// Entre título e legenda colados.
    public static let space1: CGFloat = 4
    /// Entre ícone e rótulo.
    public static let space2: CGFloat = 8
    /// Entre cards da grade e linhas relacionadas.
    public static let space3: CGFloat = 12
    /// Entre blocos de um card.
    public static let space4: CGFloat = 16
    /// Margem lateral e padding de card.
    public static let space5: CGFloat = 20
    /// Entre grupos.
    public static let space6: CGFloat = 24
    /// Entre seções de uma tela.
    public static let space7: CGFloat = 28
    /// Respiro grande.
    public static let space8: CGFloat = 32
}

/// Raios de canto, em pt.
public enum HTSRadius {
    /// Quadrado pequeno de calendário.
    public static let sm: CGFloat = 8
    /// Campo, rank.
    public static let md: CGFloat = 14
    /// Card.
    public static let lg: CGFloat = 26
    /// Raio do brilho. Só na janela de nível (ADR 0048).
    public static let glow: CGFloat = 24
    /// Brilho do número, do rótulo e da borda por dentro. Só na janela de nível (ADR 0048).
    public static let glowInner: CGFloat = 12
}

/// Espessuras de traço, em pt.
public enum HTSStroke {
    /// Borda de card e divisor.
    public static let hair: CGFloat = 1
    /// Linha de gráfico.
    public static let rule: CGFloat = 2
    /// Barra e anel de progresso.
    public static let bar: CGFloat = 4
}

/// Opacidades.
public enum HTSOpacity {
    /// Item ainda não liberado.
    public static let next: CGFloat = 0.55
    /// `background` sobre a foto fora da moldura, no recorte.
    public static let scrim: CGFloat = 0.7
    /// Rank ainda não alcançado.
    public static let locked: CGFloat = 0.4
    /// Área do radar de atributos.
    public static let radar: CGFloat = 0.15
    /// Fundo do selo do rank, na cor do rank.
    public static let rankFill: CGFloat = 0.18
    /// Brilho da borda e do número. Só na janela de nível (ADR 0048).
    public static let glow: CGFloat = 0.5
    /// Clarão atrás da janela de nível (ADR 0048).
    public static let glowSoft: CGFloat = 0.16
}

/// Estilo de texto na fonte do sistema. `lineHeight` e `tracking` em pt.
public struct HTSTextStyle: Sendable, Hashable {
    public let name: String
    public let size: CGFloat
    public let weight: Int
    public let lineHeight: CGFloat
    public let tracking: CGFloat
}

extension HTSTextStyle {
    /// Nível novo na janela de nível.
    public static let uiMark = HTSTextStyle(name: "ui-mark", size: 80, weight: 700, lineHeight: 80, tracking: 0)
    /// Número em destaque: descanso, nível, XP ganho.
    public static let uiDisplay = HTSTextStyle(name: "ui-display", size: 48, weight: 600, lineHeight: 50.4, tracking: -0.96)
    /// Título de tela.
    public static let uiTitle = HTSTextStyle(name: "ui-title", size: 32, weight: 700, lineHeight: 36.8, tracking: -0.32)
    /// Título de card e de exercício.
    public static let uiSection = HTSTextStyle(name: "ui-section", size: 20, weight: 600, lineHeight: 24, tracking: -0.2)
    /// Textos e linhas de lista.
    public static let body = HTSTextStyle(name: "body", size: 16, weight: 400, lineHeight: 22, tracking: 0)
    /// Botão e item em destaque.
    public static let bodyStrong = HTSTextStyle(name: "body-strong", size: 16, weight: 600, lineHeight: 22, tracking: 0)
    /// Apoio, em `secondary`.
    public static let caption = HTSTextStyle(name: "caption", size: 14, weight: 400, lineHeight: 19, tracking: 0)
    /// Valor em card.
    public static let data = HTSTextStyle(name: "data", size: 22, weight: 600, lineHeight: 26.4, tracking: 0)
    /// Valor em linha e em campo.
    public static let dataSm = HTSTextStyle(name: "data-sm", size: 15, weight: 500, lineHeight: 20, tracking: 0)
    /// Rótulo curto em `secondary`. Nunca em caixa alta.
    public static let label = HTSTextStyle(name: "label", size: 13, weight: 500, lineHeight: 18, tracking: 0)

    public static let all: [HTSTextStyle] = [.uiMark, .uiDisplay, .uiTitle, .uiSection, .body, .bodyStrong, .caption, .data, .dataSm, .label]
}
