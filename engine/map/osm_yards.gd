## The map's waste yards: landfills, recycling centres, composting works, and firms named for recycling or waste disposal.
## So far only what the land query asks for.
class_name OsmYards
extends RefCounted

## The Overpass filters (TileSource asks for ways and relations of each, whole; a centre mapped as a point is asked for too).
const FILTERS := [
	"[\"landuse\"=\"landfill\"]",
	"[\"amenity\"=\"recycling\"][\"recycling_type\"=\"centre\"]",
	"[\"industrial\"~\"^(waste_processing|scrap_yard|recycling|composting)$\"]",
	"[\"landuse\"=\"industrial\"][\"name\"~\"Recycling|Entsorgung|Kompost|Schrott\"]",
]  # (a firm mapped only as a named building is in the buildings layer already)
const POINTS := ["[\"amenity\"=\"recycling\"][\"recycling_type\"=\"centre\"]", "[\"industrial\"~\"^(waste_processing|scrap_yard|recycling|composting)$\"]"]
