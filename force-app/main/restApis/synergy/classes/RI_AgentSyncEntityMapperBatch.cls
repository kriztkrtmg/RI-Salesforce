@SuppressWarnings(
    'PMD.CognitiveComplexity, PMD.NcssMethodCount, PMD.ExcessiveParameterList, PMD.VariableNamingConventions'
)
public class RI_AgentSyncEntityMapperBatch implements Database.Batchable<sObject>, Database.Stateful {
    private List<RI_AgentSyncRequest> agentSyncDtos;
    private Set<Id> accountIds = new Set<Id>();

    public RI_AgentSyncEntityMapperBatch(List<RI_AgentSyncRequest> agentSyncDtos) {
        this.agentSyncDtos = agentSyncDtos;
        this.accountIds = getAccountIdsFromSyncDtos();
    }

    public Database.QueryLocator start(Database.BatchableContext BC) {
        return Database.getQueryLocator([SELECT Id, Name, OwnerId FROM Account WHERE Id IN :accountIds]);
    }

    public void finish(Database.BatchableContext BC) {
        Logger.info('Finishing batch process for class RI_AgentSyncEntityMapperBatch.');
        Logger.saveLog();
    }

    public void execute(Database.BatchableContext BC, List<Account> scope) {
        Map<Id, Account> accountMap = new Map<Id, Account>();
        Map<Id, NIPR_License__c> niprLicensesToUpdate = new Map<Id, NIPR_License__c>();
        List<NIPR_License__c> niprLicensesToInsert = new List<NIPR_License__c>();
        Map<Id, NIPR_Line_of_Authority__c> niprLineOfAuthorityToUpdate = new Map<Id, NIPR_Line_of_Authority__c>();
        List<NIPR_Line_of_Authority__c> niprLineOfAuthorityToInsert = new List<NIPR_Line_of_Authority__c>();
        Map<Integer, List<NIPR_Line_of_Authority__c>> pendingLoasForNewLicenseRows = new Map<Integer, List<NIPR_Line_of_Authority__c>>();
        Map<Integer, List<NIPR_Line_of_Authority__c>> pendingLoaRelinksForNewLicenseRows = new Map<Integer, List<NIPR_Line_of_Authority__c>>();
        Map<Id, NIPR_Carrier_Appointment__c> niprCarrierAppointmentsToUpdate = new Map<Id, NIPR_Carrier_Appointment__c>();
        List<NIPR_Carrier_Appointment__c> niprCarrierAppointmentsToInsert = new List<NIPR_Carrier_Appointment__c>();
        Map<Id, Account> accountsToUpdateById = new Map<Id, Account>();

        for (Account account : scope) {
            accountMap.put(account.Id, account);
        }

        List<NIPR_License__c> niprLicenses = [
            SELECT
                Id,
                Name,
                Residency_Status__c,
                State_Code__c,
                Status__c,
                Class__c,
                Employee_Account__c,
                Expiration_Date__c,
                Issue_Date__c
            FROM NIPR_License__c
            WHERE Employee_Account__c IN :accountMap.keySet()
        ];
        List<NIPR_Line_of_Authority__c> niprLineOfAuthorities = [
            SELECT
                Id,
                Employee_Account__c,
                State_Code__c,
                Status__c,
                Issue_Date__c,
                Status_Date__c,
                Status_Reason__c,
                Name
            FROM NIPR_Line_of_Authority__c
            WHERE Employee_Account__c IN :accountMap.keySet()
        ];

        Map<Integer, NIPR_License__c> niprStateVsLicenseMap = new Map<Integer, NIPR_License__c>();
        for (NIPR_License__c niprLicense : niprLicenses) {
            Integer licenseKey = generateLicenseMatchKey(
                niprLicense.Employee_Account__c,
                niprLicense.Name,
                niprLicense.State_Code__c,
                niprLicense.Class__c
            );
            niprStateVsLicenseMap.put(licenseKey, niprLicense);
        }

        Map<Integer, NIPR_Line_of_Authority__c> niprLineOfAuthoritiesMap = new Map<Integer, NIPR_Line_of_Authority__c>();
        for (NIPR_Line_of_Authority__c niprLineOfAuthority : niprLineOfAuthorities) {
            Integer loaKey = generateKeyHash(
                niprLineOfAuthority.Employee_Account__c,
                niprLineOfAuthority.Name,
                null,
                null,
                niprLineOfAuthority.State_Code__c
            );
            niprLineOfAuthoritiesMap.put(loaKey, niprLineOfAuthority);
        }

        for (RI_AgentSyncRequest agentSyncDto : agentSyncDtos) {
            if (!accountMap.containsKey(agentSyncDto.accountId)) {
                continue;
            }
            setNIPRContactDetail(
                agentSyncDto.addressDetail,
                agentSyncDto.contactDetail,
                accountMap.get(agentSyncDto.accountId),
                accountsToUpdateById
            );

            for (RI_AgentSyncState agentSyncState : agentSyncDto.states) {
                List<RI_AgentSyncLicense> syncLicenses = resolveLicensesForState(agentSyncState);
                for (RI_AgentSyncLicense syncLicense : syncLicenses) {
                    Integer accountLicenseKey = generateLicenseMatchKey(
                        agentSyncDto.accountId,
                        syncLicense != null ? syncLicense.name : null,
                        agentSyncState.stateCode,
                        syncLicense != null ? syncLicense.className : null
                    );
                    NIPR_License__c licenseForLoas;
                    Integer newLicenseInsertIndex;
                    if (niprStateVsLicenseMap.containsKey(accountLicenseKey)) {
                        licenseForLoas = niprStateVsLicenseMap.get(accountLicenseKey);
                        setLicenseDetails(licenseForLoas, syncLicense);
                        if (licenseForLoas.Id != null) {
                            niprLicensesToUpdate.put(licenseForLoas.Id, licenseForLoas);
                            newLicenseInsertIndex = null;
                        } else {
                            Integer pendingIdx = niprLicensesToInsert.indexOf(licenseForLoas);
                            newLicenseInsertIndex = pendingIdx >= 0 ? pendingIdx : null;
                        }
                    } else {
                        licenseForLoas = new NIPR_License__c();
                        setLicenseDetails(licenseForLoas, syncLicense);
                        licenseForLoas.Employee_Account__c = agentSyncDto.accountId;
                        licenseForLoas.OwnerId = accountMap.get(agentSyncDto.accountId).OwnerId;
                        licenseForLoas.State_Code__c = agentSyncState.stateCode;
                        niprLicensesToInsert.add(licenseForLoas);
                        niprStateVsLicenseMap.put(accountLicenseKey, licenseForLoas);
                        newLicenseInsertIndex = niprLicensesToInsert.size() - 1;
                    }

                    if (syncLicense == null || syncLicense.lineOfAuthorities == null) {
                        continue;
                    }
                    for (RI_AgentSyncLineOfAuthority agentSyncLineOfAuthority : syncLicense.lineOfAuthorities) {
                        Integer key = generateKeyHash(
                            agentSyncDto.accountId,
                            agentSyncLineOfAuthority.name,
                            null,
                            null,
                            agentSyncState.stateCode
                        );

                        if (niprLineOfAuthoritiesMap.containsKey(key)) {
                            NIPR_Line_of_Authority__c loa = niprLineOfAuthoritiesMap.get(key);
                            setLineOfAuthorityDetails(loa, agentSyncLineOfAuthority);
                            if (licenseForLoas.Id != null) {
                                loa.License__c = licenseForLoas.Id;
                                niprLineOfAuthorityToUpdate.put(loa.Id, loa);
                            } else if (loa.Id != null) {
                                if (!pendingLoaRelinksForNewLicenseRows.containsKey(newLicenseInsertIndex)) {
                                    pendingLoaRelinksForNewLicenseRows.put(
                                        newLicenseInsertIndex,
                                        new List<NIPR_Line_of_Authority__c>()
                                    );
                                }
                                if (!pendingLoaRelinksForNewLicenseRows.get(newLicenseInsertIndex).contains(loa)) {
                                    pendingLoaRelinksForNewLicenseRows.get(newLicenseInsertIndex).add(loa);
                                }
                            } else {
                                if (!pendingLoasForNewLicenseRows.containsKey(newLicenseInsertIndex)) {
                                    pendingLoasForNewLicenseRows.put(
                                        newLicenseInsertIndex,
                                        new List<NIPR_Line_of_Authority__c>()
                                    );
                                }
                                if (!pendingLoasForNewLicenseRows.get(newLicenseInsertIndex).contains(loa)) {
                                    pendingLoasForNewLicenseRows.get(newLicenseInsertIndex).add(loa);
                                }
                            }
                        } else {
                            NIPR_Line_of_Authority__c loa = new NIPR_Line_of_Authority__c();
                            setLineOfAuthorityDetails(loa, agentSyncLineOfAuthority);
                            loa.Employee_Account__c = agentSyncDto.accountId;
                            loa.OwnerId = accountMap.get(agentSyncDto.accountId).OwnerId;
                            loa.State_Code__c = agentSyncLineOfAuthority.stateCode;

                            if (agentSyncLineOfAuthority.name != null && agentSyncLineOfAuthority.name != '') {
                                loa.Name = agentSyncLineOfAuthority.name;
                            }

                            if (licenseForLoas.Id != null) {
                                loa.License__c = licenseForLoas.Id;
                                niprLineOfAuthorityToInsert.add(loa);
                            } else {
                                if (!pendingLoasForNewLicenseRows.containsKey(newLicenseInsertIndex)) {
                                    pendingLoasForNewLicenseRows.put(
                                        newLicenseInsertIndex,
                                        new List<NIPR_Line_of_Authority__c>()
                                    );
                                }
                                pendingLoasForNewLicenseRows.get(newLicenseInsertIndex).add(loa);
                            }
                            niprLineOfAuthoritiesMap.put(key, loa);
                        }
                    }
                }
            }
        }

        if (!accountsToUpdateById.isEmpty()) {
            Database.SaveResult[] updateResults = Database.update(accountsToUpdateById.values(), false);
            handleInsertUpdateErrors(updateResults, 'Account Update');
        }
        if (!niprLicensesToInsert.isEmpty()) {
            Database.SaveResult[] licenseInsertResults = Database.insert(niprLicensesToInsert, false);
            handleInsertUpdateErrors(licenseInsertResults, 'License Insert');
            for (Integer i = 0; i < niprLicensesToInsert.size(); i++) {
                if (i >= licenseInsertResults.size() || !licenseInsertResults[i].isSuccess()) {
                    continue;
                }
                Id newLicenseId = licenseInsertResults[i].getId();
                if (pendingLoasForNewLicenseRows.containsKey(i)) {
                    for (NIPR_Line_of_Authority__c loa : pendingLoasForNewLicenseRows.get(i)) {
                        loa.License__c = newLicenseId;
                        niprLineOfAuthorityToInsert.add(loa);
                    }
                }
                if (pendingLoaRelinksForNewLicenseRows.containsKey(i)) {
                    for (NIPR_Line_of_Authority__c loa : pendingLoaRelinksForNewLicenseRows.get(i)) {
                        loa.License__c = newLicenseId;
                        niprLineOfAuthorityToUpdate.put(loa.Id, loa);
                    }
                }
            }
        }
        if (!niprLicensesToUpdate.isEmpty()) {
            Database.SaveResult[] updateResults = Database.update(
                new List<NIPR_License__c>(niprLicensesToUpdate.values()),
                false
            );
            handleInsertUpdateErrors(updateResults, 'License Update');
        }

        processCarrierAppointmentsAfterLicenses(
            accountMap,
            niprCarrierAppointmentsToUpdate,
            niprCarrierAppointmentsToInsert
        );

        if (!niprCarrierAppointmentsToInsert.isEmpty()) {
            Database.SaveResult[] insertResults = Database.insert(niprCarrierAppointmentsToInsert, false);
            handleInsertUpdateErrors(insertResults, 'Carrier Appointment Insert');
        }
        if (!niprCarrierAppointmentsToUpdate.isEmpty()) {
            Database.SaveResult[] updateResults = Database.update(
                new List<NIPR_Carrier_Appointment__c>(niprCarrierAppointmentsToUpdate.values()),
                false
            );
            handleInsertUpdateErrors(updateResults, 'Carrier Appointment Update');
        }

        if (!niprLineOfAuthorityToInsert.isEmpty()) {
            Database.SaveResult[] insertResults = Database.insert(niprLineOfAuthorityToInsert, false);
            handleInsertUpdateErrors(insertResults, 'Line of Authority Insert');
        }
        if (!niprLineOfAuthorityToUpdate.isEmpty()) {
            Database.SaveResult[] updateResults = Database.update(
                new List<NIPR_Line_of_Authority__c>(niprLineOfAuthorityToUpdate.values()),
                false
            );
            handleInsertUpdateErrors(updateResults, 'Line of Authority Update');
        }
    }

    /**
     * One API carrier appointment is upserted once per NIPR license in that carrier row's state (same employee).
     */
    private void processCarrierAppointmentsAfterLicenses(
        Map<Id, Account> accountMap,
        Map<Id, NIPR_Carrier_Appointment__c> niprCarrierAppointmentsToUpdate,
        List<NIPR_Carrier_Appointment__c> niprCarrierAppointmentsToInsert
    ) {
        if (accountMap.isEmpty()) {
            return;
        }
        List<NIPR_License__c> licensesReloaded = [
            SELECT Id, Employee_Account__c, State_Code__c
            FROM NIPR_License__c
            WHERE Employee_Account__c IN :accountMap.keySet()
        ];
        Map<String, List<NIPR_License__c>> licensesByAccountState = new Map<String, List<NIPR_License__c>>();
        for (NIPR_License__c lic : licensesReloaded) {
            String gk = String.valueOf(lic.Employee_Account__c) + '-' + lic.State_Code__c;
            if (!licensesByAccountState.containsKey(gk)) {
                licensesByAccountState.put(gk, new List<NIPR_License__c>());
            }
            licensesByAccountState.get(gk).add(lic);
        }

        List<NIPR_Carrier_Appointment__c> existingCarrierAppointments = [
            SELECT
                Id,
                Name,
                Effective_Date__c,
                State_Code__c,
                Employee_Account__c,
                Line_of_Authority__c,
                Renewal_Date__c,
                Status__c,
                Termination_Date__c,
                Termination_Reason__c,
                License__c
            FROM NIPR_Carrier_Appointment__c
            WHERE Employee_Account__c IN :accountMap.keySet()
        ];
        Map<Integer, NIPR_Carrier_Appointment__c> existingByCompositeKey = new Map<Integer, NIPR_Carrier_Appointment__c>();
        for (NIPR_Carrier_Appointment__c ca : existingCarrierAppointments) {
            Integer compositeKey = generateCarrierAppointmentMatchKey(
                ca.Employee_Account__c,
                ca.Name,
                ca.Line_of_Authority__c,
                ca.Status__c,
                ca.State_Code__c,
                ca.License__c
            );
            existingByCompositeKey.put(compositeKey, ca);
        }

        for (RI_AgentSyncRequest agentSyncDto : agentSyncDtos) {
            if (!accountMap.containsKey(agentSyncDto.accountId)) {
                continue;
            }
            for (RI_AgentSyncState agentSyncState : agentSyncDto.states) {
                if (agentSyncState.carrierAppointments == null) {
                    continue;
                }
                for (RI_AgentSyncCarrierAppointment capDto : agentSyncState.carrierAppointments) {
                    String capState = capDto.stateCode != null &&
                        capDto.stateCode != ''
                        ? capDto.stateCode
                        : agentSyncState.stateCode;
                    String licenseGroupKey = String.valueOf(agentSyncDto.accountId) + '-' + capState;
                    List<NIPR_License__c> licensesForCap = licensesByAccountState.get(licenseGroupKey);
                    if (licensesForCap == null || licensesForCap.isEmpty()) {
                        continue;
                    }
                    for (NIPR_License__c lic : licensesForCap) {
                        Integer matchKey = generateCarrierAppointmentMatchKey(
                            agentSyncDto.accountId,
                            capDto.name,
                            capDto.lineOfAuthority,
                            capDto.status,
                            capState,
                            lic.Id
                        );
                        if (existingByCompositeKey.containsKey(matchKey)) {
                            NIPR_Carrier_Appointment__c existing = existingByCompositeKey.get(matchKey);
                            setCarrierAppoinmentDetails(existing, capDto);
                            existing.License__c = lic.Id;
                            niprCarrierAppointmentsToUpdate.put(existing.Id, existing);
                        } else {
                            NIPR_Carrier_Appointment__c rec = new NIPR_Carrier_Appointment__c();
                            setCarrierAppoinmentDetails(rec, capDto);
                            rec.Employee_Account__c = agentSyncDto.accountId;
                            rec.OwnerId = accountMap.get(agentSyncDto.accountId).OwnerId;
                            rec.State_Code__c = capState;
                            if (capDto.name != null && capDto.name != '') {
                                rec.Name = capDto.name;
                            }
                            rec.License__c = lic.Id;
                            niprCarrierAppointmentsToInsert.add(rec);
                        }
                    }
                }
            }
        }
    }

    private static Integer generateCarrierAppointmentMatchKey(
        Id accountId,
        String name,
        String lineOfAuthority,
        String status,
        String stateCode,
        Id licenseId
    ) {
        String delimiter = '_';
        String combinedString =
            (accountId != null ? String.valueOf(accountId) : '') +
            delimiter +
            (name != null ? name : '') +
            delimiter +
            (lineOfAuthority != null ? lineOfAuthority : '') +
            delimiter +
            (stateCode != null ? stateCode : '') +
            delimiter +
            (status != null ? status : '') +
            delimiter +
            (licenseId != null ? String.valueOf(licenseId) : '');
        return combinedString.hashCode();
    }

    private static void setLicenseDetails(NIPR_License__c license, RI_AgentSyncLicense licenseDetails) {
        if (licenseDetails != null) {
            if (licenseDetails.className != null && licenseDetails.className != '') {
                license.Class__c = licenseDetails.className;
            }
            if (licenseDetails.expirationDate != null && licenseDetails.expirationDate != '') {
                license.Expiration_Date__c = RI_Utils.convertToSalesforceDate(licenseDetails.expirationDate);
            }
            if (licenseDetails.residencyStatus != null && licenseDetails.residencyStatus != '') {
                license.Residency_Status__c = licenseDetails.residencyStatus;
            }
            if (licenseDetails.status != null && licenseDetails.status != '') {
                license.Status__c = licenseDetails.status;
            }
            if (licenseDetails.issueDate != null && licenseDetails.issueDate != '') {
                license.Issue_Date__c = RI_Utils.convertToSalesforceDate(licenseDetails.issueDate);
            }
            if (licenseDetails.name != null && licenseDetails.name != '') {
                license.Name = licenseDetails.name;
            }
        }
    }

    private static void setCarrierAppoinmentDetails(
        NIPR_Carrier_Appointment__c carrierAppointment,
        RI_AgentSyncCarrierAppointment carrierAppointmentDetails
    ) {
        if (carrierAppointmentDetails != null) {
            if (carrierAppointmentDetails.effectiveDate != null && carrierAppointmentDetails.effectiveDate != '') {
                carrierAppointment.Effective_Date__c = RI_Utils.convertToSalesforceDate(
                    carrierAppointmentDetails.effectiveDate
                );
            }
            if (carrierAppointmentDetails.renewalDate != null && carrierAppointmentDetails.renewalDate != '') {
                carrierAppointment.Renewal_Date__c = RI_Utils.convertToSalesforceDate(
                    carrierAppointmentDetails.renewalDate
                );
            }
            if (carrierAppointmentDetails.status != null && carrierAppointmentDetails.status != '') {
                carrierAppointment.Status__c = carrierAppointmentDetails.status;
            }
            if (carrierAppointmentDetails.terminationDate != null && carrierAppointmentDetails.terminationDate != '') {
                carrierAppointment.Termination_Date__c = RI_Utils.convertToSalesforceDate(
                    carrierAppointmentDetails.terminationDate
                );
            }
            if (
                carrierAppointmentDetails.terminationReason != null &&
                carrierAppointmentDetails.terminationReason != ''
            ) {
                carrierAppointment.Termination_Reason__c = carrierAppointmentDetails.terminationReason;
            }
            if (carrierAppointmentDetails.lineOfAuthority != null && carrierAppointmentDetails.lineOfAuthority != '') {
                carrierAppointment.Line_of_Authority__c = carrierAppointmentDetails.lineOfAuthority;
            }
        }
    }

    private static void setLineOfAuthorityDetails(
        NIPR_Line_of_Authority__c loa,
        RI_AgentSyncLineOfAuthority loaDetails
    ) {
        if (loaDetails != null) {
            if (loaDetails.statusDate != null && loaDetails.statusDate != '') {
                loa.Status_Date__c = RI_Utils.convertToSalesforceDate(loaDetails.statusDate);
            }
            if (loaDetails.issueDate != null && loaDetails.issueDate != '') {
                loa.Issue_Date__c = RI_Utils.convertToSalesforceDate(loaDetails.issueDate);
            }
            if (loaDetails.status != null && loaDetails.status != '') {
                loa.Status__c = loaDetails.status;
            }
            if (loaDetails.statusReason != null && loaDetails.statusReason != '') {
                loa.Status_Reason__c = loaDetails.statusReason;
            }
            if (loaDetails.renewalDate != null && loaDetails.renewalDate != '') {
                loa.Renewal_Date__c = RI_Utils.convertToSalesforceDate(loaDetails.renewalDate);
            }
        }
    }

    private static void setNIPRContactDetail(
        List<RI_AgentSyncAddressDetail> addressDetails,
        RI_AgentSyncContactDetail contactDetail,
        Account account,
        Map<Id, Account> accountsToUpdateById
    ) {
        if (account == null) {
            return;
        }
        account.Last_NIPR_Sync_Date__c = DateTime.now();
        if (contactDetail != null) {
            if (contactDetail.firstName != null && contactDetail.firstName != '') {
                account.NIPR_First_Name__c = contactDetail.firstName;
            }
            if (contactDetail.lastName != null && contactDetail.lastName != '') {
                account.NIPR_Last_Name__c = contactDetail.lastName;
            }
            if (contactDetail.dateOfBirth != null && contactDetail.dateOfBirth != '') {
                account.NIPR_Date_of_Birth__c = RI_Utils.convertToSalesforceDate(contactDetail.dateOfBirth);
            }
        }

        if (addressDetails != null) {
            for (RI_AgentSyncAddressDetail address : addressDetails) {
                if (address != null && address.type.equals('Residence')) {
                    if (address.line1 != null && address.line1 != '') {
                        account.Residence_Address__Street__s = address.line1;
                    }
                    if (address.city != null && address.city != '') {
                        account.Residence_Address__City__s = address.city;
                    }
                    if (address.zip != null && address.zip != '') {
                        account.Residence_Address__PostalCode__s = address.zip;
                    }
                    if (address.state != null && address.state != '') {
                        account.Residence_Address__StateCode__s = address.state;
                    }
                    account.Residence_Address__CountryCode__s = 'US';
                }

                if (address != null && address.type.equals('Business')) {
                    if (address.line1 != null && address.line1 != '') {
                        account.Business_Address__Street__s = address.line1;
                    }
                    if (address.city != null && address.city != '') {
                        account.Business_Address__City__s = address.city;
                    }
                    if (address.zip != null && address.zip != '') {
                        account.Business_Address__PostalCode__s = address.zip;
                    }
                    if (address.state != null && address.state != '') {
                        account.Business_Address__StateCode__s = address.state;
                    }
                    account.Business_Address__CountryCode__s = 'US';
                }

                if (address != null && address.type.equals('Mailing')) {
                    if (address.line1 != null && address.line1 != '') {
                        account.Mailing_Address__Street__s = address.line1;
                    }
                    if (address.city != null && address.city != '') {
                        account.Mailing_Address__City__s = address.city;
                    }
                    if (address.zip != null && address.zip != '') {
                        account.Mailing_Address__PostalCode__s = address.zip;
                    }
                    if (address.state != null && address.state != '') {
                        account.Mailing_Address__StateCode__s = address.state;
                    }
                    account.Mailing_Address__CountryCode__s = 'US';
                }
            }
        }

        accountsToUpdateById.put(account.Id, account);
    }

    private static void handleInsertUpdateErrors(Database.SaveResult[] results, String operation) {
        for (Database.SaveResult result : results) {
            if (!result.isSuccess()) {
                Logger.error('Error during: ' + operation + ' ' + result.getErrors());
            } else {
                Logger.info('Success: ' + operation + ' ' + result.getId());
            }
        }
        Logger.saveLog();
    }

    private static Integer generateKeyHash(Id accountId, String name, String loa, String status, String state) {
        String delimiter = '_';

        String combinedString =
            (accountId != null ? accountId : '') +
            delimiter +
            (name != null ? name : '') +
            delimiter +
            (loa != null ? loa : '') +
            delimiter +
            (state != null ? state : '') +
            delimiter +
            (status != null ? status : '');

        return combinedString.hashCode();
    }

    private static Integer generateLicenseMatchKey(
        Id accountId,
        String licenseName,
        String stateCode,
        String className
    ) {
        return generateKeyHash(accountId, licenseName, className, null, stateCode);
    }

    private static List<RI_AgentSyncLicense> resolveLicensesForState(RI_AgentSyncState agentSyncState) {
        if (agentSyncState.licenses != null && !agentSyncState.licenses.isEmpty()) {
            return agentSyncState.licenses;
        }
        if (agentSyncState.license != null) {
            return new List<RI_AgentSyncLicense>{ agentSyncState.license };
        }
        return new List<RI_AgentSyncLicense>();
    }

    private Set<Id> getAccountIdsFromSyncDtos() {
        Set<Id> accountIds = new Set<Id>();
        for (RI_AgentSyncRequest dto : agentSyncDtos) {
            accountIds.add(dto.accountId);
        }
        return accountIds;
    }
}
