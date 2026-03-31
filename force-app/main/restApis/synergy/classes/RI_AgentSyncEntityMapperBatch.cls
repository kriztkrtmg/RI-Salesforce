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
        Map<Id, NIPR_Carrier_Appointment__c> niprCarrierAppointmentsToUpdate = new Map<Id, NIPR_Carrier_Appointment__c>();
        List<NIPR_Carrier_Appointment__c> niprCarrierAppointmentsToInsert = new List<NIPR_Carrier_Appointment__c>();
        List<Account> accountsToUpdate = new List<Account>();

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
        List<NIPR_Carrier_Appointment__c> niprCarrierAppointments = [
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
                Termination_Reason__c
            FROM NIPR_Carrier_Appointment__c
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

        for (RI_AgentSyncRequest agentSyncDto : agentSyncDtos) {
            Map<Id, NIPR_License__c> accountVsNiprLicenseMap = new Map<Id, NIPR_License__c>();
            Map<Id, NIPR_Carrier_Appointment__c> accountVsNiprCarrierAppointmentMap = new Map<Id, NIPR_Carrier_Appointment__c>();
            Map<Id, NIPR_Line_of_Authority__c> accountVsNiprLOAMap = new Map<Id, NIPR_Line_of_Authority__c>();

            Map<Integer, NIPR_License__c> niprStateVsLicenseMap = new Map<Integer, NIPR_License__c>();
            Map<Integer, NIPR_Carrier_Appointment__c> niprStateVsCarrierAppointmentMap = new Map<Integer, NIPR_Carrier_Appointment__c>();
            Map<Integer, NIPR_Line_of_Authority__c> niprLineOfAuthoritiesMap = new Map<Integer, NIPR_Line_of_Authority__c>();

            setNIPRContactDetail(
                agentSyncDto.addressDetail,
                agentSyncDto.contactDetail,
                accountMap.get(agentSyncDto.accountId),
                accountsToUpdate
            );

            for (NIPR_License__c niprLicense : niprLicenses) {
                accountVsNiprLicenseMap.put(niprLicense.Employee_Account__c, niprLicense);
                Integer key = generateKeyHash(
                    niprLicense.Employee_Account__c,
                    null,
                    null,
                    null,
                    niprLicense.State_Code__c
                );
                niprStateVsLicenseMap.put(key, niprLicense);
            }
            for (NIPR_Carrier_Appointment__c niprCarrierAppointment : niprCarrierAppointments) {
                accountVsNiprCarrierAppointmentMap.put(
                    niprCarrierAppointment.Employee_Account__c,
                    niprCarrierAppointment
                );
                Integer key = generateKeyHash(
                    niprCarrierAppointment.Employee_Account__c,
                    niprCarrierAppointment.Name,
                    niprCarrierAppointment.Line_of_Authority__c,
                    niprCarrierAppointment.Status__c,
                    niprCarrierAppointment.State_Code__c
                );
                niprStateVsCarrierAppointmentMap.put(key, niprCarrierAppointment);
            }
            for (NIPR_Line_of_Authority__c niprLineOfAuthority : niprLineOfAuthorities) {
                accountVsNiprLOAMap.put(niprLineOfAuthority.Employee_Account__c, niprLineOfAuthority);
                Integer key = generateKeyHash(
                    niprLineOfAuthority.Employee_Account__c,
                    niprLineOfAuthority.Name,
                    null,
                    null,
                    niprLineOfAuthority.State_Code__c
                );
                niprLineOfAuthoritiesMap.put(key, niprLineOfAuthority);
            }

            for (RI_AgentSyncState agentSyncState : agentSyncDto.states) {
                Integer accountLicensekey = generateKeyHash(
                    agentSyncDto.accountId,
                    null,
                    null,
                    null,
                    agentSyncState.stateCode
                );
                if (niprStateVsLicenseMap.containsKey(accountLicensekey)) {
                    NIPR_License__c license = niprStateVsLicenseMap.get(accountLicensekey);
                    setLicenseDetails(license, agentSyncState.license);
                    niprLicensesToUpdate.put(license.Id, license);
                } else {
                    NIPR_License__c license = new NIPR_License__c();
                    setLicenseDetails(license, agentSyncState.license);
                    license.Employee_Account__c = agentSyncDto.accountId;
                    license.OwnerId = accountMap.get(agentSyncDto.accountId).OwnerId;
                    license.State_Code__c = agentSyncState.stateCode;
                    niprLicensesToInsert.add(license);
                }

                for (RI_AgentSyncLineOfAuthority agentSyncLineOfAuthority : agentSyncState.license.lineOfAuthorities) {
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
                        niprLineOfAuthorityToUpdate.put(loa.Id, loa);
                    } else {
                        NIPR_Line_of_Authority__c loa = new NIPR_Line_of_Authority__c();
                        setLineOfAuthorityDetails(loa, agentSyncLineOfAuthority);
                        loa.Employee_Account__c = agentSyncDto.accountId;
                        loa.OwnerId = accountMap.get(agentSyncDto.accountId).OwnerId;
                        loa.State_Code__c = agentSyncLineOfAuthority.stateCode;

                        if (agentSyncLineOfAuthority.name != null && agentSyncLineOfAuthority.name != '') {
                            loa.Name = agentSyncLineOfAuthority.name;
                        }

                        niprLineOfAuthorityToInsert.add(loa);
                    }
                }

                for (RI_AgentSyncCarrierAppointment agentSyncCarrierAppointment : agentSyncState.carrierAppointments) {
                    Integer key = generateKeyHash(
                        agentSyncDto.accountId,
                        agentSyncCarrierAppointment.name,
                        agentSyncCarrierAppointment.lineOfAuthority,
                        agentSyncCarrierAppointment.status,
                        agentSyncCarrierAppointment.stateCode
                    );

                    if (niprStateVsCarrierAppointmentMap.containsKey(key)) {
                        NIPR_Carrier_Appointment__c carrierAppointment = niprStateVsCarrierAppointmentMap.get(key);
                        setCarrierAppoinmentDetails(carrierAppointment, agentSyncCarrierAppointment);
                        niprCarrierAppointmentsToUpdate.put(carrierAppointment.Id, carrierAppointment);
                    } else {
                        NIPR_Carrier_Appointment__c carrierAppointment = new NIPR_Carrier_Appointment__c();
                        setCarrierAppoinmentDetails(carrierAppointment, agentSyncCarrierAppointment);
                        carrierAppointment.Employee_Account__c = agentSyncDto.accountId;
                        carrierAppointment.OwnerId = accountMap.get(agentSyncDto.accountId).OwnerId;

                        carrierAppointment.State_Code__c = agentSyncCarrierAppointment.stateCode;

                        if (agentSyncCarrierAppointment.name != null && agentSyncCarrierAppointment.name != '') {
                            carrierAppointment.Name = agentSyncCarrierAppointment.name;
                        }

                        niprCarrierAppointmentsToInsert.add(carrierAppointment);
                    }
                }
            }
        }

        if (!accountsToUpdate.isEmpty()) {
            Database.SaveResult[] updateResults = Database.update(accountsToUpdate, false);
            handleInsertUpdateErrors(updateResults, 'Account Update');
        }
        if (!niprLicensesToInsert.isEmpty()) {
            Database.SaveResult[] insertResults = Database.insert(niprLicensesToInsert, false);
            handleInsertUpdateErrors(insertResults, 'License Insert');
        }
        if (!niprLicensesToUpdate.isEmpty()) {
            Database.SaveResult[] updateResults = Database.update(
                new List<NIPR_License__c>(niprLicensesToUpdate.values()),
                false
            );
            handleInsertUpdateErrors(updateResults, 'License Update');
        }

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

        Logger.saveLog();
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
        List<Account> accountsToUpdate
    ) {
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

        accountsToUpdate.add(account);
    }

    private static void handleInsertUpdateErrors(Database.SaveResult[] results, String operation) {
        for (Database.SaveResult result : results) {
            if (!result.isSuccess()) {
                Logger.error('Error during: ' + operation + ' ' + result.getErrors());
            } else {
                Logger.info('Success: ' + operation + ' ' + result.getId());
            }
        }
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

    private Set<Id> getAccountIdsFromSyncDtos() {
        Set<Id> accountIds = new Set<Id>();
        for (RI_AgentSyncRequest dto : agentSyncDtos) {
            accountIds.add(dto.accountId);
        }
        return accountIds;
    }
}
