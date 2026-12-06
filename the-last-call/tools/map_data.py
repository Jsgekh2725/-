"""
THE LAST CALL / آخر نداء: Phase 1 map layout (the single source of truth).

Everything about the map lives here: zones, rooms, doors, slabs, ramps, ladders,
markers, triggers and boundaries. `generate_map.py` reads this file and then:
  1. validates the geometry (overlaps, door adjacency, holes, markers),
  2. writes  src/ReplicatedStorage/Configuration/MapLayout.lua  (read by MapBuilder),
  3. draws   docs/map/top-down-map.svg  (surface and underground plans).

Units are Roblox studs. Axes: +X = east, -Z = north (the default camera
forward), +Y = up. Ground top is Y = 0. Origin = centre of the village square.

Rectangles are written R(x0, z0, x1, z1) with x0 < x1 and z0 < z1.
For a "space" (an enclosed room) the rectangle is the INTERIOR. Its walls
(WALL_T thick) are built OUTSIDE it. Neighbouring rooms are always exactly
GAP = 2 studs apart: two 1-stud walls back to back, with no z-fighting.
"""

WALL_T = 1
GAP = 2
DESIGN_WALKSPEED = 12   # horror walk speed (studs/s); sprint = 18
DOOR_W, DOOR_H = 6, 9   # standard doorway: wide enough for the monster agent (radius 2.5)


def R(x0, z0, x1, z1):
    assert x0 < x1 and z0 < z1, (x0, z0, x1, z1)
    return {"x0": x0, "z0": z0, "x1": x1, "z1": z1}


# ---------------------------------------------------------------- zones
ZONES = [
    # id, key, Arabic, English, blockout tint, planned minutes
    dict(id=1,  key="Entrance",      ar="مدخل وادي السكون",  en="Valley Entrance",      color="#6B7A8F", minutes=4.0),
    dict(id=2,  key="MainStreet",    ar="الشارع الرئيسي",     en="Main Street",          color="#8A7F6A", minutes=1.5),
    dict(id=3,  key="FamilyHouse",   ar="بيت عائلة راكان",    en="Rakan's Family House", color="#9C6B4E", minutes=6.0),
    dict(id=4,  key="School",        ar="المدرسة القديمة",    en="The Old School",       color="#6E8B74", minutes=6.0),
    dict(id=5,  key="Square",        ar="ساحة القرية",        en="Village Square",       color="#8F8A5A", minutes=1.0),
    dict(id=6,  key="Well",          ar="البئر القديم",       en="The Old Well",         color="#4F7F8F", minutes=1.0),
    dict(id=7,  key="Shelter",       ar="الملجأ تحت الأرض",   en="Underground Shelter",  color="#5B6470", minutes=6.0),
    dict(id=8,  key="MonitorRoom",   ar="غرفة المراقبة",      en="Monitoring Room",      color="#3E6F9E", minutes=2.0),
    dict(id=9,  key="MemoryHall",    ar="ممر الذكريات",       en="Memory Corridor",      color="#7A5C8F", minutes=2.5),
    dict(id=10, key="NouraRoom",     ar="غرفة نورة",          en="Noura's Room",         color="#B58DA6", minutes=4.0),
    dict(id=11, key="Ending",        ar="تلة الوداع (النهاية)", en="Farewell Hill (Ending)", color="#9E4B4B", minutes=1.5),
]

# ---------------------------------------------------------------- ground
GROUND = dict(
    rect=R(-300, -300, 220, 470), top=0, thickness=4, material="Sand", color="#8C7A5B",
    holes=[
        R(26, -108, 38, -80),     # shelter staircase pit (inside the blockhouse)
        R(-30, -33, -20, -23),    # well shaft
        R(-97, 127, -89, 135),    # trapdoor shaft in the house storeroom (end of Memory Corridor)
    ],
)

# Thin floor overlays (Y 0 to 0.2) that tint roads, the square and paths.
SURFACES = [
    dict(id="EntranceRoad", zone=1, rect=R(-12, 290, 12, 460), material="Asphalt",    color="#3A3A3C"),
    dict(id="StreetRoad",   zone=2, rect=R(-12, 70, 12, 290),  material="Asphalt",    color="#3A3A3C"),
    dict(id="SidewalkW",    zone=2, rect=R(-18, 70, -12, 288), material="Concrete",   color="#6E675C"),
    dict(id="SidewalkE",    zone=2, rect=R(12, 78, 18, 288),   material="Concrete",   color="#6E675C"),
    dict(id="SquarePaving", zone=5, rect=R(-60, -60, 60, 60),  material="Cobblestone", color="#7D7462"),
    dict(id="SchoolPathN",  zone=5, rect=R(146, 40, 154, 78),  material="Ground",     color="#6B5A40"),
    dict(id="SchoolPathW",  zone=5, rect=R(60, 30, 154, 40),   material="Ground",     color="#6B5A40"),
    dict(id="HillPath",     zone=11, rect=R(-140, 186, -112, 194), material="Ground", color="#6B5A40"),
]

# ---------------------------------------------------------------- enclosed spaces (rooms)
# level = floor top Y, height = clear height. floor/ceiling: whether this space
# builds its own floor and ceiling parts (False when the ground or a slab does it).
SPACES = [
    # ---- Zone 3: family house, ground floor (level 0; the ground is the floor, slab 13..14 is the ceiling)
    dict(id="H_Storeroom",  zone=3, ar="المخزن",         en="Storeroom",     rect=R(-100, 126, -86, 146), level=0, height=13, floor=False, ceiling=False),
    dict(id="H_Majlis",     zone=3, ar="المجلس",         en="Majlis",        rect=R(-84, 126, -58, 146),  level=0, height=13, floor=False, ceiling=False),
    dict(id="H_EntryHall",  zone=3, ar="الدهليز",        en="Entry Hall",    rect=R(-56, 126, -42, 146),  level=0, height=13, floor=False, ceiling=False),
    dict(id="H_HallG",      zone=3, ar="الممر الأرضي",   en="Ground Hall",   rect=R(-100, 148, -42, 156), level=0, height=13, floor=False, ceiling=False),
    dict(id="H_Parents",    zone=3, ar="غرفة الوالدين",  en="Parents' Room", rect=R(-100, 158, -78, 182), level=0, height=13, floor=False, ceiling=False),
    dict(id="H_Kitchen",    zone=3, ar="المطبخ",         en="Kitchen",       rect=R(-76, 158, -58, 182),  level=0, height=13, floor=False, ceiling=False),
    dict(id="H_StairG",     zone=3, ar="الدرج",          en="Staircase",     rect=R(-56, 158, -42, 182),  level=0, height=13, floor=False, ceiling=False),
    # ---- Zone 3 / 10: family house, upper floor (level 14; slab 13..14 below, roof slab 27..28 above)
    dict(id="H_Attic",      zone=3, ar="غرفة السطح",     en="Roof Access",   rect=R(-100, 126, -86, 146), level=14, height=13, floor=False, ceiling=False),
    dict(id="H_RakanRoom",  zone=3, ar="غرفة راكان",     en="Rakan's Room",  rect=R(-84, 126, -64, 146),  level=14, height=13, floor=False, ceiling=False),
    dict(id="H_NouraRoom",  zone=10, ar="غرفة نورة",     en="Noura's Room",  rect=R(-62, 126, -42, 146),  level=14, height=13, floor=False, ceiling=False),
    dict(id="H_HallU",      zone=3, ar="الممر العلوي",   en="Upper Hall",    rect=R(-100, 148, -42, 156), level=14, height=13, floor=False, ceiling=False),
    dict(id="H_Bath",       zone=3, ar="دورة المياه",    en="Bathroom",      rect=R(-100, 158, -80, 182), level=14, height=13, floor=False, ceiling=False),
    dict(id="H_Guest",      zone=3, ar="غرفة الضيوف",    en="Guest Room",    rect=R(-78, 158, -58, 182),  level=14, height=13, floor=False, ceiling=False),
    dict(id="H_StairU",     zone=3, ar="بسطة الدرج",     en="Stair Landing", rect=R(-56, 158, -42, 182),  level=14, height=13, floor=False, ceiling=False),

    # ---- Zone 4: school (single storey, ground = floor, roof slab 14..15)
    dict(id="S_Corridor",   zone=4, ar="الممر الطويل",   en="Long Corridor",    rect=R(40, 140, 160, 152),  level=0, height=14, floor=False, ceiling=False),
    dict(id="S_Class1",     zone=4, ar="الفصل الأول",    en="Classroom 1",      rect=R(40, 112, 66, 138),   level=0, height=14, floor=False, ceiling=False),
    dict(id="S_Class2",     zone=4, ar="الفصل الثاني",   en="Classroom 2",      rect=R(68, 112, 94, 138),   level=0, height=14, floor=False, ceiling=False),
    dict(id="S_Class3",     zone=4, ar="الفصل الأخير",   en="The Last Classroom", rect=R(96, 112, 122, 138), level=0, height=14, floor=False, ceiling=False),
    dict(id="S_Principal",  zone=4, ar="مكتب المدير",    en="Principal's Office", rect=R(124, 112, 160, 138), level=0, height=14, floor=False, ceiling=False),
    dict(id="S_Activity",   zone=4, ar="غرفة الأنشطة",   en="Activity Room",    rect=R(40, 154, 80, 178),   level=0, height=14, floor=False, ceiling=False),
    dict(id="S_Teachers",   zone=4, ar="غرفة المعلمين",  en="Teachers' Room",   rect=R(82, 154, 120, 178),  level=0, height=14, floor=False, ceiling=False),
    dict(id="S_Storage",    zone=4, ar="المستودع",       en="Storage",          rect=R(122, 154, 160, 178), level=0, height=14, floor=False, ceiling=False),

    # ---- Zone 7: shelter entrance building on the surface (the staircase pit is inside it)
    dict(id="B_Blockhouse", zone=7, ar="مبنى مدخل الملجأ", en="Shelter Blockhouse", rect=R(20, -110, 44, -62), level=0, height=12, floor=False, ceiling=True),

    # ---- Zone 7 / 8: underground shelter (floor top Y = -40, clear height 12)
    dict(id="U_MainHall",   zone=7, ar="القاعة الرئيسية", en="Main Hall",        rect=R(10, -180, 54, -148),   level=-40, height=12, floor=True, ceiling=True, light=True),
    dict(id="U_Storage",    zone=7, ar="غرفة التخزين",   en="Storage Room",     rect=R(-40, -180, 8, -150),   level=-40, height=12, floor=True, ceiling=True, light=True),
    dict(id="U_Generator",  zone=7, ar="غرفة المولد",    en="Generator Room",   rect=R(56, -180, 96, -150),   level=-40, height=12, floor=True, ceiling=True, light=True),
    dict(id="U_MainCorr",   zone=7, ar="الممر الرئيسي",  en="Main Corridor",    rect=R(27, -230, 37, -182),   level=-40, height=12, floor=True, ceiling=True, light=True),
    dict(id="U_CrossCorr",  zone=7, ar="الممر العرضي",   en="Cross Corridor",   rect=R(-100, -242, 96, -232), level=-40, height=12, floor=True, ceiling=True, light=True),
    dict(id="U_RoomA",      zone=7, ar="المهجع (أ)",     en="Dormitory (A)",    rect=R(-10, -230, 25, -200),  level=-40, height=12, floor=True, ceiling=True, light=True),
    dict(id="U_RoomB",      zone=7, ar="مكتب السجلات (ب)", en="Records Office (B)", rect=R(-50, -230, -12, -200), level=-40, height=12, floor=True, ceiling=True, light=True),
    dict(id="U_Control",    zone=7, ar="غرفة لوحة التحكم", en="Control Room",   rect=R(39, -230, 96, -200),   level=-40, height=12, floor=True, ceiling=True, light=True),
    dict(id="U_RoomC",      zone=7, ar="مكتب الأب (ج)",  en="Father's Office (C)", rect=R(-60, -280, -20, -244), level=-40, height=12, floor=True, ceiling=True, light=True),
    dict(id="U_Radio",      zone=7, ar="غرفة اللاسلكي",  en="Radio Room",       rect=R(0, -280, 40, -244),    level=-40, height=12, floor=True, ceiling=True, light=True),
    dict(id="U_SealedWard", zone=7, ar="الجناح المغلق",  en="Sealed Ward",      rect=R(42, -280, 96, -244),   level=-40, height=12, floor=True, ceiling=True, light=True),
    dict(id="U_Monitor",    zone=8, ar="غرفة المراقبة",  en="Monitoring Room",  rect=R(-100, -280, -62, -244), level=-40, height=12, floor=True, ceiling=True, light=True),

    # ---- Zone 6: the well's secret route (shaft from the square down to the shelter storage)
    dict(id="W_Shaft",      zone=6, ar="بئر القرية",     en="Well Shaft",       rect=R(-29, -32, -21, -24),   level=-40, height=40, floor=True, ceiling=False, light=True),
    dict(id="W_Tunnel",     zone=6, ar="نفق البئر",      en="Well Tunnel",      rect=R(-28, -148, -22, -34),  level=-40, height=8,  floor=True, ceiling=True, light=True),

    # ---- Zone 9: Memory Corridor (segment A flat, B is a sloped tunnel below, C flat, then the trapdoor shaft)
    dict(id="M_SegA",       zone=9, ar="ممر الذكريات (أ)", en="Memory Corridor A", rect=R(-140, -267, -102, -257), level=-40, height=12, floor=True, ceiling=True, light=True),
    dict(id="M_SegC",       zone=9, ar="ممر الذكريات (ج)", en="Memory Corridor C", rect=R(-140, 126, -98, 136),    level=-16, height=12, floor=True, ceiling=True, light=True),
    dict(id="M_Shaft",      zone=9, ar="فتحة المخزن",    en="Trapdoor Shaft",   rect=R(-96, 128, -90, 134),   level=-16, height=16, floor=True, ceiling=False, light=True),
]

# ---------------------------------------------------------------- doors between two spaces
# `at` = the absolute coordinate along the shared wall (x for N/S walls, z for E/W walls).
# kind: doorway (always open) | wood | metal | steel | electronic | sealed | locked | hatch
CONNECTIONS = [
    # house, ground floor
    dict(id="D_H_Entry_Majlis",   a="H_EntryHall", b="H_Majlis",   at=136, width=6, height=9, kind="doorway"),
    dict(id="D_H_Entry_Hall",     a="H_EntryHall", b="H_HallG",    at=-49, width=6, height=9, kind="doorway"),
    dict(id="D_H_Majlis_Hall",    a="H_Majlis",    b="H_HallG",    at=-71, width=6, height=9, kind="wood"),
    dict(id="D_H_Store_Hall",     a="H_Storeroom", b="H_HallG",    at=-93, width=6, height=9, kind="wood"),
    dict(id="D_H_Hall_Parents",   a="H_HallG",     b="H_Parents",  at=-89, width=6, height=9, kind="wood"),
    dict(id="D_H_Hall_Kitchen",   a="H_HallG",     b="H_Kitchen",  at=-67, width=6, height=9, kind="doorway"),
    dict(id="D_H_Hall_StairG",    a="H_HallG",     b="H_StairG",   at=-46, width=6, height=9, kind="doorway"),
    # house, upper floor
    dict(id="D_H_HallU_Attic",    a="H_HallU",     b="H_Attic",    at=-93, width=6, height=9, kind="wood"),
    dict(id="D_H_HallU_Rakan",    a="H_HallU",     b="H_RakanRoom", at=-74, width=6, height=9, kind="wood"),
    dict(id="D_H_HallU_Noura",    a="H_HallU",     b="H_NouraRoom", at=-52, width=6, height=9, kind="wood", lock="NouraRoomKey"),
    dict(id="D_H_HallU_Bath",     a="H_HallU",     b="H_Bath",     at=-90, width=6, height=9, kind="wood"),
    dict(id="D_H_HallU_Guest",    a="H_HallU",     b="H_Guest",    at=-68, width=6, height=9, kind="wood"),
    dict(id="D_H_HallU_StairU",   a="H_HallU",     b="H_StairU",   at=-46, width=6, height=9, kind="doorway"),
    # school
    dict(id="D_S_Class1",         a="S_Corridor",  b="S_Class1",    at=53,  width=6, height=9, kind="wood"),
    dict(id="D_S_Class2",         a="S_Corridor",  b="S_Class2",    at=81,  width=6, height=9, kind="wood"),
    dict(id="D_S_Class3",         a="S_Corridor",  b="S_Class3",    at=109, width=6, height=9, kind="wood"),
    dict(id="D_S_Principal",      a="S_Corridor",  b="S_Principal", at=142, width=6, height=9, kind="wood"),
    dict(id="D_S_Activity",       a="S_Corridor",  b="S_Activity",  at=60,  width=8, height=9, kind="wood"),
    dict(id="D_S_Teachers",       a="S_Corridor",  b="S_Teachers",  at=101, width=6, height=9, kind="wood"),
    dict(id="D_S_Storage",        a="S_Corridor",  b="S_Storage",   at=141, width=6, height=9, kind="metal"),
    # shelter
    dict(id="D_U_Hall_Storage",   a="U_MainHall",  b="U_Storage",   at=-165, width=6, height=9, kind="metal"),
    dict(id="D_U_Hall_Generator", a="U_MainHall",  b="U_Generator", at=-165, width=6, height=9, kind="metal"),
    dict(id="D_U_Hall_MainCorr",  a="U_MainHall",  b="U_MainCorr",  at=32,   width=8, height=10, kind="electronic", lock="Power"),
    dict(id="D_U_MainCorr_Cross", a="U_MainCorr",  b="U_CrossCorr", at=32,   width=8, height=10, kind="doorway"),
    dict(id="D_U_Cross_RoomA",    a="U_CrossCorr", b="U_RoomA",     at=8,    width=6, height=9, kind="electronic", lock="ControlPanel"),
    dict(id="D_U_Cross_RoomB",    a="U_CrossCorr", b="U_RoomB",     at=-31,  width=6, height=9, kind="electronic", lock="ControlPanel"),
    dict(id="D_U_Cross_Control",  a="U_CrossCorr", b="U_Control",   at=67,   width=6, height=9, kind="metal"),
    dict(id="D_U_Cross_RoomC",    a="U_CrossCorr", b="U_RoomC",     at=-40,  width=6, height=9, kind="electronic", lock="ControlPanel"),
    dict(id="D_U_Cross_Radio",    a="U_CrossCorr", b="U_Radio",     at=20,   width=6, height=9, kind="metal", lock="RadioCode"),
    dict(id="D_U_Cross_Sealed",   a="U_CrossCorr", b="U_SealedWard", at=69,  width=6, height=9, kind="steel", lock="Scripted"),
    dict(id="D_U_Cross_Monitor",  a="U_CrossCorr", b="U_Monitor",   at=-81,  width=6, height=9, kind="electronic", lock="ThreeFiles"),
    # well secret route
    dict(id="D_W_Storage_Tunnel", a="U_Storage",   b="W_Tunnel",    at=-25,  width=6, height=8, kind="metal", lock="FromTunnelSide"),
    dict(id="D_W_Tunnel_Shaft",   a="W_Tunnel",    b="W_Shaft",     at=-25,  width=6, height=8, kind="doorway"),
    # memory corridor
    dict(id="D_M_Monitor_SegA",   a="U_Monitor",   b="M_SegA",      at=-262, width=6, height=9, kind="sealed", lock="FatherTape"),
    dict(id="D_M_SegC_Shaft",     a="M_SegC",      b="M_Shaft",     at=131,  width=6, height=8, kind="doorway"),
]

# ---------------------------------------------------------------- openings from a space to the outside / a tunnel
# side: N (min z), S (max z), W (min x), E (max x). sill = bottom of the opening above the floor (windows).
OPENINGS = [
    dict(id="D_H_FrontDoor",   space="H_EntryHall", side="E", at=136, width=6, height=9, kind="wood"),
    dict(id="Win_H_Majlis",    space="H_Majlis",    side="N", at=-71, width=6, height=4, sill=4, kind="window"),
    dict(id="Win_H_Kitchen",   space="H_Kitchen",   side="S", at=-67, width=5, height=4, sill=4, kind="window"),
    dict(id="Win_H_NouraE",    space="H_NouraRoom", side="E", at=136, width=5, height=5, sill=4, kind="window"),  # looks at the front gate
    dict(id="Win_H_NouraN",    space="H_NouraRoom", side="N", at=-52, width=5, height=5, sill=4, kind="window"),  # moonlight
    dict(id="Win_H_Rakan",     space="H_RakanRoom", side="N", at=-74, width=5, height=5, sill=4, kind="window"),
    dict(id="Win_H_Guest",     space="H_Guest",     side="S", at=-68, width=5, height=5, sill=4, kind="window"),  # shadow silhouette
    dict(id="D_S_WestEntry",   space="S_Corridor",  side="W", at=146, width=8, height=10, kind="wood"),
    dict(id="D_S_EastExit",    space="S_Corridor",  side="E", at=146, width=6, height=9,  kind="metal", lock="ShelterKeyTaken"),
    dict(id="Win_S_Class1",    space="S_Class1",    side="N", at=53,  width=8, height=5, sill=4, kind="window"),
    dict(id="Win_S_Class2",    space="S_Class2",    side="N", at=81,  width=8, height=5, sill=4, kind="window"),
    dict(id="Win_S_Class3",    space="S_Class3",    side="N", at=109, width=8, height=5, sill=4, kind="window"),
    dict(id="Win_S_Activity",  space="S_Activity",  side="S", at=60,  width=10, height=5, sill=4, kind="window"),
    dict(id="D_B_SteelDoor",   space="B_Blockhouse", side="S", at=32, width=8, height=10, kind="steel", lock="ShelterKey"),
    dict(id="D_U_StairArrival", space="U_MainHall", side="S", at=32,  width=10, height=12, kind="blastdoor"),
    dict(id="D_M_SegA_ToB",    space="M_SegA",      side="S", at=-135, width=10, height=12, kind="doorway"),
    dict(id="D_M_SegC_FromB",  space="M_SegC",      side="N", at=-135, width=10, height=12, kind="doorway"),
]

# ---------------------------------------------------------------- free-standing doors (not in a room wall)
# box = (x0, y0, z0, x1, y1, z1). Horizontal hatches are skipped by the doorway clearance test.
FREE_DOORS = [
    dict(id="D_V_VillageGate", zone=1, kind="gate",  lock="PhoneCall", width=24, height=12, box=(-12, 0, 288, 12, 12, 290)),
    dict(id="D_M_Trapdoor",    zone=3, kind="hatch", lock="FromBelow", width=8, height=1, box=(-97, -1, 127, -89, 0, 135)),
    dict(id="D_H_RoofHatch",   zone=3, kind="hatch",                    width=6, height=1, box=(-97, 27, 128, -91, 28, 134)),
]

# ---------------------------------------------------------------- boundary wall rings (courtyard walls)
RINGS = [
    dict(id="HousePlotWall", zone=3, rect=R(-112, 118, -20, 202), y=0, height=10, material="Slate", color="#9A7B5A",
         openings=[dict(id="D_H_CourtyardGate", side="E", at=160, width=10, height=9, kind="gate"),
                   dict(id="D_H_BackGate", side="W", at=190, width=6, height=9, kind="wood", lock="Finale")]),
    dict(id="SchoolPlotWall", zone=4, rect=R(20, 78, 172, 232), y=0, height=10, material="Slate", color="#8E8A78",
         openings=[dict(id="D_S_FrontGate", side="W", at=205, width=12, height=10, kind="gate", lock="SchoolKey"),
                   dict(id="D_S_BackGate", side="N", at=150, width=8, height=10, kind="metal", lock="FromInside")]),
    dict(id="HouseParapet", zone=3, rect=R(-101, 125, -41, 183), y=28, height=3.5, material="Slate", color="#9A7B5A", openings=[]),
]

# ---------------------------------------------------------------- horizontal slabs (upper floors, roofs)
SLABS = [
    dict(id="House_FirstFloor", zone=3, rect=R(-101, 125, -41, 183), top=14, thickness=1, material="WoodPlanks", color="#6B4F36",
         holes=[R(-56, 163, -50, 175)]),          # staircase opening
    dict(id="House_Roof",       zone=3, rect=R(-101, 125, -41, 183), top=28, thickness=1, material="Slate", color="#8B6E52",
         holes=[R(-97, 128, -91, 134)]),          # roof hatch (ladder)
    dict(id="School_Roof",      zone=4, rect=R(39, 111, 161, 179),   top=15, thickness=1, material="Concrete", color="#7C7A70", holes=[]),
]

# ---------------------------------------------------------------- solid massing blocks (art pass replaces these)
BLOCKS = [
    # village massing around the street and square (heights >= 10 so nobody can jump on them)
    dict(id="Bld_W1",        zone=2, rect=R(-60, 70, -18, 118),   y0=0, y1=12, material="Slate", color="#8F7556", ar="بيوت الشارع الغربية"),
    dict(id="Bld_W2_Shop",   zone=2, rect=R(-112, 202, -18, 240), y0=0, y1=10, material="Slate", color="#94785A", ar="دكان أبو سالم"),
    dict(id="Bld_W3",        zone=2, rect=R(-112, 240, -18, 288), y0=0, y1=14, material="Slate", color="#8A7050"),
    dict(id="Bld_E0_Kiosk",  zone=2, rect=R(18, 60, 62, 78),      y0=0, y1=10, material="Slate", color="#8F7556"),
    dict(id="Bld_E1",        zone=2, rect=R(18, 232, 172, 288),   y0=0, y1=12, material="Slate", color="#8A7050"),
    dict(id="Bld_SqSW",      zone=5, rect=R(-60, 60, -18, 70),    y0=0, y1=12, material="Slate", color="#8F7556"),
    dict(id="Bld_SqW",       zone=5, rect=R(-100, -62, -60, 62), y0=0, y1=12, material="Slate", color="#8A7050"),
    dict(id="Bld_SqNW",      zone=5, rect=R(-100, -112, 19, -62), y0=0, y1=12, material="Slate", color="#94785A"),
    dict(id="Bld_SqNE",      zone=5, rect=R(45, -130, 62, -62),   y0=0, y1=10, material="Slate", color="#8F7556"),
    dict(id="Bld_SqE",       zone=5, rect=R(62, -112, 200, -12),  y0=0, y1=12, material="Slate", color="#8A7050"),
    dict(id="Bld_PathN1",    zone=5, rect=R(62, -12, 200, 28),    y0=0, y1=12, material="Slate", color="#94785A"),
    dict(id="Bld_PathS1",    zone=5, rect=R(62, 42, 144, 78),     y0=0, y1=12, material="Slate", color="#8F7556"),
    dict(id="Bld_PathS2",    zone=5, rect=R(156, 28, 200, 78),    y0=0, y1=12, material="Slate", color="#8A7050"),
    # village wall either side of the gate
    dict(id="VillageWallW",  zone=1, rect=R(-150, 288, -18, 290), y0=0, y1=10, material="Slate", color="#9A7B5A"),
    dict(id="VillageWallE",  zone=1, rect=R(18, 288, 190, 290),   y0=0, y1=10, material="Slate", color="#9A7B5A"),
    dict(id="GatePostW",     zone=1, rect=R(-18, 287, -12, 291),  y0=0, y1=16, material="Slate", color="#7E6448"),
    dict(id="GatePostE",     zone=1, rect=R(12, 287, 18, 291),    y0=0, y1=16, material="Slate", color="#7E6448"),
    dict(id="GateSign",      zone=1, rect=R(-18, 288, 18, 290),   y0=16, y1=21, material="WoodPlanks", color="#5B4632", ar="لوحة: وادي السكون"),
    # collapsed archway that seals the street from the square (an invisible blocker sits on top)
    dict(id="Debris_SquareSouth", zone=2, rect=R(-18, 62, 18, 70), y0=0, y1=7, material="Rock", color="#6D6150", ar="ركام البوابة المنهارة"),
    # landmarks / puzzle anchors (rough volumes; replaced by models in Phase 2)
    dict(id="Car_Rakan",     zone=1, rect=R(-11, 398, -5, 410),   y0=0, y1=5, material="Metal", color="#2E3238", ar="سيارة راكان"),
    dict(id="Car_Abandoned", zone=2, rect=R(3, 220, 9, 232),      y0=0, y1=5, material="Metal", color="#4A3B32", ar="سيارة مهجورة"),
    dict(id="Payphone",      zone=1, rect=R(21, 297, 23, 299),    y0=0, y1=6, material="Metal", color="#2F4F4F", ar="الهاتف القديم"),
    dict(id="Transformer",   zone=2, rect=R(-18, 188, -15, 192),  y0=0, y1=6, material="Metal", color="#555A5E", ar="محوّل الكهرباء المحترق"),
    # well head (a ring around the shaft hole)
    dict(id="WellHead_N", zone=6, rect=R(-30, -33, -20, -32), y0=0, y1=3.5, material="Cobblestone", color="#6F6656"),
    dict(id="WellHead_S", zone=6, rect=R(-30, -24, -20, -23), y0=0, y1=3.5, material="Cobblestone", color="#6F6656"),
    dict(id="WellHead_W", zone=6, rect=R(-30, -32, -29, -24), y0=0, y1=3.5, material="Cobblestone", color="#6F6656"),
    dict(id="WellHead_E", zone=6, rect=R(-21, -32, -20, -24), y0=0, y1=3.5, material="Cobblestone", color="#6F6656"),
    # railings around the staircase pit in the blockhouse and the stairwell on the upper floor
    dict(id="Rail_PitW",  zone=7, rect=R(25, -108, 26, -80),   y0=0, y1=3.5, material="Metal", color="#3C3F42"),
    dict(id="Rail_PitE",  zone=7, rect=R(38, -108, 39, -80),   y0=0, y1=3.5, material="Metal", color="#3C3F42"),
    dict(id="Rail_StairU_E", zone=3, rect=R(-50, 163, -49, 175), y0=14, y1=17.5, material="Wood", color="#5B4632"),
    dict(id="Rail_StairU_S", zone=3, rect=R(-56, 175, -49, 176), y0=14, y1=17.5, material="Wood", color="#5B4632"),
    # header over the point where the staircase pit becomes an enclosed tunnel
    dict(id="StairTunnelHeader", zone=7, rect=R(27, -109, 37, -108), y0=-4.5, y1=0, material="Concrete", color="#555555"),
    # Farewell Hill plateau and the acacia tree
    dict(id="Hill_Plateau", zone=11, rect=R(-255, 140, -175, 240), y0=-4, y1=20, material="Sandstone", color="#9B7F5C"),
    dict(id="Acacia_Trunk", zone=11, rect=R(-216, 189, -214, 191), y0=20, y1=30, material="Wood", color="#4B3A2A", ar="شجرة السدر"),
    dict(id="Acacia_Crown", zone=11, rect=R(-224, 181, -206, 199), y0=30, y1=34, material="Grass", color="#4F5B3A"),
]

# ---------------------------------------------------------------- sloped ramps (rotated slabs; steps are added in the art pass)
# axis: the horizontal direction of travel. a0/y0 is one end, a1/y1 the other. c0..c1 = cross-axis extent.
RAMPS = [
    dict(id="House_Stairs",  zone=3,  axis="z", a0=180, y0=0, a1=163, y1=14, c0=-56, c1=-50, thickness=1, material="WoodPlanks", color="#6B4F36"),
    dict(id="Hill_Ramp",     zone=11, axis="x", a0=-140, y0=0, a1=-175, y1=20, c0=182, c1=198, thickness=2, material="Ground", color="#6B5A40"),
]

# ---------------------------------------------------------------- sloped tunnels (floor + ceiling + side walls)
# ceil_from: the ceiling is only built between ceil_from and a1 (the start may be open to a room above).
# walls: side wall pieces [a0, a1, ybottom, ytop], both sides.
TUNNELS = [
    dict(id="ShelterStairs", zone=7, ar="درج الملجأ الطويل", en="Long Shelter Staircase",
         axis="z", a0=-80, y0=0, a1=-148, y1=-40, c0=27, c1=37, height=12, ceil_from=-108,
         walls=[[-80, -108, -41, 0], [-108, -148, -41, -4]], material="Concrete", color="#5E5E5E", light=True),
    dict(id="M_SegB", zone=9, ar="ممر الذكريات (ب)", en="Memory Corridor B",
         axis="z", a0=-257, y0=-40, a1=126, y1=-16, c0=-140, c1=-130, height=12, ceil_from=-257,
         walls=[[-257, 126, -41, -3]], material="Concrete", color="#4E4A57", light=True),
]

# ---------------------------------------------------------------- ladders (TrussPart; height must be a multiple of 2)
TRUSSES = [
    dict(id="Ladder_Well",    zone=6, x=-25, z=-25, y0=-40, height=44),   # well shaft: back to the square
    dict(id="Ladder_Hatch",   zone=9, x=-91, z=131, y0=-16, height=18),   # end of the Memory Corridor: up into the storeroom
    dict(id="Ladder_Roof",    zone=3, x=-94, z=129, y0=14,  height=16),   # roof access (secret box on the roof)
]

# ---------------------------------------------------------------- invisible boundaries (play area limits)
BOUNDARIES = [
    dict(id="Bnd_EntranceW",  rect=R(-61, 290, -60, 461), y0=0, y1=60),
    dict(id="Bnd_EntranceE",  rect=R(60, 290, 61, 461),   y0=0, y1=60),
    dict(id="Bnd_EntranceS",  rect=R(-60, 460, 60, 461),  y0=0, y1=60),
    dict(id="Bnd_GateTop",    rect=R(-18, 288, 18, 290),  y0=21, y1=60),
    dict(id="Bnd_Debris",     rect=R(-18, 62, 18, 70),    y0=0, y1=60),
    dict(id="Bnd_HillW",      rect=R(-261, 99, -260, 261), y0=-4, y1=80),
    dict(id="Bnd_HillN",      rect=R(-260, 99, -112, 100), y0=-4, y1=80),
    dict(id="Bnd_HillS",      rect=R(-260, 260, -112, 261), y0=-4, y1=80),
    dict(id="Bnd_HillNE",     rect=R(-113, 100, -112, 118), y0=-4, y1=80),
]

# ---------------------------------------------------------------- markers
# Checkpoints: where the team respawns after a wipe or a round retry. look = point to face.
CHECKPOINTS = [
    dict(id="CP01_Arrival",   zone=1,  ar="الوصول",            pos=(0, 3, 438),    look=(0, 3, 300)),
    dict(id="CP02_House",     zone=3,  ar="فناء البيت",         pos=(-30, 3, 160),  look=(-45, 3, 136)),
    dict(id="CP03_School",    zone=4,  ar="ساحة المدرسة",       pos=(30, 3, 205),   look=(60, 3, 205)),
    dict(id="CP04_Square",    zone=5,  ar="ساحة القرية",        pos=(45, 3, 35),    look=(0, 3, 0)),
    dict(id="CP05_Shelter",   zone=7,  ar="قاعة الملجأ",        pos=(32, -37, -165), look=(32, -37, -200)),
    dict(id="CP06_Monitor",   zone=8,  ar="غرفة المراقبة",      pos=(-81, -37, -255), look=(-81, -37, -278)),
    dict(id="CP07_Storeroom", zone=3,  ar="المخزن",            pos=(-88, 3, 140),  look=(-93, 3, 150)),
    dict(id="CP08_Hill",      zone=11, ar="تلة الوداع",         pos=(-185, 23, 190), look=(-215, 23, 190)),
]

# Monster markers: spawn = where the entity is created for that act. observe = scripted
# appearance points (it never paths there). patrol = PathfindingService waypoints.
MONSTER_POINTS = [
    dict(id="MS_Street_Roof",     zone=2,  type="observe", pos=(40, 10, 69),     ar="فوق الكشك آخر الشارع"),
    dict(id="MS_House_Window",    zone=3,  type="observe", pos=(-68, 14, 179),   ar="خلف نافذة غرفة الضيوف"),
    dict(id="MS_School_CorrEnd",  zone=4,  type="observe", pos=(157, 0, 146),    ar="نهاية الممر"),
    dict(id="MS_School_Spawn",    zone=4,  type="spawn",   pos=(150, 0, 125),    ar="ظهور المطاردة: مكتب المدير"),
    dict(id="MP_School_1",        zone=4,  type="patrol",  pos=(45, 0, 146)),
    dict(id="MP_School_2",        zone=4,  type="patrol",  pos=(100, 0, 146)),
    dict(id="MP_School_3",        zone=4,  type="patrol",  pos=(155, 0, 146)),
    dict(id="MS_Well",            zone=6,  type="observe", pos=(-25, 0, -19),    ar="بجانب البئر"),
    dict(id="MS_Shelter_Spawn",   zone=7,  type="spawn",   pos=(69, -40, -262),  ar="الجناح المغلق"),
    dict(id="MP_Shelter_Hall",    zone=7,  type="patrol",  pos=(32, -40, -164)),
    dict(id="MP_Shelter_Gen",     zone=7,  type="patrol",  pos=(76, -40, -165)),
    dict(id="MP_Shelter_Main",    zone=7,  type="patrol",  pos=(32, -40, -206)),
    dict(id="MP_Shelter_X1",      zone=7,  type="patrol",  pos=(-90, -40, -237)),
    dict(id="MP_Shelter_X2",      zone=7,  type="patrol",  pos=(-40, -40, -237)),
    dict(id="MP_Shelter_X3",      zone=7,  type="patrol",  pos=(8, -40, -237)),
    dict(id="MP_Shelter_X4",      zone=7,  type="patrol",  pos=(67, -40, -237)),
    dict(id="MP_Shelter_Control", zone=7,  type="patrol",  pos=(67, -40, -215)),
    dict(id="MP_Shelter_RoomA",   zone=7,  type="patrol",  pos=(8, -40, -215)),
    dict(id="MP_Shelter_RoomB",   zone=7,  type="patrol",  pos=(-31, -40, -215)),
    dict(id="MP_Shelter_RoomC",   zone=7,  type="patrol",  pos=(-40, -40, -262)),
    dict(id="MS_Memory_Behind",   zone=9,  type="observe", pos=(-135, -38, -150), ar="خلف اللاعب في الممر"),
    dict(id="MS_Hill_Tree",       zone=11, type="observe", pos=(-222, 20, 186),  ar="عند الشجرة (النهاية السرية)"),
]

# Puzzle / interactable anchors. Phase 4 replaces each with a real interactable.
PUZZLES = [
    dict(id="P01_Payphone",       zone=1,  pos=(22, 4, 300),      ar="الهاتف القديم يرن: تسجيل نورة"),
    dict(id="P02_Gate",           zone=1,  pos=(0, 4, 291),       ar="البوابة الحديدية (تُفتح بعد المكالمة)"),
    dict(id="P03_FamilyPhoto",    zone=3,  pos=(-71, 5, 127),     ar="صورة العائلة (المجلس)"),
    dict(id="P04_NouraRoomKey",   zone=3,  pos=(-97, 3, 170),     ar="مفتاح غرفة نورة (درج غرفة الوالدين)"),
    dict(id="P05_TapeRecorder",   zone=10, pos=(-46, 17, 130),    ar="جهاز التسجيل: التسجيل الأول"),
    dict(id="P06_NouraNotebook",  zone=10, pos=(-58, 15, 141),    ar="دفتر نورة (تحت السرير)"),
    dict(id="P07_Doll",           zone=10, pos=(-56, 16, 131),    ar="دمية نورة (حدث تغيّر المكان)"),
    dict(id="P08_WoodenBox",      zone=10, pos=(-45, 15, 143),    ar="الصندوق الخشبي (يُفتح في النهاية)"),
    dict(id="P09_SchoolKey",      zone=3,  pos=(-43, 5, 130),     ar="ميدالية مفاتيح الأب: مفتاح المدرسة"),
    dict(id="P10_Trapdoor",       zone=3,  pos=(-93, 1, 131),     ar="باب أرضي مقفل من الأسفل"),
    dict(id="P11_Drawing1",       zone=4,  pos=(53, 5, 113),      ar="الرسمة الأولى (الفصل الأول)"),
    dict(id="P12_Drawing2",       zone=4,  pos=(60, 5, 177),      ar="الرسمة الثانية (غرفة الأنشطة)"),
    dict(id="P13_Drawing3",       zone=4,  pos=(109, 5, 113),     ar="الرسمة الثالثة (الفصل الأخير)"),
    dict(id="P14_DrawingBoard",   zone=4,  pos=(158, 5, 125),     ar="لوحة ترتيب الرسومات حسب التاريخ"),
    dict(id="P15_Cabinet",        zone=4,  pos=(130, 3, 113),     ar="الخزانة: مفتاح الملجأ"),
    dict(id="P16_SchoolBell",     zone=4,  pos=(100, 10, 141),    ar="جرس المدرسة"),
    dict(id="P17_WellCrank",      zone=6,  pos=(-25, 4, -28),     ar="بكرة البئر: المفتاح المخفي (سر)"),
    dict(id="P18_ShelterDoor",    zone=7,  pos=(32, 4, -62),      ar="الباب الحديدي للملجأ"),
    dict(id="P19_Generator",      zone=7,  pos=(80, -37, -175),   ar="المولد: مصدر الكهرباء"),
    dict(id="P20_ControlPanel",   zone=7,  pos=(67, -37, -228),   ar="لوحة التحكم: فتح الأبواب الإلكترونية"),
    dict(id="P21_File1",          zone=7,  pos=(0, -37, -225),    ar="الملف الأول"),
    dict(id="P22_File2",          zone=7,  pos=(-45, -37, -225),  ar="الملف الثاني"),
    dict(id="P23_File3",          zone=7,  pos=(-55, -37, -275),  ar="الملف الثالث"),
    dict(id="P24_FatherTape",     zone=8,  pos=(-81, -37, -276),  ar="تسجيل الأب"),
    dict(id="P25_MonitorConsole", zone=8,  pos=(-70, -37, -278),  ar="شاشات المراقبة"),
    dict(id="P26_RadioCode",      zone=7,  pos=(20, -37, -276),   ar="رسالة سرية (غرفة اللاسلكي)"),
    dict(id="P27_FatherSmallKey", zone=9,  pos=(-102, -13, 131),  ar="مفتاح الأب الصغير: يفتح الصندوق"),
    dict(id="P28_RoofSecretBox",  zone=3,  pos=(-60, 29, 178),    ar="صندوق النهاية السرية (السطح)"),
    dict(id="P29_FarewellPoint",  zone=11, pos=(-212, 21, 192),   ar="نقطة الوداع: تحديد النهاية"),
]

# Cinematic camera anchors: pos = camera position, look = point it looks at.
CINEMATICS = [
    dict(id="C01_Arrival",     zone=1,  pos=(0, 14, 468),     look=(0, 4, 400),   ar="وصول راكان"),
    dict(id="C02_Phone",       zone=1,  pos=(32, 7, 308),     look=(22, 4, 298),  ar="رنين الهاتف"),
    dict(id="C03_StreetShadow", zone=2, pos=(0, 6, 160),      look=(40, 12, 69),  ar="الظل فوق الكشك"),
    dict(id="C04_DollMoved",   zone=10, pos=(-44, 22, 144),   look=(-56, 16, 131), ar="الدمية في مكان مختلف"),
    dict(id="C05_HouseWindow", zone=3,  pos=(-35, 5, 198),    look=(-68, 18, 182), ar="ظل في النافذة"),
    dict(id="C06_SchoolBell",  zone=4,  pos=(45, 7, 146),     look=(157, 5, 146), ar="الجرس والظل آخر الممر"),
    dict(id="C07_Well",        zone=6,  pos=(5, 6, 10),       look=(-25, 4, -22), ar="الظل عند البئر"),
    dict(id="C08_Descent",     zone=7,  pos=(32, 6, -66),     look=(32, -20, -115), ar="النزول إلى الملجأ"),
    dict(id="C09_Monitors",    zone=8,  pos=(-66, -32, -250), look=(-81, -35, -279), ar="الشاشات تعرض ليلة 2008"),
    dict(id="C10_MemoryA",     zone=9,  pos=(-132, -30, -200), look=(-139, -32, -150), ar="ذكرى: انتظار نورة عند الباب"),
    dict(id="C11_MemoryB",     zone=9,  pos=(-132, -26, -40), look=(-139, -28, 0),  ar="ذكرى: ليلة العاصفة"),
    dict(id="C12_MemoryC",     zone=9,  pos=(-132, -21, 70),  look=(-139, -22, 110), ar="ذكرى: الإخلاء والفراق"),
    dict(id="C13_FinalRecording", zone=10, pos=(-44, 21, 145), look=(-58, 15, 128), ar="التسجيل الأخير"),
    dict(id="C14_Ending1_Street", zone=2, pos=(0, 8, 150),    look=(0, 4, 290),   ar="النهاية 1: الوداع"),
    dict(id="C15_Ending2_Roof",   zone=3, pos=(-48, 34, 180), look=(0, 10, 60),   ar="النهاية 2: الرسالة الأخيرة"),
    dict(id="C16_Ending3_Hill",   zone=11, pos=(-180, 27, 205), look=(-218, 24, 188), ar="النهاية 3: لم يكن وحده"),
]

# Zone trigger volumes: [x0, y0, z0, x1, y1, z1]. Higher priority wins where boxes overlap.
TRIGGERS = [
    dict(zone=1,  priority=1, box=(-60, -1, 290, 60, 40, 460)),
    dict(zone=2,  priority=1, box=(-18, -1, 62, 18, 40, 290)),
    dict(zone=3,  priority=2, box=(-112, -1, 118, -20, 40, 202)),
    dict(zone=4,  priority=2, box=(20, -1, 78, 172, 40, 232)),
    dict(zone=5,  priority=1, box=(-60, -1, -60, 60, 40, 60)),
    dict(zone=5,  priority=1, box=(60, -1, 28, 156, 40, 78)),
    dict(zone=6,  priority=3, box=(-34, -1, -37, -16, 15, -19)),
    dict(zone=6,  priority=3, box=(-30, -42, -150, -20, -1, -22)),
    dict(zone=7,  priority=2, box=(19, -42, -111, 45, 14, -61)),
    dict(zone=7,  priority=2, box=(-101, -42, -282, 97, -26, -146)),
    dict(zone=7,  priority=2, box=(26, -42, -149, 38, 0, -108)),
    dict(zone=8,  priority=4, box=(-101, -42, -281, -61, -26, -243)),
    dict(zone=9,  priority=3, box=(-142, -42, -268, -101, -26, -256)),
    dict(zone=9,  priority=3, box=(-142, -42, -257, -128, -2, 126)),
    dict(zone=9,  priority=3, box=(-142, -18, 125, -89, 0, 137)),
    dict(zone=10, priority=5, box=(-63, 13, 125, -41, 28, 147)),
    dict(zone=11, priority=2, box=(-260, -4, 100, -112, 60, 260)),
]

# The intended critical path for timing and pathfinding checks (outdoor and indoor waypoints).
CRITICAL_PATH = [
    ("CP01 الوصول",            (0, 3, 438)),
    ("P01 الهاتف",             (20, 3, 302)),
    ("البوابة",                (0, 3, 286)),
    ("بوابة البيت",            (-16, 3, 160)),
    ("الدهليز",                (-49, 3, 136)),
    ("الممر الأرضي",           (-49, 3, 152)),
    ("غرفة الوالدين",          (-89, 3, 170)),
    ("الممر الأرضي",           (-49, 3, 152)),
    ("أسفل الدرج",             (-46, 3, 181)),
    ("أعلى الدرج",             (-53, 17, 161)),
    ("غرفة نورة",              (-52, 17, 136)),
    ("أعلى الدرج",             (-53, 17, 161)),
    ("أسفل الدرج",             (-46, 3, 181)),
    ("الدهليز",                (-49, 3, 136)),
    ("بوابة البيت",            (-16, 3, 160)),
    ("بوابة المدرسة",          (16, 3, 205)),
    ("مدخل الممر",             (36, 3, 146)),
    ("الفصل الأول",            (53, 3, 125)),
    ("غرفة الأنشطة",           (60, 3, 166)),
    ("الفصل الأخير",           (109, 3, 125)),
    ("مكتب المدير",            (142, 3, 125)),
    ("مخرج الممر",             (165, 3, 146)),
    ("البوابة الخلفية",        (150, 3, 76)),
    ("منعطف الممر",            (150, 3, 35)),
    ("الساحة",                 (40, 3, 35)),
    ("باب الملجأ",             (32, 3, -66)),
    ("أسفل الدرج",             (32, -37, -150)),
    ("المولد",                 (76, -37, -165)),
    ("القاعة",                 (32, -37, -165)),
    ("الممر العرضي",           (32, -37, -237)),
    ("لوحة التحكم",            (67, -37, -220)),
    ("الملف 1",                (8, -37, -215)),
    ("الملف 2",                (-31, -37, -215)),
    ("الملف 3",                (-40, -37, -262)),
    ("غرفة المراقبة",          (-81, -37, -262)),
    ("ممر الذكريات",           (-135, -37, -262)),
    ("نهاية الممر",            (-135, -13, 131)),
    ("السلم",                  (-93, -13, 131)),
    ("المخزن",                 (-90, 3, 140)),
    ("الممر الأرضي",           (-80, 3, 152)),
    ("أسفل الدرج",             (-46, 3, 181)),
    ("أعلى الدرج",             (-53, 17, 161)),
    ("غرفة نورة",              (-52, 17, 136)),
    ("أعلى الدرج",             (-53, 17, 161)),
    ("أسفل الدرج",             (-46, 3, 181)),
    ("الممر الأرضي",           (-80, 3, 152)),
    ("الفناء الجنوبي",         (-60, 3, 192)),
    ("البوابة الخلفية للبيت",  (-112, 3, 190)),
    ("أسفل التلة",             (-136, 3, 190)),
    ("قمة التلة",              (-185, 23, 190)),
    ("نقطة الوداع",            (-212, 23, 192)),
]
