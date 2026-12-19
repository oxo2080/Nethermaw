--!strict
-- WYGENEROWANE przez assets/traits/traitgen.js — nie edytować ręcznie.
-- Modele 3D cech ras, linii i wariantów + całe głowy 3D: szablony MeshPart w ReplicatedStorage/Assets/Traits/Trait_<mesh>.
-- part = część R6, key = klucz koloru (Looks.FeatureColors, warianty nadpisują; eye / eyeGlow / accent = kolor oczu / włosów gracza),
-- offset = środek siatki względem środka części (study), thin = cienka błona (lekko przezroczysta),
-- striped = jest wersja <mesh>_Striped (wariant Striped).
-- Heads: głowa zamiast ludzkiej (bez twarzy i włosów) — base + po jednej opcji z każdego slotu (appearance.headParts[i] = numer opcji).
export type TraitMesh = { mesh: string, part: string, key: string, offset: Vector3, thin: boolean?, striped: boolean? }
export type HeadOption = { id: string, meshes: { TraitMesh } }
export type HeadSlot = { id: string, options: { HeadOption } }
export type Head = { base: { TraitMesh }, slots: { HeadSlot } }

local Traits: { [string]: { TraitMesh } } = {
	Lupine = {
		{ mesh = "Lupine_1", part = "Head", key = "fur", offset = Vector3.new(0, 0.8991, 0.06), striped = true },
		{
			mesh = "Lupine_2",
			part = "Torso",
			key = "fur",
			offset = Vector3.new(0.0149, -0.8442, 1.3113),
			striped = true,
		},
	},
	Feline = {
		{ mesh = "Feline_1", part = "Head", key = "fur", offset = Vector3.new(0, 0.7698, 0.03), striped = true },
		{
			mesh = "Feline_2",
			part = "Torso",
			key = "fur",
			offset = Vector3.new(0.0828, 0.0285, 1.1898),
			striped = true,
		},
	},
	Ursine = {
		{ mesh = "Ursine_1", part = "Head", key = "fur", offset = Vector3.new(0, 0.76, -0.0131), striped = true },
		{ mesh = "Ursine_2", part = "Torso", key = "fur", offset = Vector3.new(0.0129, 0.205, 0.2118), striped = true },
	},
	Reptilian = {
		{ mesh = "Reptilian_1", part = "Torso", key = "scale", offset = Vector3.new(0, -1.2219, 1.9106) },
	},
	Avian = {
		{
			mesh = "Avian_1",
			part = "Torso",
			key = "feather",
			offset = Vector3.new(-0.0119, -0.7151, 1.0166),
			striped = true,
		},
		{
			mesh = "Avian_2",
			part = "Left Arm",
			key = "feather",
			offset = Vector3.new(-0.6022, -0.4428, 0.7741),
			striped = true,
		},
		{
			mesh = "Avian_3",
			part = "Right Arm",
			key = "feather",
			offset = Vector3.new(0.6022, -0.4428, 0.7741),
			striped = true,
		},
	},
	Beetle = {
		{ mesh = "Beetle_1", part = "Torso", key = "chitin", offset = Vector3.new(0, 0.2056, 0.5006) },
		{ mesh = "Beetle_2", part = "Left Arm", key = "chitin", offset = Vector3.new(-0.0579, 0.9711, 0) },
		{ mesh = "Beetle_3", part = "Right Arm", key = "chitin", offset = Vector3.new(0.0579, 0.9711, 0) },
	},
	Mantis = {
		{ mesh = "Mantis_1", part = "Left Arm", key = "chitin", offset = Vector3.new(-0.2388, -0.7038, -0.3761) },
		{ mesh = "Mantis_2", part = "Right Arm", key = "chitin", offset = Vector3.new(0.2388, -0.6649, -0.3761) },
	},
	Spider = {
		{ mesh = "Spider_1", part = "Torso", key = "chitin", offset = Vector3.new(-0.0008, 0.5675, 0.953) },
	},
	Moth = {
		{ mesh = "Moth_1", part = "Torso", key = "wing", offset = Vector3.new(0, 0.5648, 1.1292), thin = true },
		{ mesh = "Moth_2", part = "Torso", key = "pupil", offset = Vector3.new(0, 1.3247, 1.2858) },
		{ mesh = "Moth_3", part = "Torso", key = "eye", offset = Vector3.new(0, 1.3247, 1.2858) },
	},
	Tideborn = {
		{ mesh = "Tideborn_1", part = "Head", key = "fin", offset = Vector3.new(0, 0.158, 0.4538), thin = true },
		{ mesh = "Tideborn_2", part = "Torso", key = "fin", offset = Vector3.new(0, 0.365, 0.8126), thin = true },
		{
			mesh = "Tideborn_3",
			part = "Left Arm",
			key = "fin",
			offset = Vector3.new(-0.6945, -0.42, 0.2116),
			thin = true,
		},
		{
			mesh = "Tideborn_4",
			part = "Right Arm",
			key = "fin",
			offset = Vector3.new(0.6945, -0.42, 0.2116),
			thin = true,
		},
	},
	Mycelian = {
		{ mesh = "Mycelian_1", part = "Head", key = "cap", offset = Vector3.new(0, 0.7053, 0.02) },
		{ mesh = "Mycelian_2", part = "Head", key = "capGill", offset = Vector3.new(0, 0.3631, 0.02) },
		{ mesh = "Mycelian_3", part = "Head", key = "capSpots", offset = Vector3.new(0.0691, 0.866, 0.1768) },
		{ mesh = "Mycelian_4", part = "Torso", key = "capGill", offset = Vector3.new(-0.6653, 1.1404, 0.124) },
		{ mesh = "Mycelian_5", part = "Torso", key = "cap", offset = Vector3.new(-0.0179, 0.5482, 0.2812) },
	},
	Florakin = {
		{ mesh = "Florakin_1", part = "Head", key = "leaf", offset = Vector3.new(0, 0.7355, 0.4858) },
		{ mesh = "Florakin_2", part = "Head", key = "flower", offset = Vector3.new(0.7241, 0.4129, -0.2626) },
		{ mesh = "Florakin_3", part = "Head", key = "flowerCore", offset = Vector3.new(0.6853, 0.406, -0.2549) },
		{ mesh = "Florakin_4", part = "Right Arm", key = "leaf", offset = Vector3.new(-0.0296, -0.0252, 0.0941) },
	},
	Crystalkin = {
		{ mesh = "Crystalkin_1", part = "Torso", key = "crystal", offset = Vector3.new(0, 1.0624, 0.4219) },
		{ mesh = "Crystalkin_2", part = "Left Arm", key = "crystal", offset = Vector3.new(-0.6692, 0.3504, 0.113) },
	},
	Stoneheart = {
		{ mesh = "Stoneheart_1", part = "Torso", key = "heartstone", offset = Vector3.new(-0.0045, 0.4575, -0.2952) },
		{ mesh = "Stoneheart_2", part = "Torso", key = "stone", offset = Vector3.new(-0.0005, 0.4923, -0.1273) },
	},
	Spined = {
		{ mesh = "Spined_1", part = "Left Arm", key = "chitin", offset = Vector3.new(-0.6467, -0.3259, 0.4164) },
		{ mesh = "Spined_2", part = "Right Arm", key = "chitin", offset = Vector3.new(0.6467, -0.3259, 0.4164) },
	},
	Pearlscale = {
		{ mesh = "Pearlscale_1", part = "Torso", key = "pearl", offset = Vector3.new(0, 0.5674, 0.3467) },
		{ mesh = "Pearlscale_2", part = "Head", key = "pearl", offset = Vector3.new(0, -0.29, -0.259) },
	},
	Capcrown = {
		{ mesh = "Capcrown_1", part = "Head", key = "capGill", offset = Vector3.new(-0.0964, 1.198, 0.0857) },
		{ mesh = "Capcrown_2", part = "Head", key = "cap", offset = Vector3.new(-0.0483, 1.4346, 0.0571) },
	},
	Moldling = {
		{ mesh = "Moldling_1", part = "Head", key = "capSpots", offset = Vector3.new(0.001, 0.0143, 0.0788) },
		{ mesh = "Moldling_2", part = "Torso", key = "capSpots", offset = Vector3.new(-0.0067, 0.6253, 0.3903) },
	},
	Mossback = {
		{ mesh = "Mossback_1", part = "Torso", key = "moss", offset = Vector3.new(0.0253, 0.4448, 0.1692) },
	},
	Bloomed = {
		{ mesh = "Bloomed_1", part = "Head", key = "flower", offset = Vector3.new(-0.0422, 0.5362, 0.184) },
		{ mesh = "Bloomed_2", part = "Head", key = "flowerCore", offset = Vector3.new(-0.0291, 0.5127, 0.2014) },
		{ mesh = "Bloomed_3", part = "Right Arm", key = "flower", offset = Vector3.new(-0.0083, -0.014, -0.0169) },
		{ mesh = "Bloomed_4", part = "Right Arm", key = "flowerCore", offset = Vector3.new(0.0073, -0.0154, -0.0452) },
	},
}

local Heads: { [string]: Head } = {
	Mantis = {
		base = {
			{ mesh = "H_Mantis_Base_1", part = "Head", key = "chitin", offset = Vector3.new(0, 0.085, 0.0072) },
			{ mesh = "H_Mantis_Base_2", part = "Head", key = "eye", offset = Vector3.new(0, 0.52, -0.24) },
		},
		slots = {
			{
				id = "Eyes",
				options = {
					{
						id = "Bulbous",
						meshes = {
							{
								mesh = "H_Mantis_EyesBulbous_1",
								part = "Head",
								key = "eye",
								offset = Vector3.new(0, 0.43, -0.08),
							},
							{
								mesh = "H_Mantis_EyesBulbous_2",
								part = "Head",
								key = "pupil",
								offset = Vector3.new(0, 0.43, -0.3146),
							},
						},
					},
					{
						id = "Coned",
						meshes = {
							{
								mesh = "H_Mantis_EyesConed_1",
								part = "Head",
								key = "eye",
								offset = Vector3.new(0, 0.42, -0.08),
							},
							{
								mesh = "H_Mantis_EyesConed_2",
								part = "Head",
								key = "chitin",
								offset = Vector3.new(0.0009, 0.7452, -0.07),
							},
							{
								mesh = "H_Mantis_EyesConed_3",
								part = "Head",
								key = "pupil",
								offset = Vector3.new(0, 0.3993, -0.2868),
							},
						},
					},
					{
						id = "Narrow",
						meshes = {
							{
								mesh = "H_Mantis_EyesNarrow_1",
								part = "Head",
								key = "eye",
								offset = Vector3.new(0, 0.4, -0.12),
							},
							{
								mesh = "H_Mantis_EyesNarrow_2",
								part = "Head",
								key = "pupil",
								offset = Vector3.new(0, 0.37, -0.3192),
							},
						},
					},
					{
						id = "Hooded",
						meshes = {
							{
								mesh = "H_Mantis_EyesHooded_1",
								part = "Head",
								key = "eye",
								offset = Vector3.new(0, 0.41, -0.08),
							},
							{
								mesh = "H_Mantis_EyesHooded_2",
								part = "Head",
								key = "chitin",
								offset = Vector3.new(0, 0.6953, -0.1543),
							},
							{
								mesh = "H_Mantis_EyesHooded_3",
								part = "Head",
								key = "pupil",
								offset = Vector3.new(0, 0.3669, -0.2956),
							},
						},
					},
				},
			},
			{
				id = "Mandibles",
				options = {
					{
						id = "Hooked",
						meshes = {
							{
								mesh = "H_Mantis_MandiblesHooked_1",
								part = "Head",
								key = "chitin",
								offset = Vector3.new(0, -0.3389, -0.283),
							},
						},
					},
					{
						id = "Serrated",
						meshes = {
							{
								mesh = "H_Mantis_MandiblesSerrated_1",
								part = "Head",
								key = "chitin",
								offset = Vector3.new(0, -0.3, -0.3014),
							},
						},
					},
					{
						id = "Short",
						meshes = {
							{
								mesh = "H_Mantis_MandiblesShort_1",
								part = "Head",
								key = "chitin",
								offset = Vector3.new(0, -0.3312, -0.2667),
							},
						},
					},
					{
						id = "Crossed",
						meshes = {
							{
								mesh = "H_Mantis_MandiblesCrossed_1",
								part = "Head",
								key = "chitin",
								offset = Vector3.new(0, -0.3173, -0.3278),
							},
						},
					},
				},
			},
			{
				id = "Antennae",
				options = {
					{
						id = "Long",
						meshes = {
							{
								mesh = "H_Mantis_AntennaeLong_1",
								part = "Head",
								key = "accent",
								offset = Vector3.new(0, 0.9145, -0.1445),
							},
						},
					},
					{
						id = "Curled",
						meshes = {
							{
								mesh = "H_Mantis_AntennaeCurled_1",
								part = "Head",
								key = "accent",
								offset = Vector3.new(0, 0.4502, -0.1594),
							},
						},
					},
					{
						id = "Short",
						meshes = {
							{
								mesh = "H_Mantis_AntennaeShort_1",
								part = "Head",
								key = "accent",
								offset = Vector3.new(0, 0.583, -0.3191),
							},
						},
					},
					{
						id = "Swept",
						meshes = {
							{
								mesh = "H_Mantis_AntennaeSwept_1",
								part = "Head",
								key = "accent",
								offset = Vector3.new(0, 0.5664, 0.1945),
							},
						},
					},
				},
			},
			{
				id = "Crest",
				options = {
					{ id = "None", meshes = {} },
					{
						id = "Cone",
						meshes = {
							{
								mesh = "H_Mantis_CrestCone_1",
								part = "Head",
								key = "accent",
								offset = Vector3.new(0, 1.0267, 0.1688),
							},
						},
					},
					{
						id = "Ridge",
						meshes = {
							{
								mesh = "H_Mantis_CrestRidge_1",
								part = "Head",
								key = "accent",
								offset = Vector3.new(0, 0.6393, 0.0089),
							},
						},
					},
					{
						id = "Leaf",
						meshes = {
							{
								mesh = "H_Mantis_CrestLeaf_1",
								part = "Head",
								key = "accent",
								offset = Vector3.new(0.0454, 0.8703, 0.2383),
							},
						},
					},
				},
			},
		},
	},
	Beetle = {
		base = {
			{ mesh = "H_Beetle_Base_1", part = "Head", key = "chitin", offset = Vector3.new(0, 0.0814, -0.0308) },
			{ mesh = "H_Beetle_Base_2", part = "Head", key = "accent", offset = Vector3.new(0, -0.282, -0.6037) },
		},
		slots = {
			{
				id = "Horn",
				options = {
					{
						id = "Rhino",
						meshes = {
							{
								mesh = "H_Beetle_HornRhino_1",
								part = "Head",
								key = "accent",
								offset = Vector3.new(0, 0.3894, -0.4959),
							},
						},
					},
					{
						id = "Twin",
						meshes = {
							{
								mesh = "H_Beetle_HornTwin_1",
								part = "Head",
								key = "accent",
								offset = Vector3.new(0, 0.5741, -0.3633),
							},
						},
					},
					{
						id = "Hercules",
						meshes = {
							{
								mesh = "H_Beetle_HornHercules_1",
								part = "Head",
								key = "accent",
								offset = Vector3.new(0, 0.3357, -0.3853),
							},
						},
					},
					{ id = "None", meshes = {} },
					{
						id = "Forked",
						meshes = {
							{
								mesh = "H_Beetle_HornForked_1",
								part = "Head",
								key = "accent",
								offset = Vector3.new(0, 0.3674, -0.3397),
							},
						},
					},
					{
						id = "Goliath",
						meshes = {
							{
								mesh = "H_Beetle_HornGoliath_1",
								part = "Head",
								key = "accent",
								offset = Vector3.new(0, 0.0877, -0.564),
							},
						},
					},
					{
						id = "Atlas",
						meshes = {
							{
								mesh = "H_Beetle_HornAtlas_1",
								part = "Head",
								key = "accent",
								offset = Vector3.new(0.0048, 0.2978, -0.5325),
							},
						},
					},
				},
			},
			{
				id = "Eyes",
				options = {
					{
						id = "Round",
						meshes = {
							{
								mesh = "H_Beetle_EyesRound_1",
								part = "Head",
								key = "eye",
								offset = Vector3.new(0, 0, -0.42),
							},
							{
								mesh = "H_Beetle_EyesRound_2",
								part = "Head",
								key = "chitin",
								offset = Vector3.new(0, -0.09, -0.53),
							},
						},
					},
					{
						id = "Visor",
						meshes = {
							{
								mesh = "H_Beetle_EyesVisor_1",
								part = "Head",
								key = "eye",
								offset = Vector3.new(0, 0, -0.4976),
							},
						},
					},
					{
						id = "Compound",
						meshes = {
							{
								mesh = "H_Beetle_EyesCompound_1",
								part = "Head",
								key = "eye",
								offset = Vector3.new(0, 0, -0.36),
							},
						},
					},
					{
						id = "Divided",
						meshes = {
							{
								mesh = "H_Beetle_EyesDivided_1",
								part = "Head",
								key = "eye",
								offset = Vector3.new(0, -0.03, -0.43),
							},
						},
					},
				},
			},
			{
				id = "Mandibles",
				options = {
					{
						id = "Short",
						meshes = {
							{
								mesh = "H_Beetle_MandiblesShort_1",
								part = "Head",
								key = "chitin",
								offset = Vector3.new(0, -0.2541, -0.5605),
							},
						},
					},
					{
						id = "Stag",
						meshes = {
							{
								mesh = "H_Beetle_MandiblesStag_1",
								part = "Head",
								key = "chitin",
								offset = Vector3.new(0, -0.0894, -0.7935),
							},
						},
					},
					{ id = "None", meshes = {} },
					{
						id = "Saw",
						meshes = {
							{
								mesh = "H_Beetle_MandiblesSaw_1",
								part = "Head",
								key = "chitin",
								offset = Vector3.new(0, -0.1951, -0.8128),
							},
						},
					},
				},
			},
		},
	},
	Spider = {
		base = { { mesh = "H_Spider_Base_1", part = "Head", key = "chitin", offset = Vector3.new(0, 0.0526, 0.0149) } },
		slots = {
			{
				id = "Eyes",
				options = {
					{
						id = "Eight",
						meshes = {
							{
								mesh = "H_Spider_EyesEight_1",
								part = "Head",
								key = "eye",
								offset = Vector3.new(-0.001, 0.1672, -0.225),
							},
							{
								mesh = "H_Spider_EyesEight_2",
								part = "Head",
								key = "pupil",
								offset = Vector3.new(-0.0015, 0.1944, -0.2517),
							},
						},
					},
					{
						id = "Six",
						meshes = {
							{
								mesh = "H_Spider_EyesSix_1",
								part = "Head",
								key = "eye",
								offset = Vector3.new(0.0001, 0.1425, -0.4026),
							},
							{
								mesh = "H_Spider_EyesSix_2",
								part = "Head",
								key = "pupil",
								offset = Vector3.new(0.0001, 0.1462, -0.4417),
							},
						},
					},
					{
						id = "Hunter",
						meshes = {
							{
								mesh = "H_Spider_EyesHunter_1",
								part = "Head",
								key = "eye",
								offset = Vector3.new(-0.0008, 0.14, -0.2435),
							},
							{
								mesh = "H_Spider_EyesHunter_2",
								part = "Head",
								key = "pupil",
								offset = Vector3.new(-0.0008, 0.1557, -0.2703),
							},
						},
					},
					{
						id = "Cluster",
						meshes = {
							{
								mesh = "H_Spider_EyesCluster_1",
								part = "Head",
								key = "chitin",
								offset = Vector3.new(0, 0.48, -0.38),
							},
							{
								mesh = "H_Spider_EyesCluster_2",
								part = "Head",
								key = "eye",
								offset = Vector3.new(0, 0.5134, -0.4525),
							},
							{
								mesh = "H_Spider_EyesCluster_3",
								part = "Head",
								key = "pupil",
								offset = Vector3.new(0, 0.5276, -0.473),
							},
						},
					},
				},
			},
			{
				id = "Fangs",
				options = {
					{
						id = "Short",
						meshes = {
							{
								mesh = "H_Spider_FangsShort_1",
								part = "Head",
								key = "chitin",
								offset = Vector3.new(0, -0.2888, -0.4859),
							},
							{
								mesh = "H_Spider_FangsShort_2",
								part = "Head",
								key = "pupil",
								offset = Vector3.new(-0.001, -0.5055, -0.58),
							},
						},
					},
					{
						id = "Long",
						meshes = {
							{
								mesh = "H_Spider_FangsLong_1",
								part = "Head",
								key = "chitin",
								offset = Vector3.new(0, -0.2888, -0.4859),
							},
							{
								mesh = "H_Spider_FangsLong_2",
								part = "Head",
								key = "pupil",
								offset = Vector3.new(0, -0.55, -0.592),
							},
						},
					},
					{
						id = "Hooked",
						meshes = {
							{
								mesh = "H_Spider_FangsHooked_1",
								part = "Head",
								key = "chitin",
								offset = Vector3.new(0, -0.2888, -0.4859),
							},
							{
								mesh = "H_Spider_FangsHooked_2",
								part = "Head",
								key = "pupil",
								offset = Vector3.new(0.0038, -0.5167, -0.6207),
							},
						},
					},
					{
						id = "Palps",
						meshes = {
							{
								mesh = "H_Spider_FangsPalps_1",
								part = "Head",
								key = "chitin",
								offset = Vector3.new(0, -0.2888, -0.4995),
							},
							{
								mesh = "H_Spider_FangsPalps_2",
								part = "Head",
								key = "pupil",
								offset = Vector3.new(-0.001, -0.5055, -0.58),
							},
							{
								mesh = "H_Spider_FangsPalps_3",
								part = "Head",
								key = "accent",
								offset = Vector3.new(0.005, -0.42, -0.72),
							},
						},
					},
				},
			},
			{
				id = "Fuzz",
				options = {
					{ id = "None", meshes = {} },
					{
						id = "Tufts",
						meshes = {
							{
								mesh = "H_Spider_FuzzTufts_1",
								part = "Head",
								key = "accent",
								offset = Vector3.new(0, 0.1819, -0.3482),
							},
						},
					},
					{
						id = "Mane",
						meshes = {
							{
								mesh = "H_Spider_FuzzMane_1",
								part = "Head",
								key = "accent",
								offset = Vector3.new(-0.0021, 0.2699, 0.22),
							},
						},
					},
				},
			},
		},
	},
	Moth = {
		base = { { mesh = "H_Moth_Base_1", part = "Head", key = "wing", offset = Vector3.new(0, 0.0605, 0.0459) } },
		slots = {
			{
				id = "Antennae",
				options = {
					{
						id = "Feather",
						meshes = {
							{
								mesh = "H_Moth_AntennaeFeather_1",
								part = "Head",
								key = "accent",
								offset = Vector3.new(0, 0.8594, -0.1765),
							},
						},
					},
					{
						id = "Fern",
						meshes = {
							{
								mesh = "H_Moth_AntennaeFern_1",
								part = "Head",
								key = "accent",
								offset = Vector3.new(0, 0.8256, -0.205),
							},
						},
					},
					{
						id = "Plume",
						meshes = {
							{
								mesh = "H_Moth_AntennaePlume_1",
								part = "Head",
								key = "accent",
								offset = Vector3.new(0, 0.7154, -0.0882),
							},
						},
					},
					{
						id = "Thread",
						meshes = {
							{
								mesh = "H_Moth_AntennaeThread_1",
								part = "Head",
								key = "accent",
								offset = Vector3.new(-0.0042, 0.881, -0.2976),
							},
						},
					},
				},
			},
			{
				id = "Eyes",
				options = {
					{
						id = "Large",
						meshes = {
							{
								mesh = "H_Moth_EyesLarge_1",
								part = "Head",
								key = "eye",
								offset = Vector3.new(0, 0.1341, -0.1907),
							},
							{
								mesh = "H_Moth_EyesLarge_2",
								part = "Head",
								key = "pupil",
								offset = Vector3.new(0, 0.1368, -0.3641),
							},
						},
					},
					{
						id = "Round",
						meshes = {
							{
								mesh = "H_Moth_EyesRound_1",
								part = "Head",
								key = "eye",
								offset = Vector3.new(0, 0.1479, -0.2631),
							},
							{
								mesh = "H_Moth_EyesRound_2",
								part = "Head",
								key = "pupil",
								offset = Vector3.new(0, 0.151, -0.3784),
							},
						},
					},
					{
						id = "Small",
						meshes = {
							{
								mesh = "H_Moth_EyesSmall_1",
								part = "Head",
								key = "eye",
								offset = Vector3.new(0, 0.1767, -0.2729),
							},
							{
								mesh = "H_Moth_EyesSmall_2",
								part = "Head",
								key = "pupil",
								offset = Vector3.new(0, 0.1808, -0.3466),
							},
						},
					},
					{
						id = "Bulging",
						meshes = {
							{
								mesh = "H_Moth_EyesBulging_1",
								part = "Head",
								key = "eye",
								offset = Vector3.new(0, 0.1265, -0.1201),
							},
							{
								mesh = "H_Moth_EyesBulging_2",
								part = "Head",
								key = "pupil",
								offset = Vector3.new(0, 0.1282, -0.3405),
							},
						},
					},
				},
			},
			{
				id = "Ruff",
				options = {
					{
						id = "Fluffy",
						meshes = {
							{
								mesh = "H_Moth_RuffFluffy_1",
								part = "Head",
								key = "wing",
								offset = Vector3.new(0, -0.2122, 0.04),
							},
						},
					},
					{
						id = "Thin",
						meshes = {
							{
								mesh = "H_Moth_RuffThin_1",
								part = "Head",
								key = "wing",
								offset = Vector3.new(0, -0.2731, 0.04),
							},
						},
					},
					{ id = "None", meshes = {} },
					{
						id = "Mantle",
						meshes = {
							{
								mesh = "H_Moth_RuffMantle_1",
								part = "Head",
								key = "wing",
								offset = Vector3.new(0, -0.2373, 0.2037),
							},
						},
					},
				},
			},
		},
	},
	Reptilian = {
		base = {
			{ mesh = "H_Reptilian_Base_1", part = "Head", key = "scale", offset = Vector3.new(0, 0.0704, 0.0608) },
			{
				mesh = "H_Reptilian_Base_2",
				part = "Head",
				key = "underside",
				offset = Vector3.new(0, -0.3652, -0.0086),
			},
		},
		slots = {
			{
				id = "Snout",
				options = {
					{
						id = "Short",
						meshes = {
							{
								mesh = "H_Reptilian_SnoutShort_1",
								part = "Head",
								key = "scale",
								offset = Vector3.new(0, 0.0327, -0.4588),
							},
							{
								mesh = "H_Reptilian_SnoutShort_2",
								part = "Head",
								key = "maw",
								offset = Vector3.new(0, -0.0146, -0.2784),
							},
						},
					},
					{
						id = "Long",
						meshes = {
							{
								mesh = "H_Reptilian_SnoutLong_1",
								part = "Head",
								key = "scale",
								offset = Vector3.new(0, 0.0326, -0.6327),
							},
							{
								mesh = "H_Reptilian_SnoutLong_2",
								part = "Head",
								key = "maw",
								offset = Vector3.new(0, -0.0435, -0.4584),
							},
							{
								mesh = "H_Reptilian_SnoutLong_3",
								part = "Head",
								key = "pearl",
								offset = Vector3.new(0, -0.1862, -0.5513),
							},
						},
					},
					{
						id = "Blunt",
						meshes = {
							{
								mesh = "H_Reptilian_SnoutBlunt_1",
								part = "Head",
								key = "scale",
								offset = Vector3.new(0, 0.033, -0.4346),
							},
							{
								mesh = "H_Reptilian_SnoutBlunt_2",
								part = "Head",
								key = "maw",
								offset = Vector3.new(0, 0.0143, -0.2484),
							},
							{
								mesh = "H_Reptilian_SnoutBlunt_3",
								part = "Head",
								key = "pearl",
								offset = Vector3.new(0, -0.1474, -0.568),
							},
						},
					},
					{
						id = "Croc",
						meshes = {
							{
								mesh = "H_Reptilian_SnoutCroc_1",
								part = "Head",
								key = "scale",
								offset = Vector3.new(0, 0.0322, -0.5909),
							},
							{
								mesh = "H_Reptilian_SnoutCroc_2",
								part = "Head",
								key = "maw",
								offset = Vector3.new(0, -0.0592, -0.4184),
							},
							{
								mesh = "H_Reptilian_SnoutCroc_3",
								part = "Head",
								key = "pearl",
								offset = Vector3.new(0, -0.1535, -0.5776),
							},
						},
					},
				},
			},
			{
				id = "Crest",
				options = {
					{
						id = "Spines",
						meshes = {
							{
								mesh = "H_Reptilian_CrestSpines_1",
								part = "Head",
								key = "accent",
								offset = Vector3.new(0, 0.4651, 0.235),
							},
						},
					},
					{
						id = "Frill",
						meshes = {
							{
								mesh = "H_Reptilian_CrestFrill_1",
								part = "Head",
								key = "accent",
								offset = Vector3.new(0, 0.0664, 0.4363),
							},
						},
					},
					{
						id = "Horns",
						meshes = {
							{
								mesh = "H_Reptilian_CrestHorns_1",
								part = "Head",
								key = "accent",
								offset = Vector3.new(-0.0003, 0.2188, 0.3006),
							},
						},
					},
					{ id = "None", meshes = {} },
					{
						id = "Crown",
						meshes = {
							{
								mesh = "H_Reptilian_CrestCrown_1",
								part = "Head",
								key = "accent",
								offset = Vector3.new(0.0001, 0.4218, 0.5279),
							},
						},
					},
					{
						id = "Casque",
						meshes = {
							{
								mesh = "H_Reptilian_CrestCasque_1",
								part = "Head",
								key = "accent",
								offset = Vector3.new(0, 0.68, 0.1),
							},
						},
					},
				},
			},
			{
				id = "Eyes",
				options = {
					{
						id = "Slit",
						meshes = {
							{
								mesh = "H_Reptilian_EyesSlit_1",
								part = "Head",
								key = "eye",
								offset = Vector3.new(0, 0.25, -0.3),
							},
							{
								mesh = "H_Reptilian_EyesSlit_2",
								part = "Head",
								key = "pupil",
								offset = Vector3.new(0, 0.262, -0.3518),
							},
						},
					},
					{
						id = "Round",
						meshes = {
							{
								mesh = "H_Reptilian_EyesRound_1",
								part = "Head",
								key = "eye",
								offset = Vector3.new(0, 0.25, -0.3),
							},
							{
								mesh = "H_Reptilian_EyesRound_2",
								part = "Head",
								key = "pupil",
								offset = Vector3.new(0, 0.262, -0.3518),
							},
						},
					},
					{
						id = "Glare",
						meshes = {
							{
								mesh = "H_Reptilian_EyesGlare_1",
								part = "Head",
								key = "pupil",
								offset = Vector3.new(0, 0.25, -0.3),
							},
							{
								mesh = "H_Reptilian_EyesGlare_2",
								part = "Head",
								key = "eyeGlow",
								offset = Vector3.new(0, 0.2577, -0.344),
							},
						},
					},
					{
						id = "Turret",
						meshes = {
							{
								mesh = "H_Reptilian_EyesTurret_1",
								part = "Head",
								key = "scale",
								offset = Vector3.new(0, 0.244, -0.2992),
							},
							{
								mesh = "H_Reptilian_EyesTurret_2",
								part = "Head",
								key = "eye",
								offset = Vector3.new(0, 0.2679, -0.3777),
							},
							{
								mesh = "H_Reptilian_EyesTurret_3",
								part = "Head",
								key = "pupil",
								offset = Vector3.new(0, 0.2721, -0.3959),
							},
						},
					},
				},
			},
		},
	},
	Avian = {
		base = {
			{
				mesh = "H_Avian_Base_1",
				part = "Head",
				key = "feather",
				offset = Vector3.new(0, 0.117, 0.2089),
				striped = true,
			},
			{
				mesh = "H_Avian_Base_2",
				part = "Head",
				key = "feather",
				offset = Vector3.new(0, -0.3629, -0.0053),
				striped = true,
			},
		},
		slots = {
			{
				id = "Beak",
				options = {
					{
						id = "Hooked",
						meshes = {
							{
								mesh = "H_Avian_BeakHooked_1",
								part = "Head",
								key = "beak",
								offset = Vector3.new(0, 0.0636, -0.558),
							},
							{
								mesh = "H_Avian_BeakHooked_2",
								part = "Head",
								key = "maw",
								offset = Vector3.new(0, -0.0075, -0.42),
							},
							{
								mesh = "H_Avian_BeakHooked_3",
								part = "Head",
								key = "pupil",
								offset = Vector3.new(0, -0.1422, -0.8),
							},
							{
								mesh = "H_Avian_BeakHooked_4",
								part = "Head",
								key = "beak",
								offset = Vector3.new(0, 0.19, -0.3),
							},
						},
					},
					{
						id = "Short",
						meshes = {
							{
								mesh = "H_Avian_BeakShort_1",
								part = "Head",
								key = "beak",
								offset = Vector3.new(0, 0.0849, -0.4967),
							},
							{
								mesh = "H_Avian_BeakShort_2",
								part = "Head",
								key = "maw",
								offset = Vector3.new(0, -0.0075, -0.44),
							},
						},
					},
					{
						id = "Long",
						meshes = {
							{
								mesh = "H_Avian_BeakLong_1",
								part = "Head",
								key = "beak",
								offset = Vector3.new(0, 0.0849, -0.7474),
							},
							{
								mesh = "H_Avian_BeakLong_2",
								part = "Head",
								key = "maw",
								offset = Vector3.new(0, 0.0125, -0.67),
							},
						},
					},
					{
						id = "Raven",
						meshes = {
							{
								mesh = "H_Avian_BeakRaven_1",
								part = "Head",
								key = "beak",
								offset = Vector3.new(0, 0.1046, -0.5539),
							},
							{
								mesh = "H_Avian_BeakRaven_2",
								part = "Head",
								key = "maw",
								offset = Vector3.new(0, 0.0125, -0.49),
							},
							{
								mesh = "H_Avian_BeakRaven_3",
								part = "Head",
								key = "feather",
								offset = Vector3.new(0, 0.3144, -0.4207),
							},
						},
					},
					{
						id = "Hornbill",
						meshes = {
							{
								mesh = "H_Avian_BeakHornbill_1",
								part = "Head",
								key = "beak",
								offset = Vector3.new(0, 0.061, -0.6384),
							},
							{
								mesh = "H_Avian_BeakHornbill_2",
								part = "Head",
								key = "maw",
								offset = Vector3.new(0, -0.0275, -0.55),
							},
							{
								mesh = "H_Avian_BeakHornbill_3",
								part = "Head",
								key = "accent",
								offset = Vector3.new(0, 0.3271, -0.4872),
							},
						},
					},
				},
			},
			{
				id = "Crest",
				options = {
					{
						id = "Plume",
						meshes = {
							{
								mesh = "H_Avian_CrestPlume_1",
								part = "Head",
								key = "accent",
								offset = Vector3.new(0, 0.9008, 0.0339),
								striped = true,
							},
						},
					},
					{
						id = "Crown",
						meshes = {
							{
								mesh = "H_Avian_CrestCrown_1",
								part = "Head",
								key = "accent",
								offset = Vector3.new(0, 0.7009, -0.018),
								striped = true,
							},
						},
					},
					{
						id = "Swept",
						meshes = {
							{
								mesh = "H_Avian_CrestSwept_1",
								part = "Head",
								key = "accent",
								offset = Vector3.new(0, 0.5378, 0.1937),
								striped = true,
							},
						},
					},
					{ id = "None", meshes = {} },
					{
						id = "Tufts",
						meshes = {
							{
								mesh = "H_Avian_CrestTufts_1",
								part = "Head",
								key = "accent",
								offset = Vector3.new(0, 0.5964, -0.0267),
								striped = true,
							},
						},
					},
				},
			},
			{
				id = "Eyes",
				options = {
					{
						id = "Round",
						meshes = {
							{
								mesh = "H_Avian_EyesRound_1",
								part = "Head",
								key = "eye",
								offset = Vector3.new(0, 0.23, -0.33),
							},
							{
								mesh = "H_Avian_EyesRound_2",
								part = "Head",
								key = "pupil",
								offset = Vector3.new(0, 0.24, -0.3952),
							},
						},
					},
					{
						id = "Sharp",
						meshes = {
							{
								mesh = "H_Avian_EyesSharp_1",
								part = "Head",
								key = "eye",
								offset = Vector3.new(0, 0.23, -0.33),
							},
							{
								mesh = "H_Avian_EyesSharp_2",
								part = "Head",
								key = "pupil",
								offset = Vector3.new(0, 0.1311, -0.3548),
							},
						},
					},
					{
						id = "Owl",
						meshes = {
							{
								mesh = "H_Avian_EyesOwl_1",
								part = "Head",
								key = "underside",
								offset = Vector3.new(0, 0.16, -0.33),
							},
							{
								mesh = "H_Avian_EyesOwl_2",
								part = "Head",
								key = "eye",
								offset = Vector3.new(0, 0.18, -0.37),
							},
							{
								mesh = "H_Avian_EyesOwl_3",
								part = "Head",
								key = "pupil",
								offset = Vector3.new(0, 0.18, -0.445),
							},
						},
					},
					{
						id = "Glare",
						meshes = {
							{
								mesh = "H_Avian_EyesGlare_1",
								part = "Head",
								key = "pupil",
								offset = Vector3.new(0, 0.23, -0.33),
							},
							{
								mesh = "H_Avian_EyesGlare_2",
								part = "Head",
								key = "eyeGlow",
								offset = Vector3.new(0, 0.2385, -0.3854),
							},
						},
					},
				},
			},
		},
	},
	Crystalkin = {
		base = {},
		slots = {
			{
				id = "Shape",
				options = {
					{
						id = "Faceted",
						meshes = {
							{
								mesh = "H_Crystalkin_ShapeFaceted_1",
								part = "Head",
								key = "crystal",
								offset = Vector3.new(0, 0.08, -0.05),
							},
						},
					},
					{
						id = "Spire",
						meshes = {
							{
								mesh = "H_Crystalkin_ShapeSpire_1",
								part = "Head",
								key = "crystal",
								offset = Vector3.new(0, 0.35, -0.08),
							},
						},
					},
					{
						id = "Cluster",
						meshes = {
							{
								mesh = "H_Crystalkin_ShapeCluster_1",
								part = "Head",
								key = "crystal",
								offset = Vector3.new(0, 0.3399, 0.0482),
							},
						},
					},
					{
						id = "Hopper",
						meshes = {
							{
								mesh = "H_Crystalkin_ShapeHopper_1",
								part = "Head",
								key = "crystal",
								offset = Vector3.new(0, 0.2, -0.06),
							},
						},
					},
					{
						id = "Geode",
						meshes = {
							{
								mesh = "H_Crystalkin_ShapeGeode_1",
								part = "Head",
								key = "stone",
								offset = Vector3.new(0, 0.09, -0.0388),
							},
							{
								mesh = "H_Crystalkin_ShapeGeode_2",
								part = "Head",
								key = "crystal",
								offset = Vector3.new(-0.0008, 0.5276, 0.1332),
							},
						},
					},
				},
			},
			{
				id = "Crystals",
				options = {
					{
						id = "Crown",
						meshes = {
							{
								mesh = "H_Crystalkin_CrystalsCrown_1",
								part = "Head",
								key = "crystal",
								offset = Vector3.new(-0.0036, 0.7043, -0.0348),
							},
						},
					},
					{
						id = "Side",
						meshes = {
							{
								mesh = "H_Crystalkin_CrystalsSide_1",
								part = "Head",
								key = "crystal",
								offset = Vector3.new(0, 0.4102, 0.1109),
							},
						},
					},
					{
						id = "Back",
						meshes = {
							{
								mesh = "H_Crystalkin_CrystalsBack_1",
								part = "Head",
								key = "crystal",
								offset = Vector3.new(-0.0051, 0.2821, 0.645),
							},
						},
					},
					{ id = "None", meshes = {} },
					{
						id = "Horns",
						meshes = {
							{
								mesh = "H_Crystalkin_CrystalsHorns_1",
								part = "Head",
								key = "crystal",
								offset = Vector3.new(0.0008, 0.6261, 0.0873),
							},
						},
					},
					{
						id = "Halo",
						meshes = {
							{
								mesh = "H_Crystalkin_CrystalsHalo_1",
								part = "Head",
								key = "crystal",
								offset = Vector3.new(-0.015, 0.361, 0.7381),
							},
						},
					},
				},
			},
			{
				id = "Eyes",
				options = {
					{
						id = "Slits",
						meshes = {
							{
								mesh = "H_Crystalkin_EyesSlits_1",
								part = "Head",
								key = "eyeGlow",
								offset = Vector3.new(0, 0.115, -0.56),
							},
						},
					},
					{
						id = "Gems",
						meshes = {
							{
								mesh = "H_Crystalkin_EyesGems_1",
								part = "Head",
								key = "eyeGlow",
								offset = Vector3.new(0, 0.1, -0.595),
							},
						},
					},
					{
						id = "Visor",
						meshes = {
							{
								mesh = "H_Crystalkin_EyesVisor_1",
								part = "Head",
								key = "eyeGlow",
								offset = Vector3.new(0, 0.105, -0.56),
							},
						},
					},
					{
						id = "Cyclops",
						meshes = {
							{
								mesh = "H_Crystalkin_EyesCyclops_1",
								part = "Head",
								key = "eyeGlow",
								offset = Vector3.new(0, 0.1, -0.6),
							},
						},
					},
					{
						id = "Fissure",
						meshes = {
							{
								mesh = "H_Crystalkin_EyesFissure_1",
								part = "Head",
								key = "eyeGlow",
								offset = Vector3.new(0.0015, 0.023, -0.5723),
							},
						},
					},
				},
			},
		},
	},
}

return {
	Traits = Traits,
	Heads = Heads,
}
