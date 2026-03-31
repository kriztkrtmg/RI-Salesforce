# VRNA-9784: Add Commercial Account in Quick Create Flow
**🎯 CURSOR AI EXECUTABLE PRD**

## STORY CONTEXT
- **Epic**: VRNA-9460
- **Priority**: High
- **Status**: Ready for Dev
- **Design**: https://www.figma.com/design/mCh8lX4EPZsKVEt8loalVV/Salesforce-New?node-id=6029-98466
- **Related**: VRNA-9780 (Personal Account)

## OBJECTIVE
Build modal to create Commercial Accounts with primary contact in Quick Create flow.

---

## 🤖 CURSOR INSTRUCTIONS

### STEP 1: CREATE APEX CONTROLLER

**File**: `force-app/main/default/classes/CommercialAccountCreationController.cls`

**Cursor Prompt**:
```
Create CommercialAccountCreationController with:

1. Inner Class: CommercialAccountRequest
   @AuraEnabled properties:
   - Business: businessName (required), dbaName, businessType, industry, fein, yearEstablished, numberOfEmployees, annualRevenue, website, description
   - Address: billingStreet, billingCity, billingState, billingPostalCode, billingCountry (default 'USA')
   - Contact: contactFirstName (required), contactLastName (required), contactTitle, contactEmail, contactPhone, contactMobilePhone
   - Management: accountManagerId

2. Inner Class: CommercialAccountResult
   @AuraEnabled: Boolean success, Id accountId, Id contactId, String message, List<Account> duplicates

3. Method: createCommercialAccount(CommercialAccountRequest request)
   @AuraEnabled
   Implementation:
   a) validateRequest(request) - check required fields
   b) findPotentialDuplicates(request) - check for duplicates by name, FEIN, phone
   c) Use Database.setSavepoint()
   d) Create Commercial Account:
      - Name = businessName
      - DBA_Name__c, Type (businessType), Industry, FEIN__c
      - Year_Established__c, NumberOfEmployees, AnnualRevenue
      - BillingStreet/City/State/PostalCode/Country
      - Phone = contactPhone, Website
      - RecordTypeId = Commercial
      - OwnerId = accountManagerId or current user
   e) Insert account
   f) Create Primary Contact:
      - AccountId = created account
      - FirstName, LastName, Title, Email, Phone, MobilePhone
      - IsPrimary__c = true
      - MailingAddress = BillingAddress
   g) Insert contact
   h) createAccountCreationActivity(accountId)
   i) Return CommercialAccountResult with success=true, accountId, contactId
   Error handling: try-catch, rollback on error

4. Private Methods:
   - validateRequest: Check businessName, contactFirstName, contactLastName, contactEmail OR contactPhone, FEIN format (XX-XXXXXXX)
   - findPotentialDuplicates: Query WHERE Name = businessName OR FEIN__c = fein OR Phone = contactPhone
   - getCommercialRecordTypeId: Return Commercial record type ID
   - isValidEmail, isValidFEIN: Regex validation
   - createAccountCreationActivity: Create Task

5. @AuraEnabled(cacheable=true) Methods:
   - getBusinessTypeOptions(): Return picklist values for Account.Type
   - getIndustryOptions(): Return picklist values for Account.Industry

6. Helper Class: PicklistOption
   @AuraEnabled: String label, String value

7. Security: with sharing

Generate complete controller with all validations.
```

---

### STEP 2: CREATE TEST CLASS

**File**: `CommercialAccountCreationControllerTest.cls`

**Cursor Prompt**:
```
Create test class with:

1. testCreateCommercialAccount_Success
   - Create valid request (Acme Corp, LLC, Technology, Jane Doe contact)
   - Assert success=true, accountId and contactId not null
   - Query Account: verify Name, FEIN__c
   - Query Contact: verify FirstName, IsPrimary__c=true

2. testCreateCommercialAccount_DuplicateByName
   - Create existing account with same name
   - Create request with same business name
   - Assert success=false, duplicates not empty

3. testCreateCommercialAccount_DuplicateByFEIN
   - Create existing account with FEIN
   - Create request with same FEIN
   - Assert duplicate detected

4. testValidation_MissingBusinessName
   - Request with empty businessName
   - Expect AuraHandledException

5. testValidation_MissingContactInfo
   - Request with no contactEmail AND no contactPhone
   - Expect exception

6. testValidation_InvalidFEIN
   - Request with invalid FEIN format
   - Expect exception

7. testGetPicklistOptions
   - Test getBusinessTypeOptions()
   - Test getIndustryOptions()
   - Assert returns list of options

Target 90%+ coverage.
```

---

### STEP 3: CREATE LWC COMPONENT

**File**: `force-app/main/default/lwc/commercialAccountCreate/commercialAccountCreate.js`

**Cursor Prompt**:
```
Create commercialAccountCreate LWC with:

1. Imports:
   - LightningElement, api, track, wire
   - createCommercialAccount, getBusinessTypeOptions, getIndustryOptions from Apex
   - ShowToastEvent

2. Properties:
   - @api showModal = false
   - @track formData = { businessName, dbaName, businessType, industry, fein, yearEstablished, numberOfEmployees, annualRevenue, billingStreet/City/State/PostalCode/Country, contactFirstName/LastName/Title/Email/Phone/MobilePhone, accountManagerId, website, description }
   - @track duplicateWarning = false
   - @track duplicateAccounts = []
   - @track isLoading = false
   - businessTypeOptions = []
   - industryOptions = []
   - stateOptions = [all US states]

3. Wire Adapters:
   - @wire(getBusinessTypeOptions) wiredBusinessTypes
   - @wire(getIndustryOptions) wiredIndustries

4. Methods:
   - handleFieldChange(event): Update formData
   - handleFEINChange(event): Format as XX-XXXXXXX
   - handleAccountManagerChange(event): Update accountManagerId
   - handleSave(): Validate, call createCommercialAccount, handle response/duplicates
   - handleSelectDuplicate(event): Select duplicate and close
   - handleForceSave(): Override duplicate warning
   - validateForm(): Check all fields
   - handleCancel(): Reset and close
   - resetForm(): Clear all data
   - dispatchAccountCreated(accountId, contactId)
   - showSuccessToast(), showErrorToast()

Generate complete JS file.
```

---

**File**: `commercialAccountCreate.html`

**Cursor Prompt**:
```
Create HTML template with:

1. Modal (slds-modal slds-modal_large):
   - Header: "Create Commercial Account"
   - Close button

2. Body:
   - Duplicate Warning (if duplicateWarning=true)
   
   - lightning-tabset:
     Tab 1: Business Information
       - businessName (required), dbaName
       - businessType combobox, industry combobox
       - fein (pattern XX-XXXXXXX), yearEstablished (number)
       - numberOfEmployees, annualRevenue (currency)
       - website (url)
     
     Tab 2: Business Address
       - billingStreet (textarea, required)
       - billingCity (required), billingState combobox (required), billingPostalCode (required)
     
     Tab 3: Primary Contact
       - contactFirstName (required), contactLastName (required)
       - contactTitle, contactEmail (email)
       - contactPhone (tel), contactMobilePhone (tel)
       - Account Manager (lightning-record-picker, object="User")

3. Footer:
   - Cancel button, Create Account button (disabled when isLoading)

Use slds-grid for two-column layouts.
```

---

**File**: `commercialAccountCreate.css` & `commercialAccountCreate.js-meta.xml`

**Cursor Prompt**:
```
Create minimal CSS and metadata file (API 59.0, isExposed=true).
```

---

### STEP 4: INTEGRATION

**Cursor Prompt**:
```
Update quickCreateFlow to add commercialAccountCreate integration:
- Add showCommercialAccountModal property
- Add handleAddCommercialAccount, handleCommercialAccountCreated, handleCommercialAccountCancel methods
- Include component in template
```

---

## VALIDATION CHECKLIST
- [ ] Commercial record type exists
- [ ] Account and Contact created in single transaction
- [ ] Contact marked as Primary (IsPrimary__c = true)
- [ ] FEIN formatting works (XX-XXXXXXX)
- [ ] Duplicate detection works (name, FEIN, phone)
- [ ] Tabbed interface navigates correctly
- [ ] All validations trigger
- [ ] 90%+ test coverage

## FILES TO CREATE
1. CommercialAccountCreationController.cls + test
2. commercialAccountCreate LWC (js/html/css/meta)
3. Update quickCreateFlow

## DEPLOYMENT
```bash
sfdx force:source:deploy -p force-app/main/default/classes/CommercialAccountCreationController.cls -u [sandbox]
sfdx force:apex:test:run -n CommercialAccountCreationControllerTest -r human -u [sandbox]
sfdx force:source:deploy -p force-app/main/default/lwc/commercialAccountCreate -u [sandbox]
```

**END OF CURSOR-READY PRD**
