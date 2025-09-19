/**
 * @author: Davleen Kaur
 * @date: 2025-09-18
 * @description Main utility class for building coverage gap analysis JSON requests.
 *              Orchestrates specialized mapper classes to create normalized DTO structures.
 */
public with sharing class RI_CoverageMapper {

    /**
     * @description Build the full normalized JSON request body for a given policy response object.
     * @param details RI_PolicyDetailsResponse wrapper containing policy, schedules, vehicles, coverages, properties
     * @return String JSON string for coverage gap analysis
     */
    public static String buildCoverageJson(RI_PolicyDetailsResponse details) {
        Map<String, Object> requestBody = new Map<String, Object>();

        // Use specialized mappers for each section
        Map<String, Object> policyInfo = RI_PolicyMapper.mapPolicyToDto(details.policy);
        requestBody.putAll(policyInfo);

        // Property details
        requestBody.put(
            'propertyDetails',
            RI_PropertyMapper.mapPropertyDetailsToDto(
                details.properties != null && !details.properties.isEmpty() ? details.properties[0] : null, 
                details.coverages
            )
        );

        // Coverages
        requestBody.put('coverages', RI_CoverageOptionsMapper.mapCoveragesToDto(details.coverages, details.relatedPolicyTypes));

        // Premiums
        requestBody.put('premiums', RI_PolicyMapper.mapPremiumsToDto(details.policy));

        // Deductibles
        requestBody.put('deductibles', RI_CoverageOptionsMapper.mapDeductiblesToDto(details.coverages));

        // Drivers
        requestBody.put('drivers', RI_DriverMapper.mapDriversToDto(details.schedules));

        // Vehicles
        requestBody.put('vehicles', RI_VehicleMapper.mapVehiclesToDto(details.vehicles, details.coverages));

        return JSON.serialize(requestBody);
    }

}
