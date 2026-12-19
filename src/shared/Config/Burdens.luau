--!strict
-- Brzemiona (04_Rzemioslo_i_Postac.md §1b). ID i zasady; teksty w Config/Strings.Burdens.
-- Efekty (liczby) dopiszemy, gdy powstaną systemy, których dotyczą.

local LIST = {
	"BrittleBones",
	"ShortBreath",
	"AbyssalBlood",
	"Ravenous",
	"CloudedEyes",
	"Misfortune",
	"HotBlood",
	"HeavyHand",
	"GlassJaw",
	"LoneWolf",
	"FragileMind",
	"Branded",
}

local VALID: { [string]: boolean } = {}
for _, id in LIST do
	VALID[id] = true
end

return table.freeze({
	List = table.freeze(LIST),
	Valid = table.freeze(VALID),
	MIN = 1,
	MAX = 3,
	XP_PER_EXTRA = 0.05, -- +5% XP za każde Brzemię ponad pierwsze
})
