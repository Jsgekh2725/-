--[[
	Config (ModuleScript)
	المكان: ReplicatedStorage > CinematicModules > Config

	كل الإعدادات العامة للسينمائية: الأسماء، الألوان، الأحجام، الأصوات، الحوار.
]]

local Config = {}

---------------------------------------------------------------------
-- اللاعبين
---------------------------------------------------------------------
Config.Players = {
	poxacot = {
		Username = "poxacot",
		Display = "poxacot",
		Theme = Color3.fromRGB(255, 196, 40), -- لون الاسم والهالة
		-- تستخدم فقط إذا تعذر تحميل الأفاتار الحقيقي
		Body = {
			Head = Color3.fromRGB(245, 205, 48),
			Torso = Color3.fromRGB(27, 27, 32),
			LeftArm = Color3.fromRGB(245, 205, 48),
			RightArm = Color3.fromRGB(245, 205, 48),
			LeftLeg = Color3.fromRGB(70, 52, 34),
			RightLeg = Color3.fromRGB(70, 52, 34),
		},
		Hat = "Cap", -- كاب أسود بحافة ذهبية
		Emblem = "P",
		EmblemColor = Color3.fromRGB(255, 200, 40),
	},
	mohmmedda = {
		Username = "mohmmedda",
		Display = "mohmmedda",
		Theme = Color3.fromRGB(120, 200, 255),
		Body = {
			Head = Color3.fromRGB(204, 142, 105),
			Torso = Color3.fromRGB(70, 150, 235),
			LeftArm = Color3.fromRGB(204, 142, 105),
			RightArm = Color3.fromRGB(204, 142, 105),
			LeftLeg = Color3.fromRGB(235, 240, 250),
			RightLeg = Color3.fromRGB(235, 240, 250),
		},
		Hat = "Beanie", -- طاقية شتوية زرقاء
		Emblem = "❄",
		EmblemColor = Color3.fromRGB(230, 245, 255),
	},
}

---------------------------------------------------------------------
-- عام
---------------------------------------------------------------------
Config.UseRealAvatars = true      -- يحمّل أفاتار الحساب الحقيقي (R6) عبر AvatarLoader
Config.AvatarWaitTime = 10        -- أقصى انتظار لتحميل الأفاتار (ثواني)
Config.UseExpressiveFaces = true  -- وجه متحرك (تعابير) بدل الوجه الثابت
Config.ShowNameTags = true        -- اسم فوق كل لاعب
Config.ShowSceneTitles = true     -- عناوين المشاهد
Config.Letterbox = true           -- أشرطة سينمائية سوداء
Config.StartDelay = 2             -- انتظار قبل البداية
Config.ReplayKey = Enum.KeyCode.R -- زر إعادة التشغيل بعد النهاية
Config.AutoStart = true

-- مكان الساحة (بعيد عن خريطتك حتى ما يتداخل معها)
Config.ArenaOrigin = Vector3.new(0, 0, 4000)

-- أحجام الوحوش (1 = تقريباً 25 ستد طول)
Config.MonsterScale = 1.0   -- وحش الروبوكس الأول (~5 أضعاف اللاعب)
Config.MegaScale = 1.9      -- وحش poxacot الثاني (أضخم بكثير)
Config.TreeScale = 1.05     -- شجرة الثلج
Config.GiantPoxacotScale = 3.2 -- حجم poxacot في المشهد الأخير

---------------------------------------------------------------------
-- الألوان الرئيسية
---------------------------------------------------------------------
Config.Colors = {
	Gold = Color3.fromRGB(255, 186, 30),
	GoldLight = Color3.fromRGB(255, 214, 80),
	GoldDark = Color3.fromRGB(196, 132, 18),
	GoldDeep = Color3.fromRGB(150, 96, 10),
	GoldGlow = Color3.fromRGB(255, 236, 150),
	MegaGlow = Color3.fromRGB(255, 150, 40),
	Bark = Color3.fromRGB(96, 64, 42),
	BarkDark = Color3.fromRGB(62, 41, 27),
	BarkLight = Color3.fromRGB(128, 90, 60),
	Snow = Color3.fromRGB(244, 249, 255),
	Ice = Color3.fromRGB(150, 210, 255),
	IceGlow = Color3.fromRGB(80, 175, 255),
	IceDeep = Color3.fromRGB(40, 110, 220),
}

---------------------------------------------------------------------
-- الحوار (لهجة سعودية)
---------------------------------------------------------------------
Config.Dialogue = {
	Dying = {
		"ياخي وش ذا الوحش؟!",
		"poxacot تكفى ارحمني!",
		"خلاص خلاص... فزت!",
	},
	Respawn = "لحظة... أنا رجعت؟!",
	Snowball = "شوف وش عندي!",
	Laugh = "هههه حلوة ذي!",
	PoxacotCoin = "...",
}

Config.FinalText = "POXACOT WINS!"

---------------------------------------------------------------------
-- الأصوات
-- ضع Id أي صوت من Creator Store (مثال: "rbxassetid://123456")
-- إذا تركته فاضي "" يتجاهل بدون أخطاء.
-- الأصوات اللي تبدأ بـ rbxasset:// موجودة داخل روبلوكس نفسه.
---------------------------------------------------------------------
Config.Sounds = {
	Music        = { Id = "", Volume = 0.35 },  -- موسيقى ملحمية (Looped)
	Whoosh       = { Id = "rbxasset://sounds/swordlunge.wav", Volume = 0.6 },
	Slash        = { Id = "rbxasset://sounds/swordslash.wav", Volume = 0.6 },
	Jump         = { Id = "rbxasset://sounds/action_jump.mp3", Volume = 0.6 },
	Land         = { Id = "rbxasset://sounds/action_jump_land.mp3", Volume = 0.7 },
	Footstep     = { Id = "rbxasset://sounds/action_footsteps_plastic.mp3", Volume = 0.5 },
	Oof          = { Id = "rbxasset://sounds/uuhhh.mp3", Volume = 0.9 },
	CoinFlip     = { Id = "rbxasset://sounds/electronicpingshort.wav", Volume = 0.6, Speed = 1.4 },
	CoinGlow     = { Id = "", Volume = 0.7 },
	Transform    = { Id = "", Volume = 0.8 },
	Mechanical   = { Id = "", Volume = 0.8 },
	Roar         = { Id = "", Volume = 0.9 },
	BigImpact    = { Id = "", Volume = 1.0 },
	MonsterStep  = { Id = "rbxasset://sounds/action_jump_land.mp3", Volume = 1.0, Speed = 0.35 },
	Charge       = { Id = "", Volume = 0.7 },
	Freeze       = { Id = "", Volume = 0.8 },
	TreeGrow     = { Id = "", Volume = 0.8 },
	BranchHit    = { Id = "", Volume = 1.0 },
	Crack        = { Id = "", Volume = 0.8 },
	Shatter      = { Id = "", Volume = 0.9 },
	Disintegrate = { Id = "", Volume = 0.8 },
	Chomp        = { Id = "", Volume = 0.9 },
	Gulp         = { Id = "", Volume = 0.9 },
	Burp         = { Id = "", Volume = 1.0 },
	Poof         = { Id = "", Volume = 0.8 },
	Victory      = { Id = "", Volume = 0.8 },
}

-- انفجار روبلوكس الكلاسيكي (Explosion) يعطي صوت وصورة تأثير قوية مجانية
Config.UseClassicExplosionSound = true

return Config
