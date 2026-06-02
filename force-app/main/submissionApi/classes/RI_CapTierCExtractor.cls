/**
 * @description Walks a deserialized CAP submission DTO and emits a flat list of
 *              Tier-C attribute records — fields the wire schema accepts but
 *              that have no dedicated SObject column today. Each row is a
 *              (Field path, Value) pair anchored to the parent Submission__c.
 *
 *              Tier-C inventory tracked here mirrors `cap-sf-schema-mapping.md`:
 *              - business: 9 fields (squareFootage, operationsDescription,
 *                priorLosses5yr, operationType, radiusOfOperation,
 *                annualMileage, hazmtCertified, numPowerUnits, numTrailers)
 *              - account.physicalAddress (4 leaf sub-fields)
 *              - drivers[]: industry, mvrStatus
 *              - vehicles[]: bodyType, color, vehicleType
 *              - coverages[]: perAccidentLimit, perEmployeeLimit, policyLimit,
 *                valuationMethod
 *              - property.mortgagee.loanNumber + 4 address sub-fields
 *
 *              When a Tier-C field is later promoted to its own column, drop
 *              its entry from this extractor (or leave it — the column write
 *              takes precedence semantically; the attribute row becomes a
 *              redundant audit trail until removed).
 */
public with sharing class RI_CapTierCExtractor {
    public static List<RI_Submission_Attribute__c> extract(RI_CapDTO dto, Id submissionId) {
        List<RI_Submission_Attribute__c> out = new List<RI_Submission_Attribute__c>();
        if (dto == null || submissionId == null) {
            return out;
        }

        if (dto.business != null) {
            RI_CapDTO.BusinessDTO b = dto.business;
            addIf(out, submissionId, 'business.squareFootage', b.squareFootage);
            addIf(out, submissionId, 'business.operationsDescription', b.operationsDescription);
            addIf(out, submissionId, 'business.priorLosses5yr', b.priorLosses5yr);
            addIf(out, submissionId, 'business.operationType', b.operationType);
            addIf(out, submissionId, 'business.radiusOfOperation', b.radiusOfOperation);
            addIf(out, submissionId, 'business.annualMileage', b.annualMileage);
            addIf(out, submissionId, 'business.hazmtCertified', b.hazmtCertified);
            addIf(out, submissionId, 'business.numPowerUnits', b.numPowerUnits);
            addIf(out, submissionId, 'business.numTrailers', b.numTrailers);
        }

        if (dto.account != null && dto.account.physicalAddress != null) {
            RI_CapDTO.Address pa = dto.account.physicalAddress;
            addIf(out, submissionId, 'account.physicalAddress.street', pa.street);
            addIf(out, submissionId, 'account.physicalAddress.city', pa.city);
            addIf(out, submissionId, 'account.physicalAddress.state', pa.state);
            addIf(out, submissionId, 'account.physicalAddress.postalCode', pa.postalCode);
        }

        if (dto.policies != null) {
            for (Integer pi = 0; pi < dto.policies.size(); pi++) {
                RI_CapPolicyDTO.PolicyDTO p = dto.policies[pi];
                if (p == null) {
                    continue;
                }
                String pPath = 'policies[' + pi + ']';
                if (p.drivers != null) {
                    for (Integer di = 0; di < p.drivers.size(); di++) {
                        RI_CapPolicyDTO.Driver d = p.drivers[di];
                        if (d == null) {
                            continue;
                        }
                        String dPath = pPath + '.drivers[' + di + ']';
                        addIf(out, submissionId, dPath + '.industry', d.industry);
                        addIf(out, submissionId, dPath + '.mvrStatus', d.mvrStatus);
                    }
                }
                if (p.vehicles != null) {
                    for (Integer vi = 0; vi < p.vehicles.size(); vi++) {
                        RI_CapPolicyDTO.Vehicle v = p.vehicles[vi];
                        if (v == null) {
                            continue;
                        }
                        String vPath = pPath + '.vehicles[' + vi + ']';
                        addIf(out, submissionId, vPath + '.bodyType', v.bodyType);
                        addIf(out, submissionId, vPath + '.color', v.color);
                        addIf(out, submissionId, vPath + '.vehicleType', v.vehicleType);
                    }
                }
                if (p.coverages != null) {
                    for (Integer ci = 0; ci < p.coverages.size(); ci++) {
                        RI_CapPolicyDTO.Coverage cov = p.coverages[ci];
                        if (cov == null) {
                            continue;
                        }
                        String cPath = pPath + '.coverages[' + ci + ']';
                        addIf(out, submissionId, cPath + '.perAccidentLimit', cov.perAccidentLimit);
                        addIf(out, submissionId, cPath + '.perEmployeeLimit', cov.perEmployeeLimit);
                        addIf(out, submissionId, cPath + '.policyLimit', cov.policyLimit);
                        addIf(out, submissionId, cPath + '.valuationMethod', cov.valuationMethod);
                    }
                }
                if (p.property != null && p.property.mortgagee != null) {
                    RI_CapPolicyDTO.Mortgagee m = p.property.mortgagee;
                    String mPath = pPath + '.property.mortgagee';
                    addIf(out, submissionId, mPath + '.loanNumber', m.loanNumber);
                    if (m.address != null) {
                        addIf(out, submissionId, mPath + '.address.street', m.address.street);
                        addIf(out, submissionId, mPath + '.address.city', m.address.city);
                        addIf(out, submissionId, mPath + '.address.state', m.address.state);
                        addIf(out, submissionId, mPath + '.address.postalCode', m.address.postalCode);
                    }
                }
            }
        }
        return out;
    }

    private static void addIf(List<RI_Submission_Attribute__c> bag, Id subId, String path, Object value) {
        if (value == null) {
            return;
        }
        if (value instanceof String && String.isBlank((String) value)) {
            return;
        }
        RI_Submission_Attribute__c row = new RI_Submission_Attribute__c(
            Submission__c = subId,
            Field__c = path,
            Value__c = String.valueOf(value)
        );
        bag.add(row);
    }
}
