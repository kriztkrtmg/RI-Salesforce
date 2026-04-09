/**
 * @description Maps Athena cross-sell home/flood `supporting_details` JSON into Property__c and upserts
 *              by Account + Unique_Key__c (Account shipping street/postal/state), matching quoting lookups.
 * @group Athena
 * @author Sumee
 * @last modified on  : 04-08-2026
 * @last modified by  : Sumee
 */
@SuppressWarnings('PMD.ExcessiveParameterList, PMD.CognitiveComplexity')
public with sharing class RI_AthenaCrossSellPropertyService {
    /**
     * @description Parses supporting_details JSON, builds a Property__c, and inserts or updates the matching asset.
     * @param accountId Account (master) for the property.
     * @param policyId Optional VRNA policy to link (new cross-sell homeowners/flood policy).
     * @param supportingDetailsJson `supporting_details` object as JSON (property, valuation, mortgage).
     */
    @SuppressWarnings('PMD.CognitiveComplexity')
    public static void upsertFromSupportingDetails(Id accountId, Id policyId, String supportingDetailsJson) {
        if (accountId == null || String.isBlank(supportingDetailsJson)) {
            return;
        }
        if (!Schema.sObjectType.Property__c.isAccessible()) {
            return;
        }

        Map<String, Object> root;
        try {
            root = (Map<String, Object>) JSON.deserializeUntyped(supportingDetailsJson);
        } catch (Exception e) {
            throw new IllegalArgumentException('Invalid supporting details JSON.');
        }
        if (root == null || root.isEmpty()) {
            return;
        }

        Map<String, Object> propMap = coalesceMap(
            childMap(root, 'property'),
            childMap(root, 'home_details'),
            childMap(root, 'home')
        );
        Map<String, Object> valuationMap = childMap(root, 'valuation');
        Map<String, Object> mortgageMap = childMap(root, 'mortgage');

        if (isEmptyMap(propMap) && isEmptyMap(valuationMap) && isEmptyMap(mortgageMap)) {
            return;
        }

        Account acct = queryAccount(accountId);
        if (acct == null) {
            return;
        }

        String preKey = propertyUniqueKeyFromAccount(acct);
        if (String.isBlank(preKey)) {
            return;
        }

        Property__c existing = findExistingProperty(accountId, preKey);
        Boolean isUpdate = existing != null;

        if (isUpdate && !Schema.sObjectType.Property__c.isUpdateable()) {
            return;
        }
        if (!isUpdate && !Schema.sObjectType.Property__c.isCreateable()) {
            return;
        }

        Property__c draft = buildPropertyDraft(acct, policyId, propMap, valuationMap, mortgageMap, isUpdate);
        if (draft == null) {
            return;
        }

        if (isUpdate) {
            draft.Id = existing.Id;
            update draft;
        } else {
            insert draft;
        }
    }

    private static Account queryAccount(Id accountId) {
        if (!Schema.sObjectType.Account.isAccessible()) {
            return null;
        }
        List<Account> rows = [
            SELECT Id, ShippingStreet, ShippingCity, ShippingStateCode, ShippingPostalCode, ShippingCountry
            FROM Account
            WHERE Id = :accountId
            LIMIT 1
        ];
        return rows.isEmpty() ? null : rows[0];
    }

    private static Property__c findExistingProperty(Id accountId, String propertyKey) {
        if (
            !Schema.sObjectType.Property__c.fields.Account__c.isAccessible() ||
            !Schema.sObjectType.Property__c.fields.Unique_Key__c.isAccessible()
        ) {
            return null;
        }
        List<Property__c> rows = [
            SELECT Id
            FROM Property__c
            WHERE Account__c = :accountId AND Unique_Key__c = :propertyKey
            ORDER BY CreatedDate DESC
            LIMIT 1
        ];
        return rows.isEmpty() ? null : rows[0];
    }

    private static String propertyUniqueKeyFromAccount(Account acct) {
        String street = acct.ShippingStreet != null ? acct.ShippingStreet : '';
        String postal = acct.ShippingPostalCode != null ? acct.ShippingPostalCode : '';
        String state = acct.ShippingStateCode != null ? String.valueOf(acct.ShippingStateCode) : '';
        return (street + postal + state).replace(' ', '');
    }

    private static Property__c buildPropertyDraft(
        Account acct,
        Id policyId,
        Map<String, Object> p,
        Map<String, Object> v,
        Map<String, Object> m,
        Boolean isUpdate
    ) {
        Property__c rec = new Property__c();
        putPlainIfAllowed(rec, Property__c.Account__c, acct.Id, isUpdate);

        if (policyId != null) {
            putPlainIfAllowed(rec, Property__c.Policy__c, policyId, isUpdate);
        }
        putTextIfAllowed(rec, Property__c.Lookup_Source__c, 'Cross-sell', isUpdate);

        putTextIfAllowed(rec, Property__c.Property_Street__c, acct.ShippingStreet, isUpdate);
        putTextIfAllowed(rec, Property__c.Property_City__c, acct.ShippingCity, isUpdate);
        putPicklistIfAllowed(rec, Property__c.Property_State__c, stringFromStateCode(acct.ShippingStateCode), isUpdate);
        putTextIfAllowed(rec, Property__c.Property_Postal_Code__c, acct.ShippingPostalCode, isUpdate);
        putPicklistIfAllowed(rec, Property__c.Property_Country__c, mapCountryPicklist(acct.ShippingCountry), isUpdate);

        if (!isEmptyMap(p)) {
            mapPropertySection(rec, p, isUpdate);
        }
        if (!isEmptyMap(v)) {
            mapValuationSection(rec, v, isUpdate);
        }
        if (!isEmptyMap(m)) {
            mapMortgageSection(rec, m, isUpdate);
        }

        return rec;
    }
    @SuppressWarnings('PMD.NcssMethodCount')
    private static void mapPropertySection(Property__c rec, Map<String, Object> p, Boolean isUpdate) {
        Object yb = coalesceObj(p.get('year_built'), p.get('yearBuilt'));
        if (yb != null) {
            String ys = String.valueOf(yb);
            if (ys.length() > 4) {
                ys = ys.substring(0, 4);
            }
            putTextIfAllowed(rec, Property__c.Year_Built__c, ys, isUpdate);
        }

        Decimal sq = firstDecimal(
            p,
            new List<String>{
                'living_area_sqft',
                'livingAreaSqft',
                'total_area',
                'totalArea',
                'square_footage',
                'squareFootage',
                'sqft'
            }
        );
        if (sq != null) {
            putDecimalIfAllowed(rec, Property__c.Square_Footage__c, sq, isUpdate);
            putDecimalIfAllowed(rec, Property__c.Total_Area__c, sq, isUpdate);
        }

        Decimal lot = firstDecimal(p, new List<String>{ 'lot_size', 'lotSize' });
        if (lot != null) {
            putDecimalIfAllowed(rec, Property__c.Lot_Size__c, lot, isUpdate);
            putDecimalIfAllowed(rec, Property__c.Land_Area__c, lot, isUpdate);
        }

        Integer beds = toInteger(p.get('bedrooms'));
        if (beds != null) {
            putDecimalIfAllowed(rec, Property__c.Number_of_Bed_Rooms__c, Decimal.valueOf(beds), isUpdate);
        }

        Integer fb = toInteger(p.get('bathrooms'));
        if (fb != null) {
            putDecimalIfAllowed(rec, Property__c.Number_of_Full_Baths__c, Decimal.valueOf(fb), isUpdate);
        }
        Integer hb = coalesceInt(toInteger(p.get('partial_bathrooms')), toInteger(p.get('half_bathrooms')));
        if (hb != null) {
            putDecimalIfAllowed(rec, Property__c.Number_of_Half_Baths__c, Decimal.valueOf(hb), isUpdate);
        }

        Integer rooms = toInteger(p.get('total_rooms'));
        if (rooms != null) {
            putDecimalIfAllowed(rec, Property__c.Number_of_Rooms__c, Decimal.valueOf(rooms), isUpdate);
        }

        String useType = coalesceStr(stringVal(p, 'use_type'), stringVal(p, 'useType'));
        putPicklistIfAllowed(rec, Property__c.Dwelling_Type__c, hintDwellingTypeForPicklist(useType), isUpdate);

        putPicklistIfAllowed(rec, Property__c.Dwell_Use__c, hintDwellUse(p), isUpdate);

        String occ = coalesceStr(stringVal(p, 'owner_occupied'), stringVal(p, 'ownerOccupied'));
        putPicklistIfAllowed(rec, Property__c.Dwelling_Occupancy__c, occ, isUpdate);

        putPicklistIfAllowed(
            rec,
            Property__c.Building_Condition__c,
            coalesceStr(stringVal(p, 'building_condition'), stringVal(p, 'buildingCondition')),
            isUpdate
        );
        putPicklistIfAllowed(
            rec,
            Property__c.Building_Quality__c,
            coalesceStr(stringVal(p, 'building_quality'), stringVal(p, 'buildingQuality')),
            isUpdate
        );
        putPicklistIfAllowed(
            rec,
            Property__c.Construction_Type__c,
            coalesceStr(stringVal(p, 'construction_type'), stringVal(p, 'constructionType')),
            isUpdate
        );
        putPicklistIfAllowed(
            rec,
            Property__c.Roof_Shape_Type__c,
            coalesceStr(stringVal(p, 'roof_type'), stringVal(p, 'roofType')),
            isUpdate
        );
        putPicklistIfAllowed(
            rec,
            Property__c.Roof_Material_Type__c,
            coalesceStr(stringVal(p, 'roof_covering'), stringVal(p, 'roofCovering')),
            isUpdate
        );
        putPicklistIfAllowed(
            rec,
            Property__c.Air_Conditioning_Type__c,
            coalesceStr(stringVal(p, 'air_conditioning'), stringVal(p, 'airConditioning')),
            isUpdate
        );

        String basementStr = stringVal(p, 'basement');
        if (String.isNotBlank(basementStr)) {
            putCheckboxIfAllowed(rec, Property__c.Basement__c, true, isUpdate);
            putPicklistIfAllowed(rec, Property__c.Basement_Type__c, basementStr, isUpdate);
        }

        putPicklistIfAllowed(
            rec,
            Property__c.Garage_Type__c,
            coalesceStr(stringVal(p, 'garage_type'), stringVal(p, 'garageType')),
            isUpdate
        );

        Integer garageCars = coalesceInt(toInteger(p.get('garage_num_cars')), toInteger(p.get('garageNumCars')));
        if (garageCars != null) {
            putDecimalIfAllowed(rec, Property__c.Number_of_Garage_Spaces__c, Decimal.valueOf(garageCars), isUpdate);
        }
    }

    private static void mapValuationSection(Property__c rec, Map<String, Object> v, Boolean isUpdate) {
        putTextIfAllowed(rec, Property__c.Assessor_Parcel_Number__c, stringVal(v, 'apn'), isUpdate);
        putDecimalIfAllowed(
            rec,
            Property__c.Estimated_Minimum_Market_Value__c,
            toDecimal(v.get('market_value_min')),
            isUpdate
        );
        putDecimalIfAllowed(
            rec,
            Property__c.Estimated_Maximum_Market_Value__c,
            toDecimal(v.get('market_value_max')),
            isUpdate
        );
        putDecimalIfAllowed(rec, Property__c.Land_Value__c, toDecimal(v.get('land_value')), isUpdate);
        putDecimalIfAllowed(rec, Property__c.Improvement_Value__c, toDecimal(v.get('improvement_value')), isUpdate);
        Object assessYear = v.get('assessment_year');
        if (assessYear != null) {
            String ay = String.valueOf(assessYear);
            if (ay.length() > 4) {
                ay = ay.substring(0, 4);
            }
            putTextIfAllowed(rec, Property__c.Assessment_Year__c, ay, isUpdate);
        }
        putDecimalIfAllowed(rec, Property__c.Assessed_Value__c, toDecimal(v.get('assessed_value')), isUpdate);
        putDecimalIfAllowed(
            rec,
            Property__c.Assessed_Market_Value__c,
            toDecimal(v.get('assessed_market_value')),
            isUpdate
        );
        Date sale = parseIsoDate(v.get('last_sale_date'));
        if (sale != null) {
            putDateIfAllowed(rec, Property__c.Purchase_Date__c, sale, isUpdate);
        }
    }

    private static void mapMortgageSection(Property__c rec, Map<String, Object> m, Boolean isUpdate) {
        putDecimalIfAllowed(rec, Property__c.Mortgagee_Loan_To_Value__c, toDecimal(m.get('loan_to_value')), isUpdate);
        putDecimalIfAllowed(rec, Property__c.Mortgagee_Balance__c, toDecimal(m.get('balance')), isUpdate);
        putDecimalIfAllowed(
            rec,
            Property__c.Mortgagee_Total_Lien_Balance__c,
            toDecimal(m.get('total_lien_balance')),
            isUpdate
        );
        putDecimalIfAllowed(rec, Property__c.Mortgagee_Loan_Amount__c, toDecimal(m.get('loan_amount')), isUpdate);
        putTextIfAllowed(rec, Property__c.Mortgagee_Full_Name__c, stringVal(m, 'lender'), isUpdate);
        putPicklistIfAllowed(
            rec,
            Property__c.Mortgagee_Loan_Type__c,
            coalesceStr(stringVal(m, 'loan_type'), stringVal(m, 'loanType')),
            isUpdate
        );
        putTextIfAllowed(
            rec,
            Property__c.Mortgagee_Title_Company__c,
            coalesceStr(stringVal(m, 'title_company'), stringVal(m, 'titleCompany')),
            isUpdate
        );
    }

    private static String hintDwellingTypeForPicklist(String useType) {
        if (String.isBlank(useType)) {
            return null;
        }
        String compact = useType.toLowerCase().replaceAll('\\s+', '');
        if (compact.contains('singlefamily') || compact.contains('single-family') || compact.equals('sfr')) {
            return 'ONE_FAMILY';
        }
        if (compact.contains('twofamily') || compact.contains('two-family')) {
            return 'TWO_FAMILY';
        }
        if (compact.contains('threefamily') || compact.contains('three-family')) {
            return 'THREE_FAMILY';
        }
        if (compact.contains('fourfamily') || compact.contains('four-family')) {
            return 'FOUR_FAMILY';
        }
        return useType;
    }

    private static String hintDwellUse(Map<String, Object> p) {
        String occ = coalesceStr(stringVal(p, 'owner_occupied'), stringVal(p, 'ownerOccupied'));
        if (String.isBlank(occ)) {
            return null;
        }
        if (occ.toLowerCase().contains('owner')) {
            return 'OWNERPRIMARY';
        }
        return null;
    }

    private static String mapCountryPicklist(String shippingCountry) {
        if (String.isBlank(shippingCountry)) {
            return 'USA';
        }
        String u = shippingCountry.toLowerCase();
        if (u == 'us' || u == 'usa' || u.contains('united states')) {
            return 'USA';
        }
        return null;
    }

    private static String stringFromStateCode(Object stateCode) {
        return stateCode == null ? null : String.valueOf(stateCode);
    }

    private static String resolvePicklistValue(SObjectField fieldToken, String incoming) {
        if (String.isBlank(incoming)) {
            return null;
        }
        Schema.DescribeFieldResult dfr = fieldToken.getDescribe();
        if (dfr.getType() != Schema.DisplayType.PICKLIST && dfr.getType() != Schema.DisplayType.MULTIPICKLIST) {
            return incoming.trim();
        }
        String trimmed = incoming.trim();
        for (Schema.PicklistEntry pe : dfr.getPicklistValues()) {
            if (!pe.isActive()) {
                continue;
            }
            if (pe.getValue().equalsIgnoreCase(trimmed)) {
                return pe.getValue();
            }
            if (pe.getLabel().equalsIgnoreCase(trimmed)) {
                return pe.getValue();
            }
        }
        return null;
    }

    private static void putPlainIfAllowed(Property__c rec, SObjectField field, Object value, Boolean isUpdate) {
        if (value == null) {
            return;
        }
        Schema.DescribeFieldResult d = field.getDescribe();
        if (!d.isAccessible()) {
            return;
        }
        if (isUpdate) {
            if (!d.isUpdateable()) {
                return;
            }
        } else if (!d.isCreateable()) {
            return;
        }
        rec.put(field, value);
    }

    private static void putTextIfAllowed(Property__c rec, SObjectField field, String value, Boolean isUpdate) {
        if (String.isBlank(value)) {
            return;
        }
        Integer len = field.getDescribe().getLength();
        if (len > 0 && value.length() > len) {
            value = value.substring(0, len);
        }
        putPlainIfAllowed(rec, field, value, isUpdate);
    }

    private static void putPicklistIfAllowed(Property__c rec, SObjectField field, String raw, Boolean isUpdate) {
        if (String.isBlank(raw)) {
            return;
        }
        String resolved = resolvePicklistValue(field, raw);
        if (String.isBlank(resolved)) {
            return;
        }
        putPlainIfAllowed(rec, field, resolved, isUpdate);
    }

    private static void putDecimalIfAllowed(Property__c rec, SObjectField field, Decimal value, Boolean isUpdate) {
        if (value == null) {
            return;
        }
        putPlainIfAllowed(rec, field, value, isUpdate);
    }

    private static void putDateIfAllowed(Property__c rec, SObjectField field, Date value, Boolean isUpdate) {
        if (value == null) {
            return;
        }
        putPlainIfAllowed(rec, field, value, isUpdate);
    }

    private static void putCheckboxIfAllowed(Property__c rec, SObjectField field, Boolean value, Boolean isUpdate) {
        if (value == null) {
            return;
        }
        putPlainIfAllowed(rec, field, value, isUpdate);
    }

    private static Map<String, Object> childMap(Map<String, Object> parent, String key) {
        if (parent == null || String.isBlank(key)) {
            return null;
        }
        Object o = parent.get(key);
        if (o instanceof Map<String, Object>) {
            return (Map<String, Object>) o;
        }
        return null;
    }

    private static Map<String, Object> coalesceMap(
        Map<String, Object> a,
        Map<String, Object> b,
        Map<String, Object> c
    ) {
        if (!isEmptyMap(a)) {
            return a;
        }
        if (!isEmptyMap(b)) {
            return b;
        }
        return c;
    }

    private static Boolean isEmptyMap(Map<String, Object> m) {
        return m == null || m.isEmpty();
    }

    private static String stringVal(Map<String, Object> m, String key) {
        if (m == null || String.isBlank(key)) {
            return null;
        }
        Object o = m.get(key);
        return o == null ? null : String.valueOf(o);
    }

    private static Object coalesceObj(Object a, Object b) {
        return a != null ? a : b;
    }

    private static String coalesceStr(String a, String b) {
        return String.isNotBlank(a) ? a : b;
    }

    private static Integer coalesceInt(Integer a, Integer b) {
        return a != null ? a : b;
    }

    private static Decimal firstDecimal(Map<String, Object> m, List<String> keys) {
        if (m == null || keys == null) {
            return null;
        }
        for (String k : keys) {
            Decimal d = toDecimal(m.get(k));
            if (d != null) {
                return d;
            }
        }
        return null;
    }

    private static Decimal toDecimal(Object o) {
        if (o == null) {
            return null;
        }
        if (o instanceof Decimal) {
            return (Decimal) o;
        }
        try {
            return Decimal.valueOf(String.valueOf(o));
        } catch (Exception e) {
            return null;
        }
    }

    private static Integer toInteger(Object o) {
        if (o == null) {
            return null;
        }
        try {
            return Integer.valueOf(String.valueOf(o));
        } catch (Exception e) {
            return null;
        }
    }

    private static Date parseIsoDate(Object o) {
        if (o == null) {
            return null;
        }
        String s = String.valueOf(o);
        try {
            return Date.valueOf(s);
        } catch (Exception e) {
            return null;
        }
    }
}
