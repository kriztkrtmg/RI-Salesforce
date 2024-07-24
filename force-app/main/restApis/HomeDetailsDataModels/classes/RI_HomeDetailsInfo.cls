@SuppressWarnings('PMD.EmptyStatementBlock, PMD.TooManyFields')
public with sharing class RI_HomeDetailsInfo {
    public String parsedAddress;
    public RatingInfo ratingInfo;

    public RI_HomeDetailsInfo() {
        this.parsedAddress = '';
        this.ratingInfo = new RatingInfo();
    }
    public class RatingInfo {
        public Boolean propertyInsCancelledLapsed;
        public String structure,
            construction;
        public Integer yearBuilt;
        public ReplacementCost replacementCost;
        public String distanceToFireHydrant,
            foundation;
        public Boolean withinCityLimits,
            swimmingPool;
        public Decimal distanceToFireStation;
        public String numberOfStories,
            heatingType,
            dwelling, //dwelling type
            dwellingUse,
            protectionClass;
        public Decimal purchasedPrice;
        public String roofShape,
            roof,
            secondaryHeatingSourceType;
        public Decimal squareFootage;
        public String swimmingPoolType,
            electricalUpdate,
            heatingUpdate;
        public Integer electricalUpdateYear,
            heatingUpdateYear,
            plumbingUpdateYear;
        public Boolean underConstruction,
            swimmingPoolFenced;
        public String plumbingUpdate;
        public Long purchaseDate;
        public Boolean woodBurningStove;

        public RatingInfo(){
            
        }
    }

    public class ReplacementCost {
        public Decimal dwelling;
    }
}

