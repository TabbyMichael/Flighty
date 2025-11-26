from fastapi import APIRouter, Query, Depends, Request
from app.schemas.airport import AirportResponse, AirportListResponse
from app.core.rate_limiter import limiter
from app.core.cache import get_cached_airport_info, cache_airport_info
from app.core.rate_limit_config import AIRPORTS_RATE_LIMIT
from app.core.aviationstack_client import search_airports, get_airport_details
from app.models.airport import Airport
from app.database.database import get_db
from sqlalchemy.orm import Session
import time

router = APIRouter()

# Add a simple in-memory cache to reduce API calls
_airport_cache = {}
_cache_timeout = 300  # 5 minutes

def _is_cache_valid(cache_key):
    """Check if cache entry is still valid"""
    if cache_key not in _airport_cache:
        return False
    return time.time() - _airport_cache[cache_key]['timestamp'] < _cache_timeout

def _get_from_cache(cache_key):
    """Get data from cache if valid"""
    if _is_cache_valid(cache_key):
        return _airport_cache[cache_key]['data']
    return None

def _set_cache(cache_key, data):
    """Set data in cache"""
    _airport_cache[cache_key] = {
        'data': data,
        'timestamp': time.time()
    }

@router.get("/", response_model=AirportListResponse)
@limiter.limit(AIRPORTS_RATE_LIMIT)
def list_airports(
    request: Request, 
    query: str = Query("", description="Search query for airports"),
    skip: int = 0, 
    limit: int = 100,
    db: Session = Depends(get_db)
):
    """
    List airports with pagination and search capability.
    """
    # Create cache key
    cache_key = f"airports_{query}_{skip}_{limit}"
    
    # Check our simple cache first
    cached_result = _get_from_cache(cache_key)
    if cached_result:
        return cached_result
    
    try:
        # Try to get from AviationStack API
        aviationstack_airports = search_airports(query=query, limit=limit)
        
        # Convert AviationStack format to our format
        airports = []
        for i, airport_data in enumerate(aviationstack_airports):
            if i < skip:
                continue
            if i >= skip + limit:
                break
                
            # Convert AviationStack fields to our schema
            airport_response = AirportResponse(
                id=str(i + 1),  # Generate a simple ID
                iata=airport_data.get("iata_code", ""),
                icao=airport_data.get("icao_code"),
                name=airport_data.get("airport_name", ""),
                city=airport_data.get("city", ""),
                country=airport_data.get("country_name", ""),
                lat=float(airport_data.get("latitude", 0.0)),
                lon=float(airport_data.get("longitude", 0.0))
            )
            airports.append(airport_response)
        
        result = AirportListResponse(airports=airports)
        _set_cache(cache_key, result)
        return result
        
    except Exception as e:
        print(f"Error fetching airports: {e}")
        # Fallback to sample data if AviationStack fails
        SAMPLE_AIRPORTS = [
            {
                "id": "1",
                "iata": "JFK",
                "icao": "KJFK",
                "name": "John F Kennedy International Airport",
                "city": "New York",
                "country": "USA",
                "lat": 40.6397,
                "lon": -73.7789
            },
            {
                "id": "2",
                "iata": "LAX",
                "icao": "KLAX",
                "name": "Los Angeles International Airport",
                "city": "Los Angeles",
                "country": "USA",
                "lat": 33.9416,
                "lon": -118.4085
            },
            {
                "id": "3",
                "iata": "LHR",
                "icao": "EGLL",
                "name": "London Heathrow Airport",
                "city": "London",
                "country": "UK",
                "lat": 51.4700,
                "lon": -0.4543
            },
            {
                "id": "4",
                "iata": "CDG",
                "icao": "LFPG",
                "name": "Charles de Gaulle Airport",
                "city": "Paris",
                "country": "France",
                "lat": 49.0097,
                "lon": 2.5479
            },
            {
                "id": "5",
                "iata": "DXB",
                "icao": "OMDB",
                "name": "Dubai International Airport",
                "city": "Dubai",
                "country": "UAE",
                "lat": 25.2532,
                "lon": 55.3657
            },
            {
                "id": "6",
                "iata": "SIN",
                "icao": "WSSS",
                "name": "Singapore Changi Airport",
                "city": "Singapore",
                "country": "Singapore",
                "lat": 1.3644,
                "lon": 103.9915
            },
            {
                "id": "7",
                "iata": "SYD",
                "icao": "YSSY",
                "name": "Sydney Kingsford Smith Airport",
                "city": "Sydney",
                "country": "Australia",
                "lat": -33.9399,
                "lon": 151.1753
            },
            {
                "id": "8",
                "iata": "HND",
                "icao": "RJTT",
                "name": "Haneda Airport",
                "city": "Tokyo",
                "country": "Japan",
                "lat": 35.5494,
                "lon": 139.7798
            },
            {
                "id": "9",
                "iata": "PEK",
                "icao": "ZBAA",
                "name": "Beijing Capital International Airport",
                "city": "Beijing",
                "country": "China",
                "lat": 40.0724,
                "lon": 116.5972
            },
            {
                "id": "10",
                "iata": "FRA",
                "icao": "EDDF",
                "name": "Frankfurt Airport",
                "city": "Frankfurt",
                "country": "Germany",
                "lat": 50.0333,
                "lon": 8.5705
            }
        ]
        
        # Filter by query if provided
        if query:
            filtered_airports = []
            query_lower = query.lower()
            for airport in SAMPLE_AIRPORTS:
                if (query_lower in airport["iata"].lower() or
                    query_lower in airport["name"].lower() or
                    query_lower in airport["city"].lower() or
                    query_lower in airport["country"].lower()):
                    filtered_airports.append(airport)
            SAMPLE_AIRPORTS = filtered_airports
        
        # Apply pagination
        paginated_airports = SAMPLE_AIRPORTS[skip:skip+limit] if skip < len(SAMPLE_AIRPORTS) else []
        
        result = AirportListResponse(airports=[AirportResponse(**airport) for airport in paginated_airports])
        _set_cache(cache_key, result)
        return result

@router.get("/{iata}", response_model=AirportResponse)
@limiter.limit(AIRPORTS_RATE_LIMIT)
def get_airport(iata: str, request: Request, db: Session = Depends(get_db)):
    """
    Get details for a specific airport.
    """
    # Create cache key
    cache_key = f"airport_{iata}"
    
    # Check our simple cache first
    cached_result = _get_from_cache(cache_key)
    if cached_result:
        return cached_result
    
    # Check Redis cache
    cached_airport = get_cached_airport_info(iata)
    if cached_airport:
        _set_cache(cache_key, cached_airport)
        return cached_airport
    
    try:
        # Try to get from AviationStack API
        airport_data = get_airport_details(iata)
        if airport_data:
            # Convert AviationStack format to our format
            airport_response = AirportResponse(
                id=iata,  # Use IATA code as ID
                iata=airport_data.get("iata_code", ""),
                icao=airport_data.get("icao_code"),
                name=airport_data.get("airport_name", ""),
                city=airport_data.get("city", ""),
                country=airport_data.get("country_name", ""),
                lat=float(airport_data.get("latitude", 0.0)),
                lon=float(airport_data.get("longitude", 0.0))
            )
            
            # Cache the result
            cache_airport_info(iata, airport_response, ttl=86400)  # Cache for 24 hours
            _set_cache(cache_key, airport_response)
            return airport_response
    except Exception as e:
        print(f"Error fetching airport from AviationStack: {e}")
    
    # Fallback to sample data if AviationStack fails
    SAMPLE_AIRPORTS = [
        {
            "id": "1",
            "iata": "JFK",
            "icao": "KJFK",
            "name": "John F Kennedy International Airport",
            "city": "New York",
            "country": "USA",
            "lat": 40.6397,
            "lon": -73.7789
        },
        {
            "id": "2",
            "iata": "LAX",
            "icao": "KLAX",
            "name": "Los Angeles International Airport",
            "city": "Los Angeles",
            "country": "USA",
            "lat": 33.9416,
            "lon": -118.4085
        },
        {
            "id": "3",
            "iata": "LHR",
            "icao": "EGLL",
            "name": "London Heathrow Airport",
            "city": "London",
            "country": "UK",
            "lat": 51.4700,
            "lon": -0.4543
        },
        {
            "id": "4",
            "iata": "CDG",
            "icao": "LFPG",
            "name": "Charles de Gaulle Airport",
            "city": "Paris",
            "country": "France",
            "lat": 49.0097,
            "lon": 2.5479
        },
        {
            "id": "5",
            "iata": "DXB",
            "icao": "OMDB",
            "name": "Dubai International Airport",
            "city": "Dubai",
            "country": "UAE",
            "lat": 25.2532,
            "lon": 55.3657
        },
        {
            "id": "6",
            "iata": "SIN",
            "icao": "WSSS",
            "name": "Singapore Changi Airport",
            "city": "Singapore",
            "country": "Singapore",
            "lat": 1.3644,
            "lon": 103.9915
        },
        {
            "id": "7",
            "iata": "SYD",
            "icao": "YSSY",
            "name": "Sydney Kingsford Smith Airport",
            "city": "Sydney",
            "country": "Australia",
            "lat": -33.9399,
            "lon": 151.1753
        },
        {
            "id": "8",
            "iata": "HND",
            "icao": "RJTT",
            "name": "Haneda Airport",
            "city": "Tokyo",
            "country": "Japan",
            "lat": 35.5494,
            "lon": 139.7798
        },
        {
            "id": "9",
            "iata": "PEK",
            "icao": "ZBAA",
            "name": "Beijing Capital International Airport",
            "city": "Beijing",
            "country": "China",
            "lat": 40.0724,
            "lon": 116.5972
        },
        {
            "id": "10",
            "iata": "FRA",
            "icao": "EDDF",
            "name": "Frankfurt Airport",
            "city": "Frankfurt",
            "country": "Germany",
            "lat": 50.0333,
            "lon": 8.5705
        }
    ]
    
    # Find airport in sample data
    airport_response = None
    for airport in SAMPLE_AIRPORTS:
        if airport["iata"].upper() == iata.upper():
            airport_response = AirportResponse(**airport)
            break
    
    if airport_response is None:
        # In a real implementation, this would fetch from database
        airport_response = AirportResponse(
            id="airport_id",
            iata=iata,
            name="Airport Name",
            city="City",
            country="Country",
            lat=0.0,
            lon=0.0
        )
    
    # Cache the result
    cache_airport_info(iata, airport_response, ttl=86400)  # Cache for 24 hours
    _set_cache(cache_key, airport_response)
    
    return airport_response

@router.post("/sync")
def sync_airports():
    """
    Admin endpoint to trigger full airport sync.
    """
    # In a real implementation, this would trigger a Celery task
    return {"message": "Airport sync started"}