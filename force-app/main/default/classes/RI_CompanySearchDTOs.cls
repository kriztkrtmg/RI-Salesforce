/**
 * @description Data Transfer Objects (DTOs) for Company Search API responses.
 * This class contains all the response wrapper classes used by the RI_CompanySearchAPI.
 *
 * @author Sandeep Sigdel
 * @Created 2025-09-25
 * @version 1.0
 */
@SuppressWarnings('PMD.ExcessivePublicCount')
public with sharing class RI_CompanySearchDTOs {

    /**
     * @description Filter criteria for company search queries
     */
    public class FilterRequest {
        /** @description Insurance line of business filter (used for LOB selection logic) */
        public String insuranceLine;

        /** @description State filter (maps to State__c field) */
        public String state;

        /** @description Policy type filter (maps to Appointed_LOBs__c field) */
        public String policyType;

        /** @description Text search query for searching across multiple company fields */
        public String query;

        /** @description Optional source identifier for tracking request origin */
        public String source;

        /** @description Search filter for searching by company name or LOB (e.g., "Lemonade" or "Homeowners") */
        public String search;

        /** @description Pagination offset (number of records to skip) */
        public Integer offset;

        /** @description Pagination page size (number of records to return per page) */
        public Integer pageSize;
    }

    /**
     * @description Paginated response wrapper for company search results
     */
    public class PaginatedCompanySearchResponse {
        /** @description List of company search results */
        public List<CompanySearchResponse> data;

        /** @description Pagination metadata */
        public PaginationInfo pagination;

        /**
         * @description Default constructor
         */
        public PaginatedCompanySearchResponse() {
            this.data = new List<CompanySearchResponse>();
            this.pagination = new PaginationInfo();
        }
    }

    /**
     * @description Pagination metadata
     */
    public class PaginationInfo {
        /** @description Current offset */
        public Integer offset;

        /** @description Current page size (number of records per page) */
        public Integer pageSize;

        /** @description Total number of records matching the search criteria */
        public Integer total;

        /** @description Whether there are more records available */
        public Boolean hasMore;

        /**
         * @description Default constructor
         */
        public PaginationInfo() {
            this.offset = 0;
            this.pageSize = 0;
            this.total = 0;
            this.hasMore = false;
        }
    }

    /**
     * @description Response wrapper for company search results
     */
    @SuppressWarnings('PMD.TooManyFields')
    public class CompanySearchResponse {
        public String companyName;
        public String companyShortName;
        public String companyDescription;
        public String naicCompanyName;
        public String naicCode;
        public String naicGroupCode;
        public String companyUrl;
        public String companyLogoUrl;
        public String companyType;
        public String insuranceLine;
        public String quoteTat;
        public String internalContacts;
        public String commissions;
        public String commissionsHtml;
        public List<String> commissionImages;
        public String appointmentRequirements;
        public String appointmentTimeline;
        public String demotechRating;
        public String amBestRating;
        public ContactInformation contacts;
        public MailingAddress mailingAddress;
        public OvernightAddress overnightAddress;
        public List<CarrierAttribute> carrierAttributes;

        /**
         * @description Default constructor for CompanySearchResponse
         */
        public CompanySearchResponse() {
            this.mailingAddress = new MailingAddress();
            this.overnightAddress = new OvernightAddress();
            this.carrierAttributes = new List<CarrierAttribute>();
            this.commissionImages = new List<String>();
            this.contacts = new ContactInformation();
        }
    }

    /**
     * @description Contact information for a company
     */
    public class ContactInformation {
        public String service;
        public String claims;
        public String underwriting;
        public String fax;
    }

    /**
     * @description Mailing address for a company
     */
    public class MailingAddress {
        public String street;
        public String city;
        public String state;
        public String zip;
        public String zip4;
        public String country;
    }

    /**
     * @description Overnight mailing address for a company
     */
    public class OvernightAddress {
        public String street;
        public String city;
        public String state;
        public String zip;
        public String zip4;
        public String country;
    }

    /**
     * @description Carrier attribute structure grouped by lobType
     */
    public class CarrierAttribute {
        public String lobType;
        public List<String> availableStates;
        public List<String> availableTags;
        public List<AttributeDetail> details;

        /**
         * @description Default constructor for CarrierAttribute
         */
        public CarrierAttribute() {
            this.availableStates = new List<String>();
            this.availableTags = new List<String>();
            this.details = new List<AttributeDetail>();
        }
    }

    /**
     * @description Individual attribute detail for each state/lob combination
     */
    public class AttributeDetail {
        public String state;
        public String lob;
        public String subLobs;
        public Boolean acceptingAppointments;
        public String additionalQualifier;
        public Boolean raterAvailable;
        public String appointmentFees;
        public String newBusinessAppetite;
        public List<String> discounts;
        public String tags;
        public String commission;
        public String promotions;

        /**
         * @description Default constructor for AttributeDetail
         */
        public AttributeDetail() {
            this.discounts = new List<String>();
        }
    }
}
