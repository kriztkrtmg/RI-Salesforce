@SuppressWarnings('PMD.ExcessivePublicCount, PMD.VariableNamingConventions, PMD.TooManyFields')
public with sharing class RI_QuoteVehicle {
    public String id,
        vehicleDetailType,
        modelYear,
        make,
        model,
        subModel;
    public Double costNewAmount;
    public Boolean antiLockBrakeIndicator;
    public Long purchaseDate;
    public Boolean daytimeRunningLightIndicator,
        usedForDeliveryIndicator,
        existingUnrepairedDamageIndicator,
        telematicsIndicator,
        transportationNetworkCompanyIndicator;
    public String passiveRestraintsType;
    public Integer numberOfDaysDrivenPerWeek,
        numberOfWeeksDrivenPerMonth;
    public String performance;
    public ModificationInfo modificationInfo;
    public Map<String, RI_QuoteAddress> questionAnswers; //Key here is Question Code
    public Coverages coverages;

    public class ModificationInfo {
        public Double modificationAmount;
    }

    public class Coverages {
        public Double COLL,
            COMP;
        public String RREIM,
            TL,
            GAP;
    }
}