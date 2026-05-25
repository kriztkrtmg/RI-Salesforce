/**
 * @description SObject → DTO mappers for the Markets REST API. Pure functions; no SOQL, no DML.
 *
 * Account splits:
 *   `Regulation__c`, `Tags__c` are multipicklist / CSV — split into `List&lt;String&gt;`.
 * Carrier_Attribute__c splits:
 *   `Regulation__c` (multipicklist), `Tags__c` (CSV), `Eligible_NAICS__c` (CSV).
 * Appointment__c expansion:
 *   `State__c` is a multipicklist (e.g. 'GA;CA') — one `CarrierAppointment` entry
 *   emitted per state, all sharing the row's `Carrier_Appointment_Status__c`.
 *   When the input list is null/empty, `appointments` is left null so JSON
 *   serialization omits the key from the carrier payload.
 */
public with sharing class RI_MarketsCarrierTransformer {
    private static final String MULTIPICKLIST_DELIMITER = ';';
    private static final String CSV_DELIMITER = ',';

    /**
     * @description Map a carrier `Account` (+ optional appointments) into the lightweight
     *              `CarrierSummary` shape used by the list and search endpoints.
     * @param acct          Carrier Account row with the carrier-level fields populated.
     * @param appointments  Appointments for this carrier scoped to the calling agent.
     *                      Pass null or empty to omit the `appointments` key.
     * @return              Populated DTO.
     */
    public static RI_MarketsCarrierDTO.CarrierSummary toCarrierSummary(
        Account acct,
        List<Appointment__c> appointments
    ) {
        RI_MarketsCarrierDTO.CarrierSummary dto = new RI_MarketsCarrierDTO.CarrierSummary();
        dto.id = acct.Id;
        dto.name = acct.Name;
        dto.logoUrl = acct.Logo_URL__c;
        dto.regulation = splitMultipicklist(acct.Regulation__c);
        dto.appointmentType = acct.AH_Appointment_Type__c;
        dto.amBestRating = acct.AMBest_Rating__c;
        dto.portalLink = acct.Carrier_Portal_URL__c;
        dto.tags = splitCsv(acct.Tags__c);
        dto.appointments = expandAppointments(appointments);
        return dto;
    }

    /**
     * @description Map a carrier `Account` + its source-scoped appetite footprint + optional
     *              appointments into the full `Carrier` shape used by the detail endpoint.
     * @param acct          Carrier Account row with the carrier-level fields populated.
     * @param appetites     `Carrier_Attribute__c` rows for this carrier (already source-filtered
     *                      by the caller). null/empty → empty `appetites` array.
     * @param appointments  Appointments for this carrier scoped to the calling agent.
     *                      null/empty → `appointments` key omitted.
     * @return              Populated DTO.
     */
    public static RI_MarketsCarrierDTO.Carrier toCarrier(
        Account acct,
        List<Carrier_Attribute__c> appetites,
        List<Appointment__c> appointments
    ) {
        RI_MarketsCarrierDTO.Carrier dto = new RI_MarketsCarrierDTO.Carrier();
        dto.id = acct.Id;
        dto.name = acct.Name;
        dto.logoUrl = acct.Logo_URL__c;
        dto.regulation = splitMultipicklist(acct.Regulation__c);
        dto.appointmentType = acct.AH_Appointment_Type__c;
        dto.amBestRating = acct.AMBest_Rating__c;
        dto.portalLink = acct.Carrier_Portal_URL__c;
        dto.tags = splitCsv(acct.Tags__c);
        dto.appointments = expandAppointments(appointments);
        dto.appetites = new List<RI_MarketsCarrierDTO.Appetite>();
        if (appetites != null) {
            for (Carrier_Attribute__c row : appetites) {
                dto.appetites.add(toAppetite(row));
            }
        }
        return dto;
    }

    /**
     * @description Map a single `Carrier_Attribute__c` row into the `Appetite` DTO.
     *              Splits multipicklist/CSV fields and converts numeric Decimal columns
     *              to Integer where the spec requires it.
     * @param row  `Carrier_Attribute__c` record with the appetite-level fields populated.
     * @return     Populated DTO.
     */
    public static RI_MarketsCarrierDTO.Appetite toAppetite(Carrier_Attribute__c row) {
        RI_MarketsCarrierDTO.Appetite dto = new RI_MarketsCarrierDTO.Appetite();
        dto.id = row.Id;
        dto.state = row.State__c;
        dto.lineOfBusiness = row.Appointed_LOBs__c;
        dto.subLineOfBusiness = row.Sub_LOBs__c;
        dto.regulation = splitMultipicklist(row.Regulation__c);
        dto.tags = splitCsv(row.Tags__c);
        dto.commissionRange = row.Commission_Percent__c;
        dto.eligibleNaics = RI_NaicsMatcher.parseList(row.Eligible_NAICS__c);
        dto.turnaroundTime = toIntegerOrNull(row.Turnaround_Time__c);
        dto.minYearsInBusiness = toIntegerOrNull(row.Min_Years_In_Business__c);
        dto.lastReviewed = row.Last_Reviewed__c;
        dto.appointmentStatus = row.Appointment_Status__c;
        return dto;
    }

    /**
     * @description Expand a list of `Appointment__c` rows into per-state `CarrierAppointment`
     *              entries. Each row's `State__c` multipicklist contributes one entry per
     *              state, all carrying the row's `Carrier_Appointment_Status__c`.
     * @param appointments  Appointment rows scoped to (agent, carrier). May be null/empty.
     * @return              null when the input is null/empty (so the JSON `appointments`
     *                      key is suppressed); otherwise the expanded entries.
     */
    public static List<RI_MarketsCarrierDTO.CarrierAppointment> expandAppointments(List<Appointment__c> appointments) {
        if (appointments == null || appointments.isEmpty()) {
            return null;
        }
        List<RI_MarketsCarrierDTO.CarrierAppointment> entries = new List<RI_MarketsCarrierDTO.CarrierAppointment>();
        for (Appointment__c appt : appointments) {
            String status = appt.Carrier_Appointment_Status__c;
            for (String stateCode : splitMultipicklist(appt.State__c)) {
                entries.add(new RI_MarketsCarrierDTO.CarrierAppointment(stateCode, status));
            }
        }
        return entries.isEmpty() ? null : entries;
    }

    @TestVisible
    private static List<String> splitMultipicklist(String value) {
        return splitOn(value, MULTIPICKLIST_DELIMITER);
    }

    @TestVisible
    private static List<String> splitCsv(String value) {
        return splitOn(value, CSV_DELIMITER);
    }

    private static List<String> splitOn(String value, String delimiter) {
        List<String> result = new List<String>();
        if (String.isBlank(value)) {
            return result;
        }
        Set<String> seen = new Set<String>();
        for (String item : value.split(delimiter)) {
            String trimmed = item.trim();
            if (!String.isBlank(trimmed) && !seen.contains(trimmed)) {
                seen.add(trimmed);
                result.add(trimmed);
            }
        }
        return result;
    }

    private static Integer toIntegerOrNull(Decimal value) {
        return value == null ? null : value.intValue();
    }
}
