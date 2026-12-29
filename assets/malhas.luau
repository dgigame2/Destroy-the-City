-- Remonta as malhas que ficam no PLACE (o Rojo ao vivo não grava MeshId).
-- Uso: no Studio, modo Edit e Rojo conectado, colar tudo na Command Bar, dar Enter e salvar o place (Ctrl+S).
-- Pode rodar de novo: só cria o que falta.
local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- cidade (ReplicatedStorage.Assets): modelos Plane, FoodCart, FruitStand, StopSign, SpeedSign, BumpSign, ControlTower, Hangar, GasStation, Lamp, Doghouse, Fence, Gate, Cottage, Bungalow, CornerStore, House, Townhouse, GableHouse (Villa), Mansion (BigHouse), Grocery/Bakery/FlowerShop (Shop e Cafe), Church, Office, Apartment, FactoryHall, WaterTower, Warehouse, CoolingTower, OilTank, Crane, RedTower, Stadium. Sem a casa verde antiga (BigHouse.glb): sem uso desde 26/11
local CITY = {
	M_VortexSwirl = 139852818547297, -- redemoinho da Vortex Slam (assets/blender/build_swirl.py, asset 140144959187218)
	-- destroços das explosões dos Objetos (assets/blender/ObjectFx/Destrocos.glb, Model 103378791860494)
	M_DX_Chapa = 137871819185534,
	M_DX_Torta = 89499131628290,
	M_DX_Viga = 80764860945783,
	M_DX_Porca = 81826443137043,
	M_DX_Pedra = 73731253583883,
	M_DX_Tabua = 72580289317050,
	M_DX_Bomba = 97115217574527, -- bomba do Plane (Bomba.glb, Model 103153212198766)
	-- bonecos dos Objetos (assets/blender/ObjectFx/jogo; Models 127043599590966, 82338380113890 e 88756492789848)
	M_DX_ATM_corpo = 103946324824503,
	M_DX_Alvo = 106593239625457,
	M_DX_BabyDragon_corpo = 129659587152269, -- com ossos: Model 100557246208888 (assets/blender/DragaoRoxo/jogo/Dragao.glb)
	M_DX_BankVault_corpo = 89629916180611,
	M_DX_BankVault_porta = 121808181842802,
	M_DX_BankVault_volante = 98415044765035,
	M_DX_Carga = 139020403086003,
	M_DX_CargoShip_corpo = 84074423133684,
	M_DX_Cow_corpo = 137370542726422,
	M_DX_Crane_corpo = 116609047228547,
	M_DX_Disco1 = 85348099730069,
	M_DX_Disco2 = 72056912937910,
	M_DX_Disco3 = 136030348567842,
	M_DX_Excavator_braco = 108871900342440,
	M_DX_Excavator_corpo = 138894504006390,
	M_DX_Excavator_giro = 94413742797053,
	M_DX_Excavator_lanca = 111990249197942,
	M_DX_Excavator_pa = 129785782249907,
	M_DX_Foguetinho = 112530787976569,
	M_DX_Helicopter_cauda = 93212755128603,
	M_DX_Helicopter_corpo = 78951936636650,
	M_DX_Helicopter_rotor = 135278902500817,
	M_DX_Jet_corpo = 101357558373649,
	M_DX_Meteor_corpo = 109845050494322,
	M_DX_MiniBlackHole_corpo = 88366539635406,
	M_DX_Onda = 104797192924259,
	M_DX_Racha = 88582051723531,
	M_DX_Rocket_corpo = 126021169095843,
	M_DX_Satellite_corpo = 125856670726060,
	M_DX_Shark_corpo = 90958825508718,
	M_DX_Skyscraper_corpo = 137231472685802,
	M_DX_Submarine_corpo = 102723738196492,
	M_DX_Submarine_helice = 113353169995107,
	M_DX_Torpedo = 118602028170527,
	M_DX_Train_corpo = 70396003535889,
	M_VortexWave = 124204408384998, -- onda da Vortex Slam (assets/blender/build_gust.py, asset 82052782008346)
	M_TidalWave = 139273606151551, -- onda do Tidal Surge v3, espuma em creme e crista enrolada (assets/blender/build_wave.py, asset 132662478955423; textura = TIDAL_WAVE_PALETTE)
	M_CloudV4 = 105223149652364, -- nuvem do raio nível 12 (assets/blender/Cloud_v4.glb = Model 71048835767816; textura Cloud_v4_Palette = Image 112726398568713, em LightningFxConfig.Cloud.Texture)
	M_CloudV4Bolts = 99948796436380, -- 6 raios finos Neon (Cloud_v4_Bolts.glb = Model 92589267087336)
	M_WhirlpoolV2 = 116934621242503, -- redemoinho do Maelstrom (assets/blender/Whirlpool_v2.glb = Model 130179636967512; textura embutida = Image 97011524312756, em WhirlpoolFxConfig.Texture)
	M_WhirlpoolV3 = 110829995555122, -- redemoinho raso do Maelstrom, v3b (assets/blender/Whirlpool_v3b.glb = Model 70906180908634, faixa branca do meio mais fina; era v3: Model 93206112385803, mesh 114886829296927); textura embutida = Image 73790697838327, em WhirlpoolFxConfig.Models
	-- fumaça do Ashfall v3 (assets/blender/Ash_*_v3.glb; Models 106840934487994/110938582811369/107345727095805/97407610429782/89593824323518/127311218119871; textura Ash_Palette_v3 = Image 118706569075614, em AshfallFxConfig.Texture)
	M_AshCore = 81850084226273,
	M_AshRingA = 132159380454860,
	M_AshRingB = 137090540351278,
	M_AshRingC = 137921431982445,
	M_AshPuffA = 108278177357148,
	M_AshPuffB = 132449467354318,
	M_BumpSign_Metal = 96867085144127,
	M_BumpSign_Steel = 104465589338823,
	M_BumpSign_Tire = 91560780646609,
	M_BumpSign_ToyYellow = 131295187227240,
	M_Bungalow_FenceWood = 97336614570253,
	M_Bungalow_HouseTrim = 122924385301513,
	M_Bungalow_HouseWall = 83580537535590,
	M_Bungalow_Leaves = 122966303685787,
	M_Bungalow_PlaneBody = 79568234686955,
	M_Bungalow_RoofOrange = 111908135128873,
	M_Bungalow_Steel = 139986555546175,
	M_Bungalow_ToyDark = 88819073534841,
	M_Bungalow_ToyLeg = 118297746230286,
	M_Bungalow_ToyRed = 91563603729718,
	M_Bungalow_TruckCab = 88563103404807,
	M_Cottage_FenceWood = 82214914325602,
	M_Cottage_HouseTrim = 130246685857489,
	M_Cottage_HouseWall = 88310276811458,
	M_Cottage_Leaves = 93626762507372,
	M_Cottage_Light = 75480068008267,
	M_Cottage_PlaneBody = 111980447489686,
	M_Cottage_Steel = 114811378982846,
	M_Cottage_ToyDark = 85648051238886,
	M_Cottage_ToyLeg = 122369627797980,
	M_Cottage_ToyRed = 99797761176021,
	M_Cottage_TruckCab = 108584982178477,
	M_House_FenceWood = 101062647263681,
	M_House_HouseTrim = 89085060862183,
	M_House_HouseWall = 139275314428030,
	M_House_Leaves = 139442484183576,
	M_House_Steel = 128310395883913,
	M_House_TowerBlue = 90425261889799,
	M_House_ToyLeg = 114464988008525,
	M_House_TruckCab = 135135560293464,
	M_ControlTower_Light = 124300606165845,
	M_ControlTower_PlaneBody = 113478704952683,
	M_ControlTower_PlaneFlap = 112573973254355,
	M_ControlTower_TowerBlue = 127731386343550,
	M_ControlTower_TowerGlass = 125059383553271,
	M_ControlTower_TowerNavy = 131093135296483,
	M_ControlTower_TowerRoof = 101567719353129,
	M_ControlTower_TruckCab = 97709914084410,
	M_Doghouse_CanopyTop = 118289548247490,
	M_Doghouse_PlaneBody = 73518219046754,
	M_Doghouse_PlaneFlap = 81847232250088,
	M_Doghouse_ToyLeg = 137585792985287,
	M_Doghouse_ToyRed = 80439827899409,
	M_Fence_Bark = 134311791825511,
	M_Fence_ToyLeg = 87160820436801,
	M_Gate_Bark = 134311791825511,
	M_Gate_Steel = 134190403150266,
	M_Gate_ToyLeg = 87282607008517,
	M_FoodCart_Awning = 124334069307458,
	M_FoodCart_Beam = 127993901702638,
	M_FoodCart_Plank = 125921598397829,
	M_FoodCart_Stripe = 127140715069357,
	M_FruitStand_Awning = 102187500468820,
	M_FruitStand_Beam = 101391494309716,
	M_FruitStand_Metal = 72567699403636,
	M_FruitStand_PlaneBody = 105172486518563,
	M_FruitStand_Stripe = 128802155009115,
	M_FruitStand_ToyRed = 120678264705823,
	M_FruitStand_ToyYellow = 76737273609342,
	M_FruitStand_TruckGreen = 90814545628116,
	M_GasStation_Canopy = 135713411527572,
	M_GasStation_Glass = 89006998668970,
	M_GasStation_Light = 129470281934910,
	M_GasStation_PlaneBody = 97686684164937,
	M_GasStation_PlaneFlap = 127173270277720,
	M_GasStation_Steel = 82648937110222,
	M_GasStation_ToyDark = 89432472523224,
	M_GasStation_ToyRed = 111623971768461,
	M_GasStation_ToyYellow = 111279740619295,
	M_GasStation_Window = 109395103534917,
	M_Hangar_Cardboard = 109652342817186,
	M_Hangar_Cone = 100989787412514,
	M_Hangar_Light = 98410387533356,
	M_Hangar_Metal = 140373086745676,
	M_Hangar_PlaneBody = 129749769876629,
	M_Hangar_Steel = 126885310579780,
	M_Hangar_Tire = 113072834470270,
	M_Hangar_TowerBlue = 114882279553888,
	M_Hangar_TowerNavy = 128123397344445,
	M_Hangar_Window = 90506420529600,
	M_Hangar_ToyYellow = 84653891900003,
	M_Lamp_Light = 80333293654904,
	M_Lamp_Metal = 109028685325717,
	M_Lamp_PlaneFlap = 81759282013881,
	M_Plane_Accent = 101811346575192,
	M_Plane_Concrete = 75721498333183,
	M_Plane_PlaneBand = 101660726036055,
	M_Plane_PlaneWindow = 127215648204394,
	M_Plane_Steel = 132031281506352,
	M_Plane_Tire = 113807788506648,
	M_Plane_ToyDark = 84476029028352,
	M_Plane_WallWhite = 72999512211912,
	M_SpeedSign_Metal = 96867085144127,
	M_SpeedSign_PlaneBody = 122673434624464,
	M_SpeedSign_Steel = 104465589338823,
	M_SpeedSign_Tire = 94370521830375,
	M_SpeedSign_ToyRed = 106116492574588,
	M_StopSign_Metal = 96867085144127,
	M_StopSign_PlaneBody = 86483876749273,
	M_StopSign_Steel = 104465589338823,
	M_StopSign_ToyRed = 107371774685569,
	M_GableHouse_FenceWood = 117990111450797,
	M_GableHouse_Glass = 90141209911418,
	M_GableHouse_HouseWall = 98171781837035,
	M_GableHouse_Leaves = 98598320754286,
	M_GableHouse_Light = 92443918032765,
	M_GableHouse_PlaneFlap = 129556195122689,
	M_GableHouse_RoofNavy = 111586406159309,
	M_GableHouse_Steel = 125577830444552,
	M_GableHouse_TowerBlue = 111025324729834,
	M_GableHouse_ToyDark = 130430062607032,
	M_GableHouse_ToyLeg = 118765017037397,
	M_GableHouse_TruckCab = 72454972032794,
	M_Mansion_Glass = 110705689842332,
	M_Mansion_HouseWall = 89182216743613,
	M_Mansion_Leaves = 87239427700882,
	M_Mansion_Light = 107255673313974,
	M_Mansion_Metal = 86037459658018,
	M_Mansion_PlaneFlap = 70871537334488,
	M_Mansion_RoofClay = 76029650401234,
	M_Mansion_Steel = 104947100850870,
	M_Mansion_TowerBlue = 81977531360775,
	M_Mansion_ToyBlueDark = 117822378826035,
	M_Mansion_ToyDark = 132584829161881,
	M_Mansion_ToyRed = 88549833149468,
	M_Mansion_TruckCab = 77861657366103,
	M_Museum_Accent = 125786434457856,
	M_Museum_Dome = 79645351643063,
	M_Museum_Light = 135528932406767,
	M_Museum_Stone = 97892421476960,
	M_Museum_Trim = 108550246629941,
	M_Museum_WallWhite = 71681498854613,
	M_Museum_Window = 120578897082753,
	M_Townhouse_Glass = 104360333799989,
	M_Townhouse_HouseWall = 102183167177400,
	M_Townhouse_Leaves = 78838260038733,
	M_Townhouse_Light = 132247848853394,
	M_Townhouse_PlaneFlap = 116796444613053,
	M_Townhouse_RoofBrown = 78394653298059,
	M_Townhouse_RoofNavy = 122826924748810,
	M_Townhouse_Steel = 123599624818685,
	M_Townhouse_TowerBlue = 108323829984954,
	M_Townhouse_ToyDark = 119463321079276,
	M_Townhouse_ToyRed = 72353918825837,
	M_Townhouse_TruckCab = 103747577894445,
	M_Bakery_FenceWood = 118345710656582,
	M_Bakery_HouseTrim = 92419560495280,
	M_Bakery_HouseWall = 117460136073836,
	M_Bakery_Leaves = 100177025374388,
	M_Bakery_Light = 103039742418462,
	M_Bakery_PlaneFlap = 76242514144445,
	M_Bakery_RoofOrange = 111440784903400,
	M_Bakery_ToyBlue = 124306848459601,
	M_Bakery_ToyDark = 80858997063031,
	M_Bakery_ToyLeg = 118407137439774,
	M_Bakery_ToyRed = 91792353384374,
	M_Bakery_ToyYellow = 76837810452872,
	M_Bakery_TruckCab = 113343916733210,
	M_Bakery_WallWhite = 125706798516354,
	M_FlowerShop_FlowerPink = 126023217091151,
	M_FlowerShop_Glass = 74616328823003,
	M_FlowerShop_HouseTrim = 138168010414305,
	M_FlowerShop_HouseWall = 72468198627887,
	M_FlowerShop_Leaves = 119125965823129,
	M_FlowerShop_Light = 124348110880204,
	M_FlowerShop_PinkLight = 109566683288916,
	M_FlowerShop_TowerNavy = 75625517093040,
	M_FlowerShop_ToyBlue = 103255473380986,
	M_FlowerShop_ToyLeg = 129074223373635,
	M_FlowerShop_ToyPurple = 92630609341419,
	M_FlowerShop_ToyYellow = 128223642805771,
	M_FlowerShop_TruckCab = 82772187580171,
	M_FlowerShop_TruckLime = 118718751643262,
	M_FlowerShop_WallWhite = 134046684359263,
	M_Grocery_Glass = 77979780820596,
	M_Grocery_Leaves = 76545468841736,
	M_Grocery_Light = 124348110880204,
	M_Grocery_Plank = 70719272617769,
	M_Grocery_RoofOrange = 132626214424642,
	M_Grocery_ToyBlue = 74166230944135,
	M_Grocery_ToyBlueDark = 88628045134412,
	M_Grocery_ToyDark = 71716726597812,
	M_Grocery_ToyPurple = 119936692860788,
	M_Grocery_ToyRed = 130807009034471,
	M_Grocery_ToyYellow = 114540722448249,
	M_Grocery_TruckCab = 122235195096282,
	M_Grocery_TruckGreen = 112598800207404,
	M_Grocery_TruckLime = 101611407413293,
	M_Grocery_WallWhite = 136449395467947,
	M_Church_ContainerYellow = 88678167295528,
	M_Church_Glass = 99163092275801,
	M_Church_PlaneFlap = 113241859979724,
	M_Church_RoofBrown = 118990696485222,
	M_Church_ToyBlue = 109307277710901,
	M_Church_WallWhite = 90655716817704,
	M_Office_Glass = 115580900600010,
	M_Office_PaleBlue = 85456173981772,
	M_Office_PlaneFlap = 138678319715266,
	M_Office_ToyBlueDark = 98663004609212,
	M_Office_ToyDark = 131853756341161,
	M_Office_ToyMetal = 73419783626204,
	M_Office_TruckCab = 107997659171846,
	M_Office_WallWhite = 136852663456080,
	M_Apartment_ContainerYellow = 83987441002946,
	M_Apartment_Lavender = 118471727847498,
	M_Apartment_TruckCab = 74731856866470,
	M_ApartmentTall_ContainerYellow = 90354554716311,
	M_ApartmentTall_HouseWall = 136109900822155,
	M_ApartmentTall_Leaves = 101737460790299,
	M_ApartmentTall_PlaneFlap = 124777486857294,
	M_ApartmentTall_Steel = 118669596391907,
	M_ApartmentTall_ToyDark = 123509150293946,
	M_ApartmentTall_ToyRed = 74530014418930,
	M_ApartmentTall_TruckCab = 82063876764623,
	M_ApartmentTall_WallWhite = 133978346199458,
	M_GlassTower_ContainerYellow = 136537662715748,
	M_GlassTower_Leaves = 77668559462163,
	M_GlassTower_PlaneFlap = 112153979947089,
	M_GlassTower_ToyCyan = 126486112220312,
	M_GlassTower_ToyDark = 111529879487078,
	M_GlassTower_ToyRed = 135364204938649,
	M_GlassTower_TruckCab = 90931274781123,
	M_GlassTower_WallWhite = 112643930545316,
	M_Supermarket_ContainerYellow = 72211113379052,
	M_Supermarket_FlowerPink = 136623305856468,
	M_Supermarket_Leaves = 136454570532878,
	M_Supermarket_PaleBlue = 88832847932862,
	M_Supermarket_PlaneFlap = 87548340284237,
	M_Supermarket_ToyBlue = 130496031229699,
	M_Supermarket_ToyCyan = 87733700348009,
	M_Supermarket_ToyDark = 114921789474197,
	M_Supermarket_ToyPurple = 92625796964723,
	M_Supermarket_ToyRed = 129644543431128,
	M_Supermarket_WallWhite = 120951930687562,
	M_Hotel_WallWhite = 95375031444215,
	M_Hotel_TruckCab = 107925679236620,
	M_Hotel_PlaneFlap = 85904152684573,
	M_Hotel_ToyDark = 87515274376973,
	M_Hotel_PaleBlue = 97357832286685,
	M_Hotel_Leaves = 130071157147744,
	M_Hotel_ToyBlue = 95150957396905,
	M_Hotel_Light = 128073888141893,
	M_Hotel_GlassBlue = 81767485916016,
	M_SpireTower_Light = 120595029624248,
	M_SpireTower_PlaneFlap = 71282825085850,
	M_SpireTower_Steel = 73232461644281,
	M_SpireTower_ToyCyan = 103797391149162,
	M_SpireTower_ToyDark = 131224415083270,
	M_SpireTower_ToyMetal = 120996597792510,
	M_SpireTower_ToyRed = 102420882786135,
	M_SpireTower_TruckCab = 73486194567977,
	M_SpireTower_WallWhite = 118454980141916,
	M_Tower_ContainerYellow = 129377591640110,
	M_Tower_Leaves = 108937308942570,
	M_Tower_PlaneFlap = 102212516134133,
	M_Tower_RoofClay = 78126964086417,
	M_Tower_Steel = 72195685140191,
	M_Tower_ToyCyan = 123648903945248,
	M_Tower_ToyDark = 133401290705896,
	M_Tower_ToyRed = 135208755261199,
	M_Tower_TruckCab = 83981334170344,
	M_Tower_WallWhite = 71687481357681,
	M_ClockTower_ContainerYellow = 98591158030757,
	M_ClockTower_PlaneFlap = 112603936662011,
	M_ClockTower_RoofBrown = 82065093914556,
	M_ClockTower_ToyBlue = 124265554006261,
	M_ClockTower_ToyRed = 88186662226780,
	M_ClockTower_TowerNavy = 125780714195342,
	M_ClockTower_TruckCab = 72895143317778,
	M_ClockTower_WallWhite = 85588463075060,
	M_OfficeTower_Light = 128770585962397,
	M_OfficeTower_ToyBlue = 135491956664231,
	M_OfficeTower_ToyCyan = 118171638819112,
	M_OfficeTower_ToyDark = 120760044404641,
	M_OfficeTower_ToyMetal = 139651839658315,
	M_OfficeTower_ToyRed = 130382798372053,
	M_OfficeTower_TruckCab = 83659619361665,
	M_OfficeTower_WallWhite = 103361278974199,
	M_Skyscraper_Light = 87142849442286,
	M_Skyscraper_ToyBlue = 115384922245398,
	M_Skyscraper_ToyCyan = 108671860221969,
	M_Skyscraper_ToyDark = 77037337976653,
	M_Skyscraper_ToyMetal = 129983149182784,
	M_Skyscraper_ToyRed = 119691380591548,
	M_Skyscraper_TruckCab = 109126725742971,
	M_Skyscraper_WallWhite = 87370257193459,
	M_Apartment_Glass = 112933857039128,
	M_Apartment_ToyMetal = 85048875350240,
	M_Apartment_ToyRed = 96401458665050,
	M_Apartment_WallWhite = 90320983011751,
	M_WaterTower_PaleSteel = 96430695228899,
	M_WaterTower_ToyCyan = 88924903255694,
	M_WaterTower_ToyRed = 136105453690710,
	M_WaterTower_WallWhite = 121663743583922,
	M_Warehouse_ContainerYellow = 97436558840883,
	M_Warehouse_FenceWood = 82854903568006,
	M_Warehouse_FlowerPink = 79752543594359,
	M_Warehouse_SkyPane = 80828696355343,
	M_Warehouse_PlaneFlap = 122781635523067,
	M_Warehouse_RoofBlue = 127535612042425,
	M_Warehouse_Steel = 88659864205247,
	M_Warehouse_TruckCab = 126543126819183,
	M_Warehouse_WallWhite = 139671320903202,
	M_CoolingTower_ContainerYellow = 70429807404872,
	M_CoolingTower_ToyDark = 100989379207611,
	M_CoolingTower_PaleSteel = 133125430706320,
	M_CoolingTower_PlaneFlap = 94804109940522,
	M_CoolingTower_Steel = 104607360283974,
	M_CoolingTower_WallWhite = 124062851639636,
	M_OilTank_ContainerYellow = 108739766778970,
	M_OilTank_HouseWall = 138078661303336,
	M_OilTank_PlaneFlap = 98689235236873,
	M_OilTank_RoofBlue = 139904578988512,
	M_OilTank_ToyDark = 135692009223859,
	M_Crane_ContainerYellow = 126743476413869,
	M_Crane_PlaneFlap = 99123005919321,
	M_Crane_RoofBlue = 120288037779681,
	M_Crane_ToyDark = 128897308580941,
	M_Crane_TruckCab = 132159200568306,
	M_Crane_WallWhite = 128787364548605,
	M_RedTower_ContainerYellow = 107064527969946,
	M_RedTower_Glass = 86042302468247,
	M_RedTower_HouseWall = 132921035811546,
	M_RedTower_Leaves = 100078736744194,
	M_RedTower_PaleSteel = 75528287791830,
	M_RedTower_PlaneFlap = 137484354234859,
	M_RedTower_Steel = 90193273641612,
	M_RedTower_ToyDark = 105409668464053,
	M_RedTower_ToyRed = 132986447941450,
	M_RedTower_TruckCab = 122426329307991,
	M_RedTower_WallWhite = 133138034808116,
	M_Stadium_Leaves = 111483629596630,
	M_Stadium_Light = 116157966407965,
	M_Stadium_PlaneFlap = 117973941949472,
	M_Stadium_Steel = 128121166858632,
	M_Stadium_ToyBlue = 78284625502019,
	M_Stadium_ToyBlueDark = 117967498964772,
	M_Stadium_ToyDark = 124128191261762,
	M_Stadium_ToyYellow = 70371162220689,
	M_Stadium_TruckCab = 119346641184479,
	M_Stadium_WallWhite = 89620008783813,
	M_FactoryHall_Glass = 85220549382490,
	M_FactoryHall_IceBlue = 95671190811767,
	M_FactoryHall_PlaneFlap = 79782673289273,
	M_FactoryHall_ToyCoral = 108562242135425,
	M_FactoryHall_ToyMetal = 107593623083524,
	M_FactoryHall_WallWhite = 130857666144177,
	M_FactoryHall_TruckCab = 137307400462233,
	M_CornerStore_Glass = 127590997556109,
	M_CornerStore_HouseTrim = 139954439437762,
	M_CornerStore_HouseWall = 128984249537575,
	M_CornerStore_Leaves = 126466859743803,
	M_CornerStore_Light = 136607933366082,
	M_CornerStore_PlaneFlap = 108041508565573,
	M_CornerStore_Steel = 112770043613042,
	M_CornerStore_ToyDark = 104261614421018,
	M_CornerStore_ToyLeg = 124821398351059,
	M_CornerStore_ToyRed = 139895702743728,
	M_CornerStore_TruckCab = 103545612395387,
}
-- formas e skills (ReplicatedStorage.SkillAssets), ids copiados de assets/skills/*.rbxmx
local SKILLS: { [string]: { [string]: number } } = {
	-- PULL (22/12, assets/blender/PullFx/PullFx.fbx): Model 102151367571858
	PullFx = {
		ChargeSpiral = 129096764550884,
		ReleaseSpiral = 71165710269653,
		ShockWave = 140596033087328,
		ShockWave_Threads = 96812830279352,
		WindRibbon_Long = 93000511300037,
		WindRibbon_Short = 91250527449189,
	},
	-- orbs (22/12, assets/blender/Orbs): Models 80098880399105 Common, 100781831222149 Rare, 75962242405332 Epic, 137770646239035 BuffXp15,
	-- 90565352349210 BuffXp30x15, 120368965795783 BuffXp30, 78885090983921 BuffBuild30, 104731635752646 Storm, 86188951896618 BuffXp3x60
	Orb_BuffBuild30 = {
		EnergyCore = 116534846767726,
		GlassShell = 136977728493127,
		MainSymbol = 133860669548644,
		MultiplierText = 124583632356529,
		ShellCracks = 74079390226572,
		WindRing_01 = 99305410421265,
		WindRing_02 = 130868143248161,
	},
	Orb_BuffXp15 = {
		EnergyCore = 109564178796134,
		GlassShell = 105414519020784,
		MainSymbol = 129525831058727,
		MultiplierText = 140639772589122,
		WindRing_01 = 93958255038302,
	},
	Orb_BuffXp30 = {
		EnergyCore = 134413199829955,
		GlassShell = 87656199073518,
		MainSymbol = 108420730462408,
		MultiplierText = 99275922774051,
		WindRing_01 = 74661111036268,
		WindRing_02 = 99836236083807,
	},
	Orb_BuffXp30x15 = {
		EnergyCore = 90761164345323,
		GlassShell = 139741020472712,
		MainSymbol = 99171956291552,
		MultiplierText = 131313549626578,
		WindRing_01 = 126999303161548,
		WindRing_02 = 90299428394114,
	},
	Orb_BuffXp3x60 = {
		EnergyCore = 139630175898215,
		GlassShell = 126636208240589,
		MainSymbol = 110904909979293,
		MultiplierText = 115774245666816,
		WindRing_01 = 122035074386798,
		WindRing_02 = 136865520557648,
	},
	Orb_Common = {
		EnergyCore = 118675256228509,
		GlassShell = 105426067235368,
		MainSymbol = 85059027344892,
		WindRing_01 = 89668747655084,
	},
	Orb_Epic = {
		EnergyCore = 123787447921836,
		EquatorRim = 92642633966652,
		GlassShell = 129947138613175,
		MainSymbol = 101074525826487,
		WindRing_01 = 135024949345730,
		WindRing_02 = 75806922518032,
		WindRing_03 = 70650444051503,
	},
	Orb_Rare = {
		EnergyCore = 73651304632518,
		GlassShell = 133605641126025,
		MainSymbol = 99181515133680,
		WindRing_01 = 91764137450992,
		WindRing_02 = 123415559671270,
	},
	Orb_Storm = {
		EnergyCore = 101047426008061,
		GlassShell = 111140009348534,
		MainSymbol = 89498664299961,
		ShellArcs = 97623241043718,
		StormBolt = 112543668487705,
		WindRing_01 = 78632063971768,
		WindRing_02 = 78919871276266,
		WindRing_03 = 75713710756303,
	},
	Black_Hole = {
		["Captured_Fragment_01"] = 73877437626691,
		["Captured_Fragment_02"] = 99926815436962,
		["Captured_Fragment_03"] = 124472669653559,
		["Captured_Fragment_04"] = 135476285659873,
		["Captured_Fragment_05"] = 136160692401212,
		["Captured_Fragment_06"] = 104544689180742,
		["Captured_Fragment_07"] = 135636502111405,
		["Captured_Fragment_08"] = 112409366627606,
		["Captured_Fragment_09"] = 111624366180075,
		["Captured_Fragment_10"] = 83526456914002,
		["Captured_Fragment_11"] = 88172606211737,
		["Captured_Fragment_12"] = 125313116147377,
		["Recessed_Singularity"] = 138920298540031,
		["Gravity_Arc_01"] = 112742562264668,
		["Gravity_Arc_02"] = 80484891290290,
		["Gravity_Arc_03"] = 97942174695817,
		["Gravity_Arc_04"] = 92547763566265,
		["Gravity_Arc_05"] = 73972822222085,
		["Gravity_Arc_06"] = 73476577429269,
		["Gravity_Arc_07"] = 98661936876893,
		["Gravity_Arc_08"] = 118970783491459,
		["Gravity_Arc_09"] = 80453996666434,
		["Gravity_Arc_10"] = 75098146218519,
		["Gravity_Arc_11"] = 93983215925142,
		["Gravity_Arc_12"] = 116609836129872,
		["Gravity_Arc_13"] = 130051290529279,
		["Gravity_Arc_14"] = 76196257951163,
		["Gravity_Arc_15"] = 110972298753703,
		["Gravity_Arc_16"] = 79124810484961,
		["Gravity_Arc_17"] = 112367098709206,
		["Gravity_Arc_18"] = 96943486153377,
	},
	Black_Hole_Impact = {
		["VOID_IMPLOSION_Ring_1"] = 106117384424144,
		["VOID_IMPLOSION_Ring_2"] = 119771893522708,
		["VOID_IMPLOSION_Ring_3"] = 114583766150316,
		["VOID_IMPLOSION_Ring_4"] = 136140841373073,
		["VOID_IMPLOSION_Ring_5"] = 128300374792652,
		["VOID_IMPLOSION_Ring_6"] = 140576283588107,
		["VOID_IMPLOSION_Ring_7"] = 83923687399718,
		["VOID_IMPLOSION_Ring_8"] = 100912457205299,
		["VOID_IMPLOSION_Shard_01"] = 93456519286757,
		["VOID_IMPLOSION_Shard_02"] = 93364314585276,
		["VOID_IMPLOSION_Shard_03"] = 124478386931282,
		["VOID_IMPLOSION_Shard_04"] = 131096112766805,
		["VOID_IMPLOSION_Shard_05"] = 113323033397233,
		["VOID_IMPLOSION_Shard_06"] = 72247735869270,
		["VOID_IMPLOSION_Shard_07"] = 101873486364533,
		["VOID_IMPLOSION_Shard_08"] = 94717261794121,
		["VOID_IMPLOSION_Shard_09"] = 99302082641329,
		["VOID_IMPLOSION_Shard_10"] = 135258164667800,
		["VOID_IMPLOSION_Shard_11"] = 110706100649890,
		["VOID_IMPLOSION_Shard_12"] = 126352801839465,
	},
	Breeze = {
		["Outer"] = 118000116972528,
		["Inner"] = 119050770760227,
		["Base"] = 96430956797928,
		["Wind"] = 114271572561710,
		["Leaves"] = 106614262235839,
		["Core"] = 140273300056540,
	},
	Dust_Dash = {
		["Grit_1"] = 123888897276082,
		["Grit_2"] = 108973296208412,
		["Grit_3"] = 140289104396452,
		["Grit_4"] = 90872639420248,
		["Grit_5"] = 86874167538400,
		["Grit_6"] = 115117722985052,
		["Ground_Plume_1"] = 95067714648407,
		["Ground_Plume_2"] = 85934797967140,
		["Ground_Plume_3"] = 135993259520473,
		["Rolling_Sand_1"] = 127307697277039,
		["Rolling_Sand_10"] = 102933805664129,
		["Rolling_Sand_2"] = 93386236092668,
		["Rolling_Sand_3"] = 77020104179242,
		["Rolling_Sand_4"] = 125590581121758,
		["Rolling_Sand_5"] = 135637889334389,
		["Rolling_Sand_6"] = 109033307308707,
		["Rolling_Sand_7"] = 125590397542840,
		["Rolling_Sand_8"] = 90608364154706,
		["Rolling_Sand_9"] = 104883124879250,
	},
	Dust_Dash_Impact = {
		["DUST_IMPACT_Ring_1"] = 74287120353882,
		["DUST_IMPACT_Ring_2"] = 70458829100983,
		["DUST_IMPACT_Ring_3"] = 73748736227322,
		["DUST_IMPACT_Ring_4"] = 115606365965221,
		["DUST_IMPACT_Ring_5"] = 122134725207709,
		["DUST_IMPACT_Ring_6"] = 96286334557807,
		["DUST_IMPACT_Ring_7"] = 113122101181120,
		["DUST_IMPACT_Ring_8"] = 103467912574478,
		["DUST_IMPACT_Shard_01"] = 101827568782623,
		["DUST_IMPACT_Shard_02"] = 110164616311595,
		["DUST_IMPACT_Shard_03"] = 136465617965678,
		["DUST_IMPACT_Shard_04"] = 98995310925018,
		["DUST_IMPACT_Shard_05"] = 79663556073395,
		["DUST_IMPACT_Shard_06"] = 130232428339767,
		["DUST_IMPACT_Shard_07"] = 130997675520379,
		["DUST_IMPACT_Shard_08"] = 126926166317524,
		["DUST_IMPACT_Shard_09"] = 129238200684353,
		["DUST_IMPACT_Shard_10"] = 123216765967461,
		["DUST_IMPACT_Shard_11"] = 134894376041147,
		["DUST_IMPACT_Shard_12"] = 125277878488248,
	},
	Dust_Devil = {
		["Outer"] = 131346092571676,
		["Inner"] = 130301047260781,
		["Base"] = 90762456687445,
		["Wind"] = 96866269355317,
		["Debris"] = 130366878873337,
		["Sparks"] = 88726388798965,
	},
	Eye_Of_The_Storm = {
		["Eyewall_01"] = 112216269304112,
		["Eyewall_02"] = 130337911403077,
		["Eyewall_03"] = 121943488239982,
		["Eyewall_04"] = 71090632619876,
		["Eyewall_05"] = 90132404619571,
		["Eyewall_06"] = 72130114233098,
		["Eyewall_07"] = 99973093911796,
		["Eyewall_08"] = 85072650946143,
		["Eyewall_09"] = 85972135024184,
		["Eyewall_10"] = 124853260081704,
		["Eyewall_11"] = 129615130173400,
		["Eyewall_12"] = 74704479810646,
		["Eyewall_13"] = 77369776245660,
		["Eyewall_14"] = 72456313476613,
		["Eyewall_15"] = 125057904823361,
		["Eyewall_16"] = 117470081881420,
		["Eyewall_17"] = 117199827011760,
		["Eyewall_18"] = 104784418400382,
		["Eyewall_19"] = 114695750968096,
		["Eyewall_20"] = 102536452455565,
	},
	Eye_Of_The_Storm_Impact = {
		["EYE_IMPACT_Ring_1"] = 89800360655538,
		["EYE_IMPACT_Ring_2"] = 95028975884147,
		["EYE_IMPACT_Ring_3"] = 97414653244689,
		["EYE_IMPACT_Ring_4"] = 116170794446862,
		["EYE_IMPACT_Ring_5"] = 108958146935365,
		["EYE_IMPACT_Ring_6"] = 95490227159512,
		["EYE_IMPACT_Ring_7"] = 71620335755135,
		["EYE_IMPACT_Ring_8"] = 102146704817493,
		["EYE_IMPACT_Shard_01"] = 118588524940045,
		["EYE_IMPACT_Shard_02"] = 114738769775112,
		["EYE_IMPACT_Shard_03"] = 91058090460615,
		["EYE_IMPACT_Shard_04"] = 87491413642772,
		["EYE_IMPACT_Shard_05"] = 74511261580014,
		["EYE_IMPACT_Shard_06"] = 96573188428988,
		["EYE_IMPACT_Shard_07"] = 129978644403774,
		["EYE_IMPACT_Shard_08"] = 85546411827229,
		["EYE_IMPACT_Shard_09"] = 138997891660642,
		["EYE_IMPACT_Shard_10"] = 108954211196790,
		["EYE_IMPACT_Shard_11"] = 89567962148162,
		["EYE_IMPACT_Shard_12"] = 123721968834272,
	},
	Firenado = {
		["Outer"] = 91879815129358,
		["Inner"] = 115505246328476,
		["Base"] = 89470950153397,
		["Smoke"] = 87693159437289,
		["Debris"] = 137393723763587,
		["Sparks"] = 79147632792316,
	},
	Ash_Twister = {
		["Outer"] = 128268415820827,
		["Inner"] = 124643920663448,
		["Base"] = 116665442841713,
		["Smoke"] = 113206293272658,
		["Debris"] = 111839946155077,
		["Sparks"] = 133761224742989,
	},
	Maelstrom = {
		["Outer"] = 103894452469315,
		["Inner"] = 118705290487103,
		["Base"] = 116271737335290,
		["Smoke"] = 119277660988101,
		["Debris"] = 109293594066637,
		["Sparks"] = 107615153750910,
	},
	Magma_Titan = {
		["Outer"] = 130022981365645,
		["Inner"] = 73523898769240,
		["Base"] = 85900241450208,
		["Smoke"] = 130505539240387,
		["Debris"] = 130618503142173,
		["Sparks"] = 76786435081902,
	},
	Obsidian_Fang = {
		["Outer"] = 72223956650232,
		["Inner"] = 73151145418389,
		["Base"] = 109825975137779,
		["Smoke"] = 131288559863264,
		["Debris"] = 102711905676533,
		["Sparks"] = 104394550201238,
	},
	Twin_Vortex = {
		["Outer"] = 135891106583305,
		["Inner"] = 111819112429483,
		["Smoke"] = 97729945149003,
		["Debris"] = 74225867191234,
	},
	Reefbreaker = {
		["Outer"] = 100910893087377,
		["Inner"] = 87537976073229,
		["Base"] = 114546594445123,
		["Smoke"] = 124406454779935,
		["Debris"] = 138929993762194,
		["Sparks"] = 99000714245405,
	},
	Hurricane = {
		["Outer"] = 116081062668389,
		["Inner"] = 112736891223421,
		["Rain"] = 118469108674358,
		["Base"] = 100193544182336,
		["Wind"] = 130087614090080,
		["Debris"] = 109566248698859,
		["Sparks"] = 77658539103729,
	},
	Inferno_Spiral = {
		["Travel_Debris_01"] = 85202051737504,
		["Travel_Debris_02"] = 98900472355161,
		["Travel_Debris_03"] = 107878322563141,
		["Travel_Debris_04"] = 82881377885172,
		["Travel_Debris_05"] = 84690925987054,
		["Travel_Debris_06"] = 116939481580983,
		["Travel_Debris_07"] = 127811369553628,
		["Travel_Debris_08"] = 137243733545367,
		["Travel_Debris_09"] = 110206784203365,
		["Travel_Debris_10"] = 108426111910898,
		["Travel_Debris_11"] = 109799559043454,
		["Travel_Ribbon_01"] = 117875891278690,
		["Travel_Ribbon_02"] = 79754445857674,
		["Travel_Ribbon_03"] = 82642767631386,
		["Travel_Ribbon_04"] = 86439827801020,
		["Travel_Ribbon_05"] = 85399466726704,
		["Travel_Ribbon_06"] = 116975187185573,
		["Travel_Ribbon_07"] = 121702500389156,
		["Travel_Ribbon_08"] = 118098240311741,
		["Travel_Ribbon_09"] = 96157834385213,
		["Travel_Ribbon_10"] = 77177781034876,
		["Travel_Ribbon_11"] = 88381535703227,
		["Travel_Ribbon_12"] = 77969940639565,
		["Travel_Ribbon_13"] = 136028376619125,
		["Travel_Ribbon_14"] = 123223364630977,
		["Travel_Ribbon_15"] = 117229145581723,
		["Travel_Ribbon_16"] = 129565516932488,
	},
	Inferno_Spiral_Impact = {
		["FIRE_IMPACT_Ring_1"] = 89860367477531,
		["FIRE_IMPACT_Ring_2"] = 98736224063694,
		["FIRE_IMPACT_Ring_3"] = 112484932769936,
		["FIRE_IMPACT_Ring_4"] = 84945576786555,
		["FIRE_IMPACT_Ring_5"] = 86282221968579,
		["FIRE_IMPACT_Ring_6"] = 110154297282337,
		["FIRE_IMPACT_Ring_7"] = 90552682962805,
		["FIRE_IMPACT_Ring_8"] = 84210240850863,
		["FIRE_IMPACT_Shard_01"] = 121541534693024,
		["FIRE_IMPACT_Shard_02"] = 100481596249074,
		["FIRE_IMPACT_Shard_03"] = 97265009327353,
		["FIRE_IMPACT_Shard_04"] = 91027730523764,
		["FIRE_IMPACT_Shard_05"] = 90118199008764,
		["FIRE_IMPACT_Shard_06"] = 125951592534402,
		["FIRE_IMPACT_Shard_07"] = 118279655045193,
		["FIRE_IMPACT_Shard_08"] = 104083292830079,
		["FIRE_IMPACT_Shard_09"] = 91039870748929,
		["FIRE_IMPACT_Shard_10"] = 127007675704868,
		["FIRE_IMPACT_Shard_11"] = 140013798471779,
		["FIRE_IMPACT_Shard_12"] = 83511834308668,
	},
	Inferno_Spiral_Trail = {
		["Ground_Flame_1"] = 98520311332252,
		["Ground_Flame_2"] = 90737951688852,
		["Ground_Flame_3"] = 83012243826501,
		["Ground_Flame_4"] = 134425774213090,
		["Ground_Flame_5"] = 119631638480524,
		["Ground_Flame_6"] = 75417025627053,
		["Ground_Flame_7"] = 85493846142489,
		["Ground_Flame_8"] = 79656955018089,
		["Ground_Flame_9"] = 74348560918438,
	},
	Supertornado = {
		["Outer"] = 82666518042710,
		["Inner"] = 98415355430113,
		["Base"] = 121310539365760,
		["Wind"] = 124959216911180,
		["Debris"] = 126664939649426,
		["Sparks"] = 73868347323716,
	},
	Tidal_Surge = {
		["Breaking_Water_01"] = 139686993104294,
		["Breaking_Water_02"] = 82928758283871,
		["Breaking_Water_03"] = 127267665584645,
		["Breaking_Water_04"] = 104678501806955,
		["Breaking_Water_05"] = 72937908409825,
		["Breaking_Water_06"] = 76801743741098,
		["Breaking_Water_07"] = 71179744390577,
		["Breaking_Water_08"] = 79709096014395,
		["Breaking_Water_09"] = 108984072366165,
		["Breaking_Water_10"] = 123908634735805,
		["Breaking_Water_11"] = 91162642584761,
		["Breaking_Water_12"] = 76781343745613,
		["Crest_Foam_1"] = 82666002904755,
		["Crest_Foam_2"] = 85672560959166,
		["Crest_Foam_3"] = 108160675504919,
		["Crest_Foam_4"] = 101836248303137,
		["Crest_Foam_5"] = 71497131203984,
		["Foam_Streak_1"] = 93758779092228,
		["Foam_Streak_2"] = 109760404719021,
		["Foam_Streak_3"] = 137243346006462,
		["Foam_Streak_4"] = 75870216596000,
		["Foam_Streak_5"] = 70961528724577,
		["Foam_Streak_6"] = 104052675378660,
		["Foam_Streak_7"] = 118007368727088,
		["Foam_Streak_8"] = 83103120601469,
		["Spray_01"] = 128240184495283,
		["Spray_02"] = 81702174797840,
		["Spray_03"] = 79357547754698,
		["Spray_04"] = 114301138011463,
		["Spray_05"] = 103237760163204,
		["Spray_06"] = 80225813815186,
		["Spray_07"] = 139896298616346,
		["Spray_08"] = 93602806138787,
		["Spray_09"] = 102852512400574,
		["Spray_10"] = 86690432765402,
		["Spray_11"] = 117508152229670,
	},
	Tidal_Surge_Impact = {
		["SURGE_IMPACT_Ring_1"] = 77304200645301,
		["SURGE_IMPACT_Ring_2"] = 104747976970336,
		["SURGE_IMPACT_Ring_3"] = 121301105022339,
		["SURGE_IMPACT_Ring_4"] = 113000539680766,
		["SURGE_IMPACT_Ring_5"] = 71478517680287,
		["SURGE_IMPACT_Ring_6"] = 106464128064368,
		["SURGE_IMPACT_Ring_7"] = 127602957423594,
		["SURGE_IMPACT_Ring_8"] = 118931472011107,
		["SURGE_IMPACT_Shard_01"] = 119794173468337,
		["SURGE_IMPACT_Shard_02"] = 115469795428818,
		["SURGE_IMPACT_Shard_03"] = 104240786852507,
		["SURGE_IMPACT_Shard_04"] = 117814402373655,
		["SURGE_IMPACT_Shard_05"] = 82614685380848,
		["SURGE_IMPACT_Shard_06"] = 130558570848047,
		["SURGE_IMPACT_Shard_07"] = 89121012288233,
		["SURGE_IMPACT_Shard_08"] = 140158564743615,
		["SURGE_IMPACT_Shard_09"] = 127798993807672,
		["SURGE_IMPACT_Shard_10"] = 94363292388907,
		["SURGE_IMPACT_Shard_11"] = 87136060752950,
		["SURGE_IMPACT_Shard_12"] = 94155289166759,
	},
	Tornado = {
		["Outer"] = 84974171832337,
		["Inner"] = 72803656055135,
		["Base"] = 109556968779120,
		["Wind"] = 95481512915031,
		["Debris"] = 93715772521441,
		["Sparks"] = 129909781264547,
	},
	Tornado_Nivel_4 = {
		["Debris_01"] = 95370171146386,
		["Debris_02"] = 137086845674907,
		["Debris_03"] = 72878363696845,
		["Debris_04"] = 139164274271551,
		["Debris_05"] = 130405968324754,
		["Debris_06"] = 138371985118618,
		["Debris_07"] = 81199324248784,
		["Debris_08"] = 108643775773939,
		["Debris_09"] = 87817674404082,
		["Debris_10"] = 116912701991890,
		["Debris_11"] = 109514555333497,
		["Debris_12"] = 128933200110095,
		["Debris_13"] = 111560977884388,
		["Debris_14"] = 97718430279749,
		["Debris_15"] = 94836264017555,
		["Debris_16"] = 137523121577132,
		["Ribbon_01_MAIN_BODY"] = 105374632480804,
		["Ribbon_02_WIND_RIBBONS"] = 105238835530609,
		["Ribbon_03_MAIN_BODY"] = 135485664821829,
		["Ribbon_04_MAIN_BODY"] = 105543255561653,
		["Ribbon_05_WIND_RIBBONS"] = 82967346381793,
		["Ribbon_06_MAIN_BODY"] = 99767867441559,
		["Ribbon_07_MAIN_BODY"] = 100606162723441,
		["Ribbon_08_WIND_RIBBONS"] = 135940033608991,
		["Ribbon_09_MAIN_BODY"] = 79894039838458,
		["Ribbon_10_CYAN_DETAILS"] = 123865671500548,
		["Ribbon_11_WIND_RIBBONS"] = 104205190911393,
		["Ribbon_12_MAIN_BODY"] = 115055270057098,
		["Ribbon_13_MAIN_BODY"] = 113342865251090,
		["Ribbon_14_WIND_RIBBONS"] = 114387553590262,
		["Ribbon_15_MAIN_BODY"] = 101210805136143,
		["Ribbon_16_CYAN_DETAILS"] = 117211439893345,
		["Ribbon_17_WIND_RIBBONS"] = 133953444927047,
		["Ribbon_18_MAIN_BODY"] = 110075642511584,
		["Ribbon_19_MAIN_BODY"] = 106776610647198,
		["Ribbon_20_WIND_RIBBONS"] = 87452863587117,
		["Ribbon_21_MAIN_BODY"] = 114437842098922,
		["Ribbon_22_CYAN_DETAILS"] = 122930578226430,
		["Ribbon_23_WIND_RIBBONS"] = 93948778675971,
		["Ribbon_24_MAIN_BODY"] = 115383456316564,
		["Ribbon_25_MAIN_BODY"] = 74926377435495,
		["Ribbon_26_WIND_RIBBONS"] = 75986520322451,
		["Ribbon_27_CYAN_DETAILS"] = 95627940973307,
		["Ribbon_28_MAIN_BODY"] = 106274435384448,
		["Ribbon_29_WIND_RIBBONS"] = 81048527420399,
		["Ribbon_30_MAIN_BODY"] = 91301660596757,
		["Ribbon_31_CYAN_DETAILS"] = 129417025323045,
		["Ribbon_32_WIND_RIBBONS"] = 101153810105389,
	},
	Twin_Cyclones_CYCLONE_A = {
		["CYCLONE_A_Debris_01"] = 125877322051509,
		["CYCLONE_A_Debris_02"] = 101021840889650,
		["CYCLONE_A_Debris_03"] = 132517023406040,
		["CYCLONE_A_Debris_04"] = 132475025933406,
		["CYCLONE_A_Debris_05"] = 91112319035007,
		["CYCLONE_A_Ribbon_01"] = 112717764632752,
		["CYCLONE_A_Ribbon_02"] = 78194478265613,
		["CYCLONE_A_Ribbon_03"] = 135233853351684,
		["CYCLONE_A_Ribbon_04"] = 84617078717559,
		["CYCLONE_A_Ribbon_05"] = 139684307080728,
		["CYCLONE_A_Ribbon_06"] = 95997139700302,
		["CYCLONE_A_Ribbon_07"] = 132753318704318,
		["CYCLONE_A_Ribbon_08"] = 83844973029731,
		["CYCLONE_A_Ribbon_09"] = 76732895002625,
		["CYCLONE_A_Ribbon_10"] = 73459495750604,
		["CYCLONE_A_Ribbon_11"] = 108962831403962,
	},
	Twin_Cyclones_CYCLONE_B = {
		["CYCLONE_B_Debris_01"] = 128116709798699,
		["CYCLONE_B_Debris_02"] = 72427404548433,
		["CYCLONE_B_Debris_03"] = 70859603259376,
		["CYCLONE_B_Debris_04"] = 126311883304135,
		["CYCLONE_B_Debris_05"] = 122936712202344,
		["CYCLONE_B_Ribbon_01"] = 85674312981610,
		["CYCLONE_B_Ribbon_02"] = 135395436406980,
		["CYCLONE_B_Ribbon_03"] = 140505329449988,
		["CYCLONE_B_Ribbon_04"] = 110606357908404,
		["CYCLONE_B_Ribbon_05"] = 72063454669233,
		["CYCLONE_B_Ribbon_06"] = 86018245520340,
		["CYCLONE_B_Ribbon_07"] = 107376196208101,
		["CYCLONE_B_Ribbon_08"] = 89003298019750,
		["CYCLONE_B_Ribbon_09"] = 78759754265402,
		["CYCLONE_B_Ribbon_10"] = 129652487744946,
		["CYCLONE_B_Ribbon_11"] = 114315879688656,
	},
	Twin_Cyclones_Impact = {
		["TWIN_IMPACT_Ring_1"] = 75732488785302,
		["TWIN_IMPACT_Ring_2"] = 76856675442072,
		["TWIN_IMPACT_Ring_3"] = 78548487623949,
		["TWIN_IMPACT_Ring_4"] = 82813404814644,
		["TWIN_IMPACT_Ring_5"] = 133720846094571,
		["TWIN_IMPACT_Ring_6"] = 125394076829185,
		["TWIN_IMPACT_Ring_7"] = 81276791389795,
		["TWIN_IMPACT_Ring_8"] = 80073830058423,
		["TWIN_IMPACT_Shard_01"] = 119859220145320,
		["TWIN_IMPACT_Shard_02"] = 107985036419175,
		["TWIN_IMPACT_Shard_03"] = 110773236674363,
		["TWIN_IMPACT_Shard_04"] = 106415091228727,
		["TWIN_IMPACT_Shard_05"] = 132648352396534,
		["TWIN_IMPACT_Shard_06"] = 76945539943772,
		["TWIN_IMPACT_Shard_07"] = 93250766169331,
		["TWIN_IMPACT_Shard_08"] = 125751728807455,
		["TWIN_IMPACT_Shard_09"] = 96194697544373,
		["TWIN_IMPACT_Shard_10"] = 124657437000475,
		["TWIN_IMPACT_Shard_11"] = 91902091778966,
		["TWIN_IMPACT_Shard_12"] = 75925876945672,
	},
	Typhoon = {
		["Outer"] = 124929256310924,
		["Inner"] = 87996904882928,
		["Base"] = 111890426992899,
		["Wind"] = 122555169754406,
		["Debris"] = 133424464877152,
		["Sparks"] = 71508788947818,
	},
	Void_Storm = {
		["Outer"] = 89272032491935,
		["Inner"] = 102285518311294,
		["Base"] = 113608154534548,
		["Wisps"] = 86979114383695,
		["Debris"] = 89927744102072,
		["Sparks"] = 107133656980824,
	},
	Vortex_Slam = {
		["Inward_Stream_01"] = 99634457738330,
		["Inward_Stream_02"] = 86341111526622,
		["Inward_Stream_03"] = 126594431817506,
		["Inward_Stream_04"] = 71964688492871,
		["Inward_Stream_05"] = 127577397694083,
		["Inward_Stream_06"] = 109422609440377,
		["Inward_Stream_07"] = 90029135485611,
		["Inward_Stream_08"] = 118472190596490,
		["Inward_Stream_09"] = 93279271099909,
		["Inward_Stream_10"] = 129492797796199,
		["Inward_Stream_11"] = 90271962938868,
		["Inward_Stream_12"] = 128364550074336,
		["Inward_Stream_13"] = 121329286272026,
		["Inward_Stream_14"] = 111627756380692,
	},
	Vortex_Slam_Impact = {
		["VORTEX_IMPACT_Ring_1"] = 111581178371284,
		["VORTEX_IMPACT_Ring_2"] = 134114439146976,
		["VORTEX_IMPACT_Ring_3"] = 107732253424228,
		["VORTEX_IMPACT_Ring_4"] = 123870881905716,
		["VORTEX_IMPACT_Ring_5"] = 120414893517268,
		["VORTEX_IMPACT_Ring_6"] = 113414793366347,
		["VORTEX_IMPACT_Ring_7"] = 83744315932672,
		["VORTEX_IMPACT_Ring_8"] = 132436238728690,
		["VORTEX_IMPACT_Shard_01"] = 108083055560794,
		["VORTEX_IMPACT_Shard_02"] = 121181948138753,
		["VORTEX_IMPACT_Shard_03"] = 121902593332217,
		["VORTEX_IMPACT_Shard_04"] = 113887782493947,
		["VORTEX_IMPACT_Shard_05"] = 122257028451122,
		["VORTEX_IMPACT_Shard_06"] = 120073615408919,
		["VORTEX_IMPACT_Shard_07"] = 112530195075549,
		["VORTEX_IMPACT_Shard_08"] = 95197968120227,
		["VORTEX_IMPACT_Shard_09"] = 108176586298046,
		["VORTEX_IMPACT_Shard_10"] = 104457946291800,
		["VORTEX_IMPACT_Shard_11"] = 107758770155352,
		["VORTEX_IMPACT_Shard_12"] = 119077625902504,
	},
	Wind_Burst = {
		["Air_Blade_1"] = 134881456817087,
		["Air_Blade_2"] = 129140120786789,
		["Air_Blade_3"] = 92004237809174,
		["Air_Blade_4"] = 70653114495604,
		["Air_Blade_5"] = 129250460764326,
		["Air_Blade_6"] = 110763568699088,
		["Air_Blade_7"] = 131105112754959,
		["Air_Blade_8"] = 92573963414893,
		["Air_Blade_9"] = 122436537739644,
		["Stream_Mote_1"] = 77772744495752,
		["Stream_Mote_2"] = 72619172282301,
		["Stream_Mote_3"] = 94592669999714,
		["Stream_Mote_4"] = 77698684298814,
		["Stream_Mote_5"] = 115174016597820,
		["Stream_Mote_6"] = 89294987772957,
	},
	-- Máquina Climática da praça (assets/blender/MaquinaClimatica/export/ClimateMachine.fbx = Model 73621131076360)
	-- placar da praça v2 (assets/blender/Leaderboard/Leaderboard_v2.fbx = Model 85622898906844; textura = Image 85535298438168, paleta)
	Leaderboard = {
		["LB_Base"] = 108418899898193,
		["LB_Frame"] = 131648505322921,
		["LB_Rows"] = 115112442976610,
		["LB_Sign"] = 77738696600910,
	},
	ClimateMachine = {
		["Anim_CrystalBot"] = 104477452565164,
		["Anim_CrystalTop"] = 123123119236386,
		["Anim_Funnel"] = 140362857217135,
		["Anim_Lens_0"] = 133244036104993,
		["Anim_Lens_1"] = 88201636917965,
		["Anim_Lens_2"] = 75668761785229,
		["Anim_Lens_3"] = 102444142626810,
		["Anim_Particle_0"] = 102332794936041,
		["Anim_Particle_1"] = 71037479294598,
		["Anim_Particle_10"] = 130799207499342,
		["Anim_Particle_11"] = 113206014974151,
		["Anim_Particle_12"] = 112195385194784,
		["Anim_Particle_13"] = 112657952812767,
		["Anim_Particle_14"] = 124415394147602,
		["Anim_Particle_15"] = 84560143867403,
		["Anim_Particle_2"] = 130027374777162,
		["Anim_Particle_3"] = 124298514123735,
		["Anim_Particle_4"] = 126078467355526,
		["Anim_Particle_5"] = 130465791322229,
		["Anim_Particle_6"] = 112557603387883,
		["Anim_Particle_7"] = 137709105043068,
		["Anim_Particle_8"] = 85828512358556,
		["Anim_Particle_9"] = 83330283468813,
		["Anim_Ribbon_0"] = 129553063071617,
		["Anim_Ribbon_1"] = 90085247230646,
		["Anim_Ribbon_2"] = 98361279806591,
		["Anim_Ring_0_0"] = 127095753570788,
		["Anim_Ring_0_1"] = 78541296929312,
		["Anim_Ring_0_2"] = 121389366645434,
		["Anim_Ring_1_0"] = 111596456344307,
		["Anim_Ring_1_1"] = 128350972692242,
		["Anim_Ring_1_2"] = 125402092289192,
		["Anim_Ring_2_0"] = 78711985225511,
		["Anim_Ring_2_1"] = 121371582590077,
		["Anim_Ring_2_2"] = 136521439063269,
		["Anim_Ring_3_0"] = 90518354123895,
		["Anim_Ring_3_1"] = 139882782122359,
		["Anim_Ring_3_2"] = 122312527739621,
		["Anim_Sphere"] = 103502191890494,
		["Static_BlueDark"] = 94552971166932,
		["Static_CyanGlow"] = 136002396811699,
		["Static_GrayLight"] = 126547157449473,
		["Static_GrayMid"] = 97430271577786,
		["Static_HazardCyan"] = 126633316233193,
		["Static_HazardDark"] = 140735691460566,
		["Static_Orange"] = 85628909919314,
	},
}
local BREEZE_PALETTE = "rbxassetid://128429878356138"
local DUST_PALETTE = "rbxassetid://74119816018056"
local STORM_PALETTE = "rbxassetid://95527742579271"
local SUPER_PALETTE = "rbxassetid://73818906566072"
local HURRICANE_PALETTE = "rbxassetid://97885902452509"
local VOID_PALETTE = "rbxassetid://125922853117313"
local ASH_PALETTE = "rbxassetid://106415842886731"
local MAELSTROM_PALETTE = "rbxassetid://97898253750503"
local REEF_PALETTE = "rbxassetid://76405723249456"
local TWIN_PALETTE = "rbxassetid://136659584881950"
local OBSIDIAN_PALETTE = "rbxassetid://112798306528751"
local MAGMA_PALETTE = "rbxassetid://125844364777239"
local FIRENADO_PALETTE = "rbxassetid://84702970420621"
local ORB_PALETTE = "rbxassetid://82128892697233" -- assets/blender/Orbs/Orbs_Palette.png
-- assets/blender/PullFx: WindRibbon_Color.png (fitas, anéis e fios) e ShockWave_Color.png
local PULL_WIND = "rbxassetid://107291145164442"
local PULL_SHOCK = "rbxassetid://87366483046867"
local TYPHOON_PALETTE = "rbxassetid://126267819685303"
local TIDAL_WAVE_PALETTE = "rbxassetid://98168855224893"
-- Image 74654679673936 (assets/blender/rain_streak.png): risco de chuva feito em 14/12, SEM USO (a chuva do Hurricane usa o Wisp do tornado, ver RainFx)
-- onda que quebra (20/12): 12 quadros de assets/blender/Wave_Break.glb (Model 109002357272337), trocados com ApplyMesh
local TIDAL_BREAK_TEXTURE = "rbxassetid://135793176914265"
for i, id in
	{
		127227010553628,
		139917017806674,
		85954281421599,
		91860964651378,
		93845205731017,
		96661850953287,
		139057259109784,
		118036678314004,
		77445745030262,
		128861679460500,
		117441530007878,
		90414753534891,
	}
do
	CITY[string.format("M_WaveBreak%02d", i)] = id
end
-- buraco negro do Black Hole / Void Storm (assets/blender/BlackHole.glb, 10 peças; Model 137305590089437, 11/12).
-- o MeshId (número) de cada peça. Só entram as que tiverem id != 0; sem Esfera, Rim, Disco e Fitas o jogo usa o visual antigo.
-- A textura (BlackHole_Palette.png) vai em Config/BlackHoleFxConfig.Texture, não aqui.
local BLACK_HOLE_MESHES = {
	Esfera = 134425488555479,
	Rim = 96566079899796,
	Disco = 135699681749742,
	Fitas = 105918778731428,
	Pedra_01 = 85176774544191,
	Pedra_02 = 71812293273356,
	Pedra_03 = 105744887970287,
	Pedra_04 = 123859746748420,
	Pedra_05 = 119447141348543,
	Pedra_06 = 117904758812506,
}
for piece, id in BLACK_HOLE_MESHES do
	if id ~= 0 then
		CITY["M_BlackHole_" .. piece] = id
	end
end
-- coral do Coral Crush / Reefbreaker (assets/blender/Coral.glb, 5 peças; Model 125725386973644, 11/12).
-- Só entram as que tiverem id != 0; sem as 5 o jogo usa o coral de Parts (ReefCoralFx).
-- A textura (Coral_Palette.png) vai em Config/CoralMeshFxConfig.Texture, não aqui.
local CORAL_MESHES = {
	Rochas = 89448128126928,
	Galhos_Central = 98375375395847,
	Galhos_Lados = 99211703281167,
	Discos = 93713311256666,
	Detalhes = 85825159508629,
}
for piece, id in CORAL_MESHES do
	if id ~= 0 then
		CITY["M_Coral_" .. piece] = id
	end
end
-- presa de obsidiana do Fang Storm / Obsidian Fang (assets/blender/Fang.glb, 4 peças; Model 88775169517536, 11/12).
-- Só entram as que tiverem id != 0; sem Corpo e Arestas o jogo usa a presa antiga (SkillMeshConfig.ObsidianFang).
-- A textura (Fang_Palette.png) vai em Config/FangMeshFxConfig.Texture, não aqui.
local FANG_MESHES = {
	Corpo = 117903283646422,
	Arestas = 125582625531690,
	Rachaduras = 95312799845992,
	Estilhacos = 135474285699925,
}
for piece, id in FANG_MESHES do
	if id ~= 0 then
		CITY["M_Fang_" .. piece] = id
	end
end
-- rachaduras de lava do Volcanic Cataclysm / Magma Titan v2 (assets/blender/MagmaCracks_v2.glb = Model 97676708284714 (era 132437175853204),
-- MagmaCracks_v2_Low.glb = Model 80925912116972 (era 139299373015478); 12/12, reimport "lava limpa"). Peças por anel k = 1..6: Rocha_k, Lava_k, Brasa_k
-- (Low sem Brasa_1/2). Só entram as que tiverem id != 0; faltando qualquer uma o jogo usa o visual antigo
-- (SkillLooks.builders.Magma). A textura (MagmaCracks_v2_Palette.png) vai em Config/MagmaCrackFxConfig.Texture.
local MAGMA_MESHES = {
	Magma2_Rocha_1 = 104022386939799,
	Magma2_Rocha_2 = 83558072929426,
	Magma2_Rocha_3 = 107840102597013,
	Magma2_Rocha_4 = 98418415819400,
	Magma2_Rocha_5 = 85112963485710,
	Magma2_Rocha_6 = 123317841107246,
	Magma2_Lava_1 = 118655841889549,
	Magma2_Lava_2 = 136738206932454,
	Magma2_Lava_3 = 109274418695508,
	Magma2_Lava_4 = 100399428255036,
	Magma2_Lava_5 = 128334672591126,
	Magma2_Lava_6 = 99032303464609,
	Magma2_Brasa_1 = 90144054659847,
	Magma2_Brasa_2 = 123882651508490,
	Magma2_Brasa_3 = 78389163816430,
	Magma2_Brasa_4 = 77639628929469,
	Magma2_Brasa_5 = 73714990235306,
	Magma2_Brasa_6 = 121191075360024,
	Magma2Low_Rocha_1 = 117490163086011,
	Magma2Low_Rocha_2 = 104754259201219,
	Magma2Low_Rocha_3 = 104578364739272,
	Magma2Low_Rocha_4 = 96538024960240,
	Magma2Low_Rocha_5 = 113455383679861,
	Magma2Low_Rocha_6 = 128378727421308,
	Magma2Low_Lava_1 = 116435308561175,
	Magma2Low_Lava_2 = 81481435536355,
	Magma2Low_Lava_3 = 94142552463685,
	Magma2Low_Lava_4 = 131410463984974,
	Magma2Low_Lava_5 = 123768991998979,
	Magma2Low_Lava_6 = 129732302176487,
	Magma2Low_Brasa_3 = 80738383749864,
	Magma2Low_Brasa_4 = 73022406323883,
	Magma2Low_Brasa_5 = 126296925456906,
	Magma2Low_Brasa_6 = 92368304398552,
}
for piece, id in MAGMA_MESHES do
	if id ~= 0 then
		CITY["M_" .. piece] = id
	end
end

local function load(id: number): MeshPart?
	local ok, part = pcall(function()
		return AssetService:CreateMeshPartAsync(Content.fromUri("rbxassetid://" .. id))
	end)
	if ok then
		return part
	end
	warn("malha", id, part)
	return nil
end

local made, failed = 0, 0
local folder = ReplicatedStorage:FindFirstChild("Assets")
if not folder then
	folder = Instance.new("Folder")
	folder.Name = "Assets"
	folder.Parent = ReplicatedStorage
end
for name, id in CITY do
	if not folder:FindFirstChild(name) then
		local part = load(id)
		local rigged = ({ M_DX_Shark_corpo = 88756492789848, M_DX_BabyDragon_corpo = 100557246208888 })[name]
		if rigged then
			-- os ossos só vêm no Model importado
			local ok, model = pcall(game:GetService("InsertService").LoadAsset, game:GetService("InsertService"), rigged)
			part = ok and model:FindFirstChildWhichIsA("MeshPart", true) or nil
		end
		if part then
			part.Name = name
			part.Anchored = true
			if name == "M_TidalWave" then
				part.TextureID = TIDAL_WAVE_PALETTE
			elseif string.sub(name, 1, 11) == "M_WaveBreak" then
				part.TextureID = TIDAL_BREAK_TEXTURE
			elseif name == "M_WhirlpoolV3" then
				part.TextureID = "rbxassetid://73790697838327"
			elseif name == "M_WhirlpoolV2" then
				part.TextureID = "rbxassetid://97011524312756"
			elseif name == "M_CloudV4" then
				part.TextureID = "rbxassetid://112726398568713"
			elseif string.sub(name, 1, 5) == "M_Ash" and name ~= "M_AshCloud" then
				part.TextureID = "rbxassetid://118706569075614"
			elseif name == "M_DX_Bomba" then
				part.TextureID = "rbxassetid://114484627264260" -- Bomba_Cores.png
			elseif name == "M_DX_BabyDragon_corpo" then
				part.TextureID = "rbxassetid://72443197313085" -- DragaoRoxo_Paleta.png
			elseif string.find(name, "^M_DX_%a+_") or name == "M_DX_Torpedo" or name == "M_DX_Foguetinho" then
				part.TextureID = "rbxassetid://105848406574846" -- Paleta.png dos bonecos
			end
			part.Parent = folder
			made += 1
		else
			failed += 1
		end
	end
end
-- um task.spawn por modelo: em fila, quase 700 malhas demoram demais
local pending = 0
for _, model in ReplicatedStorage.SkillAssets:GetChildren() do
	local ids = SKILLS[model.Name]
	if not ids then
		warn("modelo sem malhas na lista", model.Name)
		continue
	end
	pending += 1
	task.spawn(function()
		for _, part in model:GetDescendants() do
			if part:IsA("MeshPart") then
				if part.MeshId == "" then
					local size = part.Size
					local id = ids[part.Name]
					local mesh = id and load(id)
					if mesh then
						part:ApplyMesh(mesh)
						part.Size = size
						made += 1
					else
						failed += 1
					end
				end
				if model.Name == "PullFx" then
					local surface = part:FindFirstChildOfClass("SurfaceAppearance") or Instance.new("SurfaceAppearance")
					local map = Content.fromUri(if part.Name == "ShockWave" then PULL_SHOCK else PULL_WIND)
					surface.AlphaMode = Enum.AlphaMode.Transparency
					surface.ColorMapContent = map
					surface.EmissiveMaskContent = map
					surface.Parent = part
				end
				if string.sub(model.Name, 1, 4) == "Orb_" then
					part.TextureID = ORB_PALETTE
				end
				if model.Name == "Breeze" and part.Name ~= "Core" then
					part.TextureID = BREEZE_PALETTE
				end
				if model.Name == "Dust_Devil" and part.Name ~= "Sparks" then
					part.TextureID = DUST_PALETTE
				end
				if model.Name == "Tornado" and part.Name ~= "Sparks" then
					part.TextureID = STORM_PALETTE
				end
				if model.Name == "Supertornado" and part.Name ~= "Sparks" then
					part.TextureID = SUPER_PALETTE
				end
				if model.Name == "Typhoon" and part.Name ~= "Sparks" then
					part.TextureID = TYPHOON_PALETTE
				end
				if model.Name == "Firenado" and part.Name ~= "Sparks" then
					part.TextureID = FIRENADO_PALETTE
				end
				if model.Name == "Reefbreaker" and part.Name ~= "Sparks" then
					part.TextureID = REEF_PALETTE
				end
				if model.Name == "Twin_Vortex" then
					part.TextureID = TWIN_PALETTE
				end
				if model.Name == "Obsidian_Fang" and part.Name ~= "Sparks" then
					part.TextureID = OBSIDIAN_PALETTE
				end
				if model.Name == "Magma_Titan" then
					part.TextureID = MAGMA_PALETTE
				end
				if model.Name == "Maelstrom" and part.Name ~= "Sparks" then
					part.TextureID = MAELSTROM_PALETTE
				end
				if model.Name == "Ash_Twister" and part.Name ~= "Sparks" then
					part.TextureID = ASH_PALETTE
				end
				if model.Name == "Void_Storm" and part.Name ~= "Sparks" then
					part.TextureID = VOID_PALETTE
				end
				if model.Name == "Hurricane" and part.Name ~= "Sparks" then
					part.TextureID = HURRICANE_PALETTE
				end
			end
		end
		pending -= 1
	end)
end
while pending > 0 do
	task.wait()
end
print(`malhas: {made} criadas, {failed} falharam. Agora salve o place (Ctrl+S).`)
