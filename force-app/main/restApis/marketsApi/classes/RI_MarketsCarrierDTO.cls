/**
 * @description Response DTOs for the Markets REST API.
 *
 * Field names are camelCase to match the OpenAPI spec; SF JSON serialization
 * preserves the case. Optional fields default to null and are suppressed at
 * serialization time via `RI_ApiResponseEnvelope.writeTo`.
 *
 * Shape per endpoint:
 *   GET  /carriers           → CarrierListPage     (carriers: CarrierSummary[], pageInfo)
 *   GET  /carriers/{id}      → Carrier             (full footprint)
 *   POST /carriers/search    → CarrierSearchResult (carriers: CarrierSummary[], no pageInfo)
 */
public with sharing class RI_MarketsCarrierDTO {
    /**
     * @description Lightweight carrier card used by the list and search endpoints.
     *              `appointments` is populated only when the request resolves to an agent
     *              with ≥1 `Appointment__c` row against this carrier; otherwise null
     *              (and the key disappears from the response).
     */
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

    /**
     * @description Full carrier payload used by the detail endpoint. Extends `CarrierSummary`
     *              fields with the source-scoped `appetites` array (the carrier's per-state /
     *              per-LOB footprint under the requested source).
     */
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

    /**
     * @description One row of a carrier's appetite footprint, mapped from a single
     *              `Carrier_Attribute__c` record. `appointmentStatus` reads `'Active'`
     *              in practice today because of the server-side status floor.
     */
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

    /**
     * @description One (state, status) entry derived from `Appointment__c`. A single
     *              `Appointment__c.State__c` multipicklist (e.g. 'GA;CA') expands to
     *              one entry per state, all sharing the row's `Carrier_Appointment_Status__c`.
     */
    public class CarrierAppointment {
        public String state;
        public String status;

        /**
         * @description Construct a CarrierAppointment entry for a single (state, status) pair.
         * @param state   Single state code (post-expansion from the multipicklist).
         * @param status  Raw `Carrier_Appointment_Status__c` from the appointment row.
         */
        public CarrierAppointment(String state, String status) {
            this.state = state;
            this.status = status;
        }
    }

    /**
     * @description Response wrapper for the list endpoint — a page of `CarrierSummary`
     *              plus pagination metadata.
     */
    public class CarrierListPage {
        public List<CarrierSummary> carriers;
        public PageInfo pageInfo;
    }

    /**
     * @description Response wrapper for the search endpoint. No `pageInfo` — search
     *              returns all matches in a single response (per AHP-55 v5.0.0).
     */
    public class CarrierSearchResult {
        public List<CarrierSummary> carriers;
    }

    /**
     * @description Pagination metadata for the list endpoint.
     *              `offset` / `size` echo the (clamped) request values;
     *              `total` is the count of all rows matching the filter (scope + source);
     *              `count` is the size of the carriers array on this page;
     *              `hasMore` is true when `(offset + count) &lt; total`.
     */
    public class PageInfo {
        public Integer offset;
        public Integer size;
        public Integer total;
        public Boolean hasMore;
        public Integer count;
    }
}
