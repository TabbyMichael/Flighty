import requests
import os
from typing import Optional, List, Dict, Any
from app.config import settings
from datetime import datetime

# Use HTTPS instead of HTTP to avoid redirects
AVIATIONSTACK_BASE_URL = "https://api.aviationstack.com/v1"

def search_flights(
    origin: str,
    destination: str,
    date: str,
    airline_iata: Optional[str] = None,
    limit: int = 100
) -> Dict[str, Any]:
    """
    Search for flights using AviationStack API.
    
    Args:
        origin: Departure airport IATA code
        destination: Arrival airport IATA code
        date: Flight date in YYYY-MM-DD format
        airline_iata: Optional airline IATA code to filter by
        limit: Maximum number of results to return
        
    Returns:
        Dictionary with flight data
    """
    if not settings.AVIATIONSTACK_KEY:
        # Return empty result if no API key is configured
        return {"data": []}
    
    url = f"{AVIATIONSTACK_BASE_URL}/flights"
    params = {
        "access_key": settings.AVIATIONSTACK_KEY,
        "limit": limit
    }
    
    # Add airline filter if provided
    if airline_iata:
        params["airline_iata"] = airline_iata
    
    try:
        # Add a timeout to prevent hanging requests
        response = requests.get(url, params=params, timeout=10)
        response.raise_for_status()
        data = response.json()
        
        # Workaround for free plan limitation:
        # Filter results locally since we can't use dep_iata, arr_iata, or flight_date parameters
        if "data" in data:
            filtered_flights = []
            for flight in data["data"]:
                departure = flight.get("departure", {})
                arrival = flight.get("arrival", {})
                flight_date = flight.get("flight_date", "")
                
                # Check if flight matches our criteria
                if (departure.get("iata") == origin and 
                    arrival.get("iata") == destination and 
                    flight_date == date):
                    filtered_flights.append(flight)
            
            # Update the data with filtered results
            data["data"] = filtered_flights
            # Update pagination info
            data["pagination"]["count"] = len(filtered_flights)
        
        return data
    except Exception as e:
        print(f"Error searching flights in AviationStack: {e}")
        return {"data": []}

def search_airports(query: str = "", limit: int = 100) -> List[Dict[str, Any]]:
    """
    Search for airports using AviationStack API.
    
    Args:
        query: Search query (can match IATA, name, city, or country)
        limit: Maximum number of results to return
        
    Returns:
        List of airport dictionaries
    """
    if not settings.AVIATIONSTACK_KEY:
        # Return empty list if no API key is configured
        return []
    
    url = f"{AVIATIONSTACK_BASE_URL}/airports"
    params = {
        "access_key": settings.AVIATIONSTACK_KEY,
        "limit": limit
    }
    
    try:
        # Add a timeout to prevent hanging requests
        response = requests.get(url, params=params, timeout=10)
        response.raise_for_status()
        data = response.json()
        
        if "data" in data:
            airports = data["data"]
            
            # If we have a query, filter the results
            if query:
                query_lower = query.lower()
                filtered_airports = []
                for airport in airports:
                    # Check if query matches IATA, name, city, or country
                    if (query_lower in (airport.get("iata_code") or "").lower() or
                        query_lower in (airport.get("airport_name") or "").lower() or
                        query_lower in (airport.get("city") or "").lower() or
                        query_lower in (airport.get("country_name") or "").lower()):
                        filtered_airports.append(airport)
                airports = filtered_airports
            
            return airports
        
        return []
    except Exception as e:
        print(f"Error fetching airports from AviationStack: {e}")
        return []

def get_airport_details(iata_code: str) -> Optional[Dict[str, Any]]:
    """
    Get details for a specific airport by IATA code.
    
    Args:
        iata_code: The IATA code of the airport
        
    Returns:
        Airport details dictionary or None if not found
    """
    if not settings.AVIATIONSTACK_KEY:
        return None
    
    url = f"{AVIATIONSTACK_BASE_URL}/airports"
    params = {
        "access_key": settings.AVIATIONSTACK_KEY,
        "iata_code": iata_code
    }
    
    try:
        # Add a timeout to prevent hanging requests
        response = requests.get(url, params=params, timeout=10)
        response.raise_for_status()
        data = response.json()
        
        if "data" in data and len(data["data"]) > 0:
            return data["data"][0]
        
        return None
    except Exception as e:
        print(f"Error fetching airport details from AviationStack: {e}")
        return None