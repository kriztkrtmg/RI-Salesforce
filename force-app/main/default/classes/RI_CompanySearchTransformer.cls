/**
 * @description Data transformer utility for Company Search API.
 * This class handles all data transformation logic to convert Carrier_Attribute__c records
 * into the desired response format, reducing complexity in the main API class.
 * 
 * @author Sandeep Sigdel
 * @Created 2025-09-25
 * @version 1.0
 */
public with sharing class RI_CompanySearchTransformer {
    
    /**
     * @description Transforms raw Carrier_Attribute__c records into the desired response format
     * @param records List of Carrier_Attribute__c records
     * @return List<CompanySearchResponse> Transformed company data
     */
    public static List<RI_CompanySearchDTOs.CompanySearchResponse> transformRecords(List<Carrier_Attribute__c> records) {
        Map<String, RI_CompanySearchDTOs.CompanySearchResponse> companyMap = new Map<String, RI_CompanySearchDTOs.CompanySearchResponse>();
        
        for (Carrier_Attribute__c record : records) {
            String carrierId = record.Carrier__c;
            
            if (!companyMap.containsKey(carrierId)) {
                RI_CompanySearchDTOs.CompanySearchResponse company = createNewCompanyResponse(record);
                companyMap.put(carrierId, company);
            } else {
                updateExistingCompanyResponse(companyMap.get(carrierId), record);
            }
        }
        
        return new List<RI_CompanySearchDTOs.CompanySearchResponse>(companyMap.values());
    }
    
    /**
     * @description Creates a new company response from a Carrier_Attribute__c record
     * @param record The Carrier_Attribute__c record
     * @return CompanySearchResponse The new company response
     */
    private static RI_CompanySearchDTOs.CompanySearchResponse createNewCompanyResponse(Carrier_Attribute__c record) {
        RI_CompanySearchDTOs.CompanySearchResponse company = new RI_CompanySearchDTOs.CompanySearchResponse();
        
        // Map carrier data
        if (record.Carrier__r != null) {
            mapCarrierData(company, record.Carrier__r);
        }
        
        // Map carrier attribute data
        company.insuranceLine = record.Sub_LOBs__c;
        
        // Create carrier attribute for this lobType
        RI_CompanySearchDTOs.CarrierAttribute carrierAttr = createCarrierAttribute(record);
        company.carrierAttributes.add(carrierAttr);
        
        return company;
    }
    
    /**
     * @description Updates an existing company response with additional record data
     * @param existingCompany The existing company response
     * @param record The new Carrier_Attribute__c record
     */
    private static void updateExistingCompanyResponse(RI_CompanySearchDTOs.CompanySearchResponse existingCompany, Carrier_Attribute__c record) {
        // Find or create carrier attribute for this lobType
        RI_CompanySearchDTOs.CarrierAttribute existingCarrierAttr = findCarrierAttribute(existingCompany.carrierAttributes, record.Appointed_LOBs__c);
        
        if (existingCarrierAttr == null) {
            // Create new carrier attribute
            existingCarrierAttr = createCarrierAttribute(record);
            existingCompany.carrierAttributes.add(existingCarrierAttr);
        } else {
            // Add state if not already present
            if (!existingCarrierAttr.availableStates.contains(record.State__c)) {
                existingCarrierAttr.availableStates.add(record.State__c);
            }
            
            // Create detail for this state
            RI_CompanySearchDTOs.AttributeDetail detail = createAttributeDetail(record);
            existingCarrierAttr.details.add(detail);
            
            // Add tags to availableTags
            addTagsToCarrierAttribute(existingCarrierAttr, record);
        }
    }
    
    /**
     * @description Maps carrier data from Account to CompanySearchResponse
     * @param company The company response to update
     * @param carrier The Account record
     */
    private static void mapCarrierData(RI_CompanySearchDTOs.CompanySearchResponse company, Account carrier) {
        company.companyName = carrier.Name;
        company.companyShortName = carrier.Carrier_Short_Name__c;
        company.companyUrl = carrier.Carrier_Portal_URL__c;
        company.companyLogoUrl = carrier.VRNA__Company_Logo_URL__c;
        company.naicCode = carrier.VRNA__NAIC__c;
        company.naicGroupCode = carrier.NAIC_Group_Code__c;
        company.companyType = carrier.VRNA__MGA_Broker_Checkbox__c ? 'MGA' : 'Carrier';
        company.internalContacts = carrier.Internal_Contact_Detail__c;
        company.appointmentRequirements = carrier.Appointment_Requirements__c;
        company.appointmentTimeline = carrier.Appointment_Timeline__c;
        company.quoteTat = carrier.Quote_TAT__c;
        company.demotechRating = carrier.Demotech_Rating__c;
        company.amBestRating = carrier.AMBest_Rating__c;
        
        // Map contact information
        company.contacts.service = carrier.Service__c;
        company.contacts.claims = carrier.Claims__c;
        company.contacts.underwriting = carrier.Underwriting__c;
        company.contacts.fax = carrier.Fax;
        
        // Parse commission percentage HTML field
        parseCommissionField(company, carrier.Commission_Percentage__c);
        
        // Map mailing address
        if (carrier.Mailing_Address__c != null) {
            company.mailingAddress.street = carrier.Mailing_Address__c.getStreet();
            company.mailingAddress.city = carrier.Mailing_Address__c.getCity();
            company.mailingAddress.state = carrier.Mailing_Address__c.getState();
            company.mailingAddress.zip = carrier.Mailing_Address__c.getPostalCode();
            company.mailingAddress.country = carrier.Mailing_Address__c.getCountry();
        }
        
        // Map overnight mailing address
        if (carrier.Mailing_Address_Overnight__c != null) {
            company.overnightAddress.street = carrier.Mailing_Address_Overnight__c.getStreet();
            company.overnightAddress.city = carrier.Mailing_Address_Overnight__c.getCity();
            company.overnightAddress.state = carrier.Mailing_Address_Overnight__c.getState();
            company.overnightAddress.zip = carrier.Mailing_Address_Overnight__c.getPostalCode();
            company.overnightAddress.country = carrier.Mailing_Address_Overnight__c.getCountry();
        }
    }
    
    /**
     * @description Parses the Commission Percentage HTML field to extract text and images
     * @param company The company response to update
     * @param commissionHtml The HTML content from Commission_Percentage__c field
     */
    private static void parseCommissionField(RI_CompanySearchDTOs.CompanySearchResponse company, String commissionHtml) {
        if (String.isBlank(commissionHtml)) {
            return;
        }
        
        // Store the full HTML
        company.commissionsHtml = commissionHtml;
        
        // Extract image URLs from img tags (using (?i) for case-insensitive)
        Pattern imgPattern = Pattern.compile('(?i)<img[^>]+src=["\']([^"\']+)["\'][^>]*>');
        Matcher imgMatcher = imgPattern.matcher(commissionHtml);
        
        while (imgMatcher.find()) {
            String imgSrc = imgMatcher.group(1);
            if (String.isNotBlank(imgSrc)) {
                company.commissionImages.add(imgSrc);
            }
        }
        
        // Strip HTML tags to get plain text
        company.commissions = stripHtmlTags(commissionHtml);
    }
    
    /**
     * @description Strips HTML tags from a string and returns plain text
     * @param html The HTML string
     * @return String Plain text without HTML tags
     */
    private static String stripHtmlTags(String html) {
        if (String.isBlank(html)) {
            return null;
        }
        
        // Remove HTML tags
        String plainText = html.replaceAll('<[^>]+>', '');
        
        // Decode common HTML entities
        plainText = plainText.replaceAll('&nbsp;', ' ');
        plainText = plainText.replaceAll('&amp;', '&');
        plainText = plainText.replaceAll('&lt;', '<');
        plainText = plainText.replaceAll('&gt;', '>');
        plainText = plainText.replaceAll('&quot;', '"');
        plainText = plainText.replaceAll('&#39;', '\'');
        
        // Remove extra whitespace
        plainText = plainText.trim();
        plainText = plainText.replaceAll('\\s+', ' ');
        
        return String.isNotBlank(plainText) ? plainText : null;
    }
    
    /**
     * @description Creates a new CarrierAttribute from a Carrier_Attribute__c record
     * @param record The Carrier_Attribute__c record
     * @return CarrierAttribute The new carrier attribute
     */
    private static RI_CompanySearchDTOs.CarrierAttribute createCarrierAttribute(Carrier_Attribute__c record) {
        RI_CompanySearchDTOs.CarrierAttribute carrierAttr = new RI_CompanySearchDTOs.CarrierAttribute();
        carrierAttr.lobType = record.Appointed_LOBs__c;
        carrierAttr.availableStates.add(record.State__c);
        
        // Create detail for this state
        RI_CompanySearchDTOs.AttributeDetail detail = createAttributeDetail(record);
        carrierAttr.details.add(detail);
        
        // Add tags to availableTags
        addTagsToCarrierAttribute(carrierAttr, record);
        
        return carrierAttr;
    }
    
    /**
     * @description Creates an AttributeDetail from a Carrier_Attribute__c record
     * @param record The Carrier_Attribute__c record
     * @return AttributeDetail The new attribute detail
     */
    private static RI_CompanySearchDTOs.AttributeDetail createAttributeDetail(Carrier_Attribute__c record) {
        RI_CompanySearchDTOs.AttributeDetail detail = new RI_CompanySearchDTOs.AttributeDetail();
        detail.state = record.State__c;
        detail.lob = record.Appointed_LOBs__c;
        detail.subLobs = record.Sub_LOBs__c;
        detail.acceptingAppointments = parseBooleanPicklist(record.Accepting_Appointment__c);
        detail.additionalQualifier = record.Additional_Qualifier__c;
        detail.raterAvailable = record.Rater_Available__c;
        detail.appointmentFees = String.valueOf(record.Appointment_Fees__c);
        detail.commission = String.valueOf(record.Commission_Percent__c);
        detail.promotions = record.Promotions__c;
        detail.tags = record.Additional_Qualifier_c__c;
        
        // Handle discounts (multi-select picklist)
        if (String.isNotBlank(record.Discounts__c)) {
            List<String> discountList = record.Discounts__c.split(';');
            for (String discount : discountList) {
                String trimmedDiscount = discount.trim();
                if (String.isNotBlank(trimmedDiscount)) {
                    detail.discounts.add(trimmedDiscount);
                }
            }
        }
        
        return detail;
    }
    
    /**
     * @description Adds tags to a CarrierAttribute from a Carrier_Attribute__c record
     * @param carrierAttr The carrier attribute to update
     * @param record The Carrier_Attribute__c record
     */
    private static void addTagsToCarrierAttribute(RI_CompanySearchDTOs.CarrierAttribute carrierAttr, Carrier_Attribute__c record) {
        if (String.isNotBlank(record.Additional_Qualifier__c)) {
            if (!carrierAttr.availableTags.contains(record.Additional_Qualifier__c)) {
                carrierAttr.availableTags.add(record.Additional_Qualifier__c);
            }
        }
        if (String.isNotBlank(record.Additional_Qualifier_c__c)) {
            if (!carrierAttr.availableTags.contains(record.Additional_Qualifier_c__c)) {
                carrierAttr.availableTags.add(record.Additional_Qualifier_c__c);
            }
        }
    }
    
    /**
     * @description Finds an existing CarrierAttribute by lobType
     * @param carrierAttributes List of existing carrier attributes
     * @param lobType The lobType to search for
     * @return CarrierAttribute The found carrier attribute or null
     */
    private static RI_CompanySearchDTOs.CarrierAttribute findCarrierAttribute(List<RI_CompanySearchDTOs.CarrierAttribute> carrierAttributes, String lobType) {
        for (RI_CompanySearchDTOs.CarrierAttribute attr : carrierAttributes) {
            if (attr.lobType == lobType) {
                return attr;
            }
        }
        return null;
    }

    /**
     * @description Converts picklist string values like "Yes"/"No" into Boolean
     * @param value The picklist value to convert
     * @return Boolean representation or null if not recognizable
     */
    private static Boolean parseBooleanPicklist(String value) {
        if (String.isBlank(value)) {
            return null;
        }

        String normalized = value.trim();
        if ('Yes'.equalsIgnoreCase(normalized) || 'True'.equalsIgnoreCase(normalized)) {
            return true;
        }
        if ('No'.equalsIgnoreCase(normalized) || 'False'.equalsIgnoreCase(normalized)) {
            return false;
        }
        return null;
    }
}
