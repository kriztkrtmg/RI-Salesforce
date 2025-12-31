/**
 * @description DTO for market access API
 * Contains request and response DTOs for carrier market access data
 */

public class RI_MarketAccessDTO {
    /**
     * @description DTO for market access request
     **/    
    public class MarketAccessRequestDTO {
        public String policyId;
        public String riskState;
        public String policyType;
        public String department;
        public Boolean raterAvailable;
        public Boolean includeAppointments;
        public Boolean includeMarketShare;
    }

    /**
     * @description Response DTO for carrier information
     */
    public class CarrierDTO {
        public String carrierId;
        public String carrierName;
        public String commissionStatement;
        public String commissionPercent;
        public String carrierUrl;
        public String newBusiness;
        public String raterAvailable;
        public String promotions;
        public String appointmentStatus;
        public Boolean setRequest;
        public Decimal marketShareValue;
        public String marketShareName;
        public List<String> availablePolicyTypes;
    }

    /**
     * @description Response DTO for Market Access API
     */
    public class MarketAccessResponseDTO {
        
        public List<CarrierDTO> carriers;
        public Integer totalCount;
        public Map<String, String> filters;
    }
}