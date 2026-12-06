## Where the story's hand-placed things are on the planet, and in the metres of the region its tiles are in (TileKey). The
## story's places are the story's to say; the map has no mark for them. (Directions and distances from these points are the
## scenario's: metres east and south.)
class_name StoryPlaces
extends RefCounted

const REGION := "10/536/346"  # the zoom-10 region the whole story lies in

## The middle of the first market, on the station forecourt (Emilie-und-Oskar-Schindler-Platz).
static var FORECOURT := at(50.1077173, 8.6637916)
## The station's doors onto the square, where its passersby come out and go in.
static var STATION_GATES: Array[Vector2] = [at(50.1076811, 8.6633574), at(50.1075002, 8.6635255)]
## The middle of the Hauptbahnhof's main entrance, on the front of its outline, and the way it faces (east and a little
## north, onto the square).
static var STATION_ENTRANCE := at(50.1072610, 8.6640775)
const STATION_FACES := Vector2(0.857, -0.515)
## The forecourt's paving, between the station's front and the road (the map has no area for it), as [lat, lon].
const FORECOURT_PAVING := [[50.1077263, 8.6625170], [50.1080700, 8.6628812], [50.1081604, 8.6632454], [50.1080700, 8.6636516],
	[50.1079343, 8.6639737], [50.1077715, 8.6642539], [50.1076088, 8.6645060], [50.1074279, 8.6647021], [50.1072199, 8.6648702],
	[50.1070028, 8.6649542], [50.1067767, 8.6650102], [50.1065054, 8.6650102], [50.1064150, 8.6644920], [50.1070028, 8.6639317],
	[50.1078710, 8.6630773]]
## The towns further out: where each one's street runs through (see Scenario's sites).
static var BANK := at(50.1109640, 8.7056863)
static var FARM := at(50.1048179, 8.7158792)
static var HARBOUR := at(50.1150047, 8.7263031)
## The bank's town's scrap camp, beside the shuttle's pad.
static var BANK_CAMP := at(50.1110906, 8.7054062)
## The bank's gate: where the guard stands, by the road across from the tram's stop.
static var ECB_GATE := at(50.1112262, 8.7051541)
## The shuttle's way from the pad to the bank's door: south over the lawns, round the market hall's east end, then west along
## the plaza between the hall and the tower (laid out by hand: a test checks that it clears every building).
static var SHUTTLE_WAY := PackedVector2Array([at(50.1108916, 8.7053221), at(50.1105570, 8.7051541), at(50.1101681, 8.7050420),
	at(50.1097159, 8.7050700), at(50.1094265, 8.7049019), at(50.1093542, 8.7043417), at(50.1093542, 8.7037814), at(50.1093271, 8.7033612)])
## The taxi's stands: the street nearest `near`, at its kerb on the side toward `side`.
static var TAXI_BANK := {"name": "the bank's gate", "near": at(50.1113438, 8.7056583), "side": at(50.1111087, 8.7052941)}
static var TAXI_FARM := {"name": "Im Bärengarten", "near": at(50.1048143, 8.7151550), "side": at(50.1046515, 8.7151550)}
static var TAXI_HARBOUR := {"name": "the harbour", "near": at(50.1161008, 8.7258423), "side": at(50.1158657, 8.7260524)}
## Monuments the map has only a point or a basin for.
static var EINHEITSDENKMAL := at(50.1109549, 8.6811630)
static var GERECHTIGKEITSBRUNNEN := at(50.1104232, 8.6821421)
## The room the bank's lift goes up to: a stage set far off every tile, a zone of its own.
const LIFT_ROOM := Vector2(-3000.0, -3000.0)


## A point on the planet, in the story's region's metres.
static func at(lat: float, lon: float) -> Vector2:
	return TileKey.local(lat, lon, REGION)
