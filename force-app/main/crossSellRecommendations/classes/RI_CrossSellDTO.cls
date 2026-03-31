public with sharing class RI_CrossSellDTO {
    public class RecommendationRequest {
        @AuraEnabled
        public String account_id;
        @AuraEnabled
        public List<String> existing_policies;
        @AuraEnabled
        public Demographics demographics;
    }

    public class Demographics {
        @AuraEnabled
        public String state;
        @AuraEnabled
        public String zip;
    }

    public class RecommendationResponse {
        @AuraEnabled
        public List<Recommendation> recommendations;
    }

    public class Recommendation {
        @AuraEnabled
        public String coverage_type;
        @AuraEnabled
        public String priority;
        @AuraEnabled
        public Integer likelihood_to_convert;
        @AuraEnabled
        public Decimal estimated_monthly_premium;
        @AuraEnabled
        public Decimal estimated_annual_savings;
        @AuraEnabled
        public String best_time_to_act;
        @AuraEnabled
        public Integer days_until_best_time;
        @AuraEnabled
        public String reasoning;
        @AuraEnabled
        public String household_name;
        @AuraEnabled
        public String opportunity_type;
        @AuraEnabled
        public List<RecommendedVehicle> vehicles;
        @AuraEnabled
        public List<RecommendedDriver> drivers;
        @AuraEnabled
        public HomeDetails home_details;
        @AuraEnabled
        public BundleDiscount bundle_discount;
    }

    public class RecommendedVehicle {
        @AuraEnabled
        public String year;
        @AuraEnabled
        public String make;
        @AuraEnabled
        public String model;
        @AuraEnabled
        public String vin;
        @AuraEnabled
        public Decimal confidence_score;
        @AuraEnabled
        public String ownership_type;
    }

    public class RecommendedDriver {
        @AuraEnabled
        public String first_name;
        @AuraEnabled
        public String last_name;
        @AuraEnabled
        public String gender;
        @AuraEnabled
        public Integer age;
        @AuraEnabled
        public String marital_status;
        @AuraEnabled
        public String dob;
        @AuraEnabled
        public String license_number;
        @AuraEnabled
        public Decimal confidence_score;
    }

    public class HomeDetails {
        @AuraEnabled
        public String estimated_value;
        @AuraEnabled
        public String area_sq_ft;
        @AuraEnabled
        public String year_built;
    }

    public class BundleDiscount {
        @AuraEnabled
        public String title;
        @AuraEnabled
        public String description;
    }
}
