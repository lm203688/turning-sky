extends RefCounted
# The Turning Sky — midnight observatory, warm brass, starlight, chapter tints.

const SKY_DEEP := Color("#050A14")
const SKY := Color("#08101F")
const SKY_MID := Color("#13233D")
const INK := Color("#0B1524")
const BRASS := Color("#D7A545")
const BRASS_DEEP := Color("#8B5E24")
const BRASS_LIGHT := Color("#F6D88C")
const STAR := Color("#F8EBCB")
const PAPER := Color("#F7EFD9")
const PAPER_ALT := Color("#EDE0C2")
const MUTED := Color("#9FB1C4")
const MUTED_DARK := Color("#5D7188")
const CYAN := Color("#75D7D7")
const EMBER := Color("#E06A42")
const VIOLET := Color("#9B84D4")
const GREEN := Color("#8BD8A5")
const LINE := Color("#B99A62")

const HC_BG := Color("#000000")
const HC_PANEL := Color("#0B0B0B")
const HC_TEXT := Color("#FFFFFF")
const HC_ACCENT := Color("#FFE14D")
const HC_CYAN := Color("#55E6FF")

# top, bottom, ring_body, accent, glow, panel_tint
const CHAPTER_THEMES := [
	[Color("#091426"), Color("#1A2740"), Color("#C89A4A"), Color("#F2B35A"), Color("#FFD98A"), Color("#132239")],
	[Color("#051622"), Color("#123449"), Color("#6BBCCB"), Color("#8DE3E6"), Color("#B9F4F4"), Color("#0D2637")],
	[Color("#18111B"), Color("#3A2420"), Color("#B97847"), Color("#F0A45C"), Color("#FFC68F"), Color("#261A1F")],
	[Color("#1D0C12"), Color("#451A1F"), Color("#D18756"), Color("#FF7E55"), Color("#FFB08F"), Color("#2B1218")],
	[Color("#0D0B1F"), Color("#251E4A"), Color("#8F7FD0"), Color("#B49BFF"), Color("#D8CBFF"), Color("#181433")],
	[Color("#06171F"), Color("#193D3B"), Color("#D6B55A"), Color("#9BE8C2"), Color("#D4FFE8"), Color("#0F2A2B")],
]


static func theme(chapter: int) -> Array:
	return CHAPTER_THEMES[clampi(chapter, 0, CHAPTER_THEMES.size() - 1)]


static func bg(hc: bool) -> Color:
	return HC_BG if hc else SKY


static func panel(hc: bool) -> Color:
	return HC_PANEL if hc else PAPER


static func panel_alt(hc: bool) -> Color:
	return Color("#151515") if hc else PAPER_ALT


static func text(hc: bool) -> Color:
	return HC_TEXT if hc else INK


static func text_on_dark(hc: bool) -> Color:
	return HC_TEXT if hc else STAR


static func muted(hc: bool) -> Color:
	return Color("#DDDDDD") if hc else MUTED


static func line(hc: bool) -> Color:
	return Color("#FFFFFF") if hc else LINE


static func accent(hc: bool) -> Color:
	return HC_ACCENT if hc else BRASS


static func highlight(hc: bool) -> Color:
	return HC_CYAN if hc else CYAN


static func chapter_accent(chapter: int, hc: bool) -> Color:
	if hc:
		return HC_ACCENT
	return theme(chapter)[3]


static func chapter_ring(chapter: int, hc: bool) -> Color:
	if hc:
		return Color("#FFE14D")
	return theme(chapter)[2]


static func chapter_top(chapter: int, hc: bool) -> Color:
	if hc:
		return HC_BG
	return theme(chapter)[0]


static func chapter_bottom(chapter: int, hc: bool) -> Color:
	if hc:
		return HC_BG
	return theme(chapter)[1]
