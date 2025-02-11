@SuppressWarnings('PMD.CognitiveComplexity, PMD.AvoidDeeplyNestedIfStmts')
public without sharing class RI_AgentAcquisitionMapper {
	public static Account mapAgentAcquisitionForm(
		Account account,
		RI_IncomingInboundLeadRequest incomingInboundLeadRequest
	) {
		// Assuming incomingInboundLeadRequest contains an instance of RI_OpportunityDetail
		List<RI_OpportunityDetail> opportunities = incomingInboundLeadRequest.opportunities;

		if (opportunities != null && !opportunities.isEmpty()) {
			// Assuming we only care about the first opportunity
			RI_OpportunityDetail opportunityDetail = opportunities[0];
			RI_OpportunityDetail.AgentAcquisition agentAcquisition = opportunityDetail.agentAcquisition;

			if (agentAcquisition != null) {
				// Map fields from AgentAcquisition to Account
				account.National_Producer_Number__c = agentAcquisition.npmNumber;
				account.License_outside_your_resident_state__c = agentAcquisition.anyOtherLicense;
				account.VRNA__Social_Security_Number__c = agentAcquisition.ssn;
				account.Citizenship__c = agentAcquisition.citizenship;
				account.Country_If_Other__c = agentAcquisition.otherCitizenship;

				// Map Residence Address
				if (agentAcquisition.residenceAddress != null) {
					RI_Address residenceAddress = agentAcquisition.residenceAddress;
					account.Residence_Address__Street__s = residenceAddress.line1;
					account.Residence_Address__City__s = residenceAddress.city;
					account.Residence_Address__StateCode__s = residenceAddress.stateCode;
					account.Residence_Address__PostalCode__s = residenceAddress.zipCode;
					account.Residence_Address__CountryCode__s = residenceAddress.countryCode != null
						? residenceAddress.countryCode
						: 'US';
				}

				// Map Business Address
				if (agentAcquisition.businessAddress != null) {
					RI_Address businessAddress = agentAcquisition.businessAddress;
					account.Business_Address__Street__s = businessAddress.line1;
					account.Business_Address__City__s = businessAddress.city;
					account.Business_Address__StateCode__s = businessAddress.stateCode;
					account.Business_Address__PostalCode__s = businessAddress.zipCode;
					account.Business_Address__CountryCode__s = businessAddress.countryCode != null
						? businessAddress.countryCode
						: 'US';
				}

				// Map Mailing Address
				if (agentAcquisition.mailingAddress != null) {
					RI_Address mailingAddress = agentAcquisition.mailingAddress;
					account.Mailing_Address__Street__s = mailingAddress.line1;
					account.Mailing_Address__City__s = mailingAddress.city;
					account.Mailing_Address__StateCode__s = mailingAddress.stateCode;
					account.Mailing_Address__PostalCode__s = mailingAddress.zipCode;
					account.Mailing_Address__CountryCode__s = mailingAddress.countryCode != null
						? mailingAddress.countryCode
						: 'US';
					account.Mailing_County__c = mailingAddress.county;
				}
				// Map Contact Details
				account.VRNA__Cell_Phone__c = agentAcquisition.businessPhoneNumber;
				account.Home_Phone_Number__c = agentAcquisition.homePhoneNumber;
				account.Fax = agentAcquisition.faxNumber;
				account.Personal_Email_Id__c = agentAcquisition.personalEmailAddress;
				account.VRNA__Email__c = agentAcquisition.businessEmailAddress;
				account.VRNA__Gender__c = agentAcquisition.gender;
				account.VRNA__First_Name__c = agentAcquisition.firstName;
				account.VRNA__Last_Name__c = agentAcquisition.lastName;
				account.VRNA__Middle_Name__c = agentAcquisition.middleName;

				if (String.isNotBlank(agentAcquisition.dob)) {
					account.VRNA__Birthdate__c = RI_Utils.convertEpochStringToDateWithTimeReset(agentAcquisition.dob);
				}

				// Map Boolean Indicators
				account.Misdemeanor_conviction_or_charge_status__c = agentAcquisition.felonyIndicator != null &&
					agentAcquisition.misdemeanorIndicator
					? 'Yes'
					: 'No';
				account.Felony_conviction_deferral_or_charge__c = agentAcquisition.felonyIndicator != null
					? agentAcquisition.felonyIndicator ? 'Yes' : 'No'
					: null;
				account.Convicted_charged_with_military_offense__c = agentAcquisition.militaryOffenseIndicator != null
					? agentAcquisition.militaryOffenseIndicator ? 'Yes' : 'No'
					: null;
				account.Involved_in_administrative_proceeding__c = agentAcquisition.administrativeProceedingIndicator !=
					null
					? agentAcquisition.administrativeProceedingIndicator ? 'Yes' : 'No'
					: null;
				account.Judgment_bankruptcy_for_overdue_monies__c = agentAcquisition.bankruptcyIndicator != null
					? agentAcquisition.bankruptcyIndicator ? 'Yes' : 'No'
					: null;
				account.Notified_of_delinquent_tax_obligation__c = agentAcquisition.unpaidTaxesIndicator != null
					? agentAcquisition.unpaidTaxesIndicator ? 'Yes' : 'No'
					: null;
				account.Liable_in_lawsuit_or_proceeding_fraud__c = agentAcquisition.fraudIndicator != null
					? agentAcquisition.fraudIndicator ? 'Yes' : 'No'
					: null;
				account.Insurance_contract_ended_for_misconduct__c = agentAcquisition.relationshipTerminatedIndicator !=
					null
					? agentAcquisition.relationshipTerminatedIndicator ? 'Yes' : 'No'
					: null;

				// Map Work Experience (if any)
				if (agentAcquisition.workExperience != null && !agentAcquisition.workExperience.isEmpty()) {
					String workExperienceDetails = '';

					for (RI_OpportunityDetail.WorkExperience workExperience : agentAcquisition.workExperience) {
						workExperienceDetails =
							workExperienceDetails +
							'Total Years of Experience: ' +
							workExperience.totalYearsOfExperience +
							' Years\n' +
							(String.isNotBlank(workExperience.fromDate)
								? 'From: ' +
								  RI_Utils.convertEpochStringToDateWithTimeReset(workExperience.fromDate).format() +
								  '\n'
								: '') +
							(String.isNotBlank(workExperience.tillDate)
								? 'To: ' +
								  RI_Utils.convertEpochStringToDateWithTimeReset(workExperience.tillDate).format() +
								  '\n'
								: '') +
							'Employer\'s Name: ' +
							workExperience.employersName +
							'\n' +
							'Position: ' +
							workExperience.position +
							'\n';

						if (workExperience.employersAddress != null) {
							RI_Address employersAddress = workExperience.employersAddress;
							workExperienceDetails +=
								'Address: ' +
								employersAddress.line1 +
								', ' +
								employersAddress.city +
								', ' +
								(employersAddress.stateCode != null ? employersAddress.stateCode : '') +
								' ' +
								(employersAddress.countryCode != null ? employersAddress.countryCode : 'US') +
								'\n';
						}

						workExperienceDetails += '\n\n';
					}
					account.Work_Experience__c = workExperienceDetails;
				}
			}
		}

		update account;
		return account;
	}
}
