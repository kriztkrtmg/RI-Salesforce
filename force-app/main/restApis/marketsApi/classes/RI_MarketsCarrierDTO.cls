/**
 * Response DTOs for the Markets REST API.
 *
 * Field names are camelCase to match the OpenAPI spec; SF JSON serialization
 * preserves the case. Optional fields default to null and are suppressed at
 * serialization time via RI_ApiResponseEnvelope.
 *
 * Shape per endpoint:
 *   GET  /carriers           → CarrierListPage     (carriers: CarrierSummary[], pageInfo)
 *   GET  /carriers/{id}      → Carrier             (full footprint)
 *   POST /carriers/search    → CarrierSearchResult (carriers: CarrierSummary[], no pageInfo)
 */
public with sharing class RI_MarketsCarrierDTO {
    public class CarrierSummary {
        public String id;
        public String name;
        public String logoUrl;
        public List<String> regulation;
        public String appointmentType;
        public String amBestRating;
        public String portalLink;
        public List<String> tags;
        public List<CarrierAppointment> appointments;
    }

    public class Carrier {
        public String id;
        public String name;
        public String logoUrl;
        public List<String> regulation;
        public String appointmentType;
        public String amBestRating;
        public String portalLink;
        public List<String> tags;
        public List<CarrierAppointment> appointments;
        public List<Appetite> appetites;
    }

    public class Appetite {
        public String id;
        public String state;
        public String lineOfBusiness;
        public String subLineOfBusiness;
        public List<String> regulation;
        public List<String> tags;
        public String commissionRange;
        public List<String> eligibleNaics;
        public Integer turnaroundTime;
        public Integer minYearsInBusiness;
        public Date lastReviewed;
        public String appointmentStatus;
    }

    public class CarrierAppointment {
        public String state;
        public String status;

        public CarrierAppointment(String state, String status) {
            this.state = state;
            this.status = status;
        }
    }

    public class CarrierListPage {
        public List<CarrierSummary> carriers;
        public PageInfo pageInfo;
    }

    public class CarrierSearchResult {
        public List<CarrierSummary> carriers;
    }

    public class PageInfo {
        public Integer offset;
        public Integer size;
        public Integer total;
        public Boolean hasMore;
        public Integer count;
    }
}
