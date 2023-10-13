/**
 * Name: RI_GoogleApiResponseClasses.cls
 * Description: Holds any google api related classes for deserialization. 
 *              This class should not have any logic or functional code. 
 */
@isTest
@SuppressWarnings( 'PMD.ExcessivePublicCount, PMD.TooManyFields, PMD.VariableNamingConventions' )
public class RI_GoogleApiResponseClasses {
    public class GooglePlacesResponse{
        public List<Candidate> results;
        public String status; 
    }

    public class Candidate{
        public String formatted_address;
        public String place_id;
        public String name;
    }

    public class GoogleDetailsResponse{
        public ResultObj result;
        public String status;
    }

    public class ResultObj{
        public List<AddressComponent> address_components;
        public String formatted_address;
        public Geometry geometry;
    }
    public class AddressComponent{
        public String long_name;
        public String short_name;
        public List<String> types;
    }
    public class Geometry{
        public Location location;
    }
    public class Location{
        public Decimal lat;
        public Decimal lng;
    }
}