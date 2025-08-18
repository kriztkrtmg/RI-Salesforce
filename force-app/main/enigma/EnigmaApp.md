# Credential Management System - Technical Design Document

## Overview
This document outlines the design for managing agent carrier credentials with state and product combinations in the Enigma system. The design ensures data integrity, user-friendly operations, and efficient backend processing.

## Data Model

### Core Principle
- **One record per (Agent, Carrier, State, Product) combination**
- Each credential record is atomic and unique
- Soft delete approach for data preservation
- has one record as default for all products and all states.

### Record Structure
```apex
Agent_Carrier_Credential__c {
    Agent__c,           // Agent ID
    Carrier_Code__c,    // Carrier identifier
    Name_Of_Carrier__c, // Carrier Name
    State__c,           // Single state (e.g., "CA")
    Policy_Type__c,     // Single product (e.g., "Auto")
    Username__c,        // Login username
    Password__c,        // Encrypted password
    Sub_Code__c,        // Subcode if applicable
    Is_Deleted__c       // Soft delete flag
    Is_Default          // signify Default
}
```

## Operations

### 1. Save Operation
**Purpose:** Create new credential for selected state/product combination

**Process:**
1. For no state, product save it as default credential.
2. For a (state, product) combination in user selection:
   - Check if existing active record exists
   - If exists: Soft delete the existing record
   - Create new record with provided credentials

**Example:**
```
User Input: State NY, Product Auto, Username: "user1"
Creates: 1 record
- (NY, Auto, user1)
```

### 2. Get Operation
**Purpose:** Retrieve and display credentials in consolidated view

**Process:**
1. Query all active records for agent/carrier

**Example Output:**
```
-- Default--
Username: user1@domain.com
States: Default
Products: Default
Actions: Edit | Delete
--State Specific--
Username: user1@domain.com
States: CA
Products: Auto
Actions: Edit | Delete
```

### 3. Edit Operation
**Purpose:** Modify existing credentials with state/product changes

**Process:**
1. **State/Product Removal:**
   - Soft delete records for removed combinations
2. **State/Product Addition:**
   - Create new records for new combinations
3. **Credential Changes:**
   - Update username/password/subcode for affected records

**Example:**
```
Original: (CA, Auto), (NY, Auto), (CA, Home)
User removes: NY from Auto
User adds: TX to Auto
Result: (CA, Auto), (TX, Auto), (CA, Home)
```

### 4. Delete Operation
**Purpose:** Remove credentials for selected state/product combination

**Process:**
1. Soft delete particular record

## Edge Cases & Validation

### Input Validation
- **Required Fields:** Agent, Carrier, State, Product, Username, Password
- **State Format:** Valid state codes (CA, NY, TX, etc.)
- **Product Format:** Valid product types (Auto, Home, etc.)
- **No Duplicates:** Prevent duplicate (Agent, Carrier, State, Product) combinations

### Business Rules
- **Uniqueness:** Only one active credential per (Agent, Carrier, State, Product)
- **Soft Delete:** Preserve history, enable recovery if needed

## API Methods

### Service Interface
```apex
public interface RI_EnigmaService {
    // Save new credentials for multiple state/product combinations
    void saveCredentials(RI_EnigmaCredentialPayload payload);
    
    // Get consolidated list of credentials
    List<RI_EnigmaCredentialSummary> getCredentials(Id agentId, String carrierCode);
    
    // Edit existing credentials
    void editCredentials(RI_EnigmaCredentialPayload payload);
    
    // Delete credentials for selected combinations
    void deleteCredentials(Id agentId, String carrierCode, List<String> states, List<String> products);
}
```

### Data Transfer Objects
```apex
public class RI_EnigmaCredentialPayload {
    public String agentId;
    public String carrierName;
    public String carrierCode;
    public String state;
    public String policyType;
    public String username;
    public String password;
    public String subcode;
    public String recordId;
}
```

## UI/UX Flow

### Add New Credentials
1. User selects carrier
2. User enters username, password. [All option will be selected for product and State will be disable if there are no records in Agent_Carrier_Credential__c]
3. User will be able to select State and Product Now
4. System creates Default and State and Product specific record.
5. Table refreshes

### Edit Credentials
1. User clicks "Edit" on unique row
2. Form populates with current values
3. User modifies state, product, or credentials
4. System handles additions/removals appropriately
5. Table refreshes with updated view

### Delete Credentials
1. User selects credentials to delete
2. System soft deletes all related records
3. Table refreshes with remaining credentials

## Benefits

### For Developers
- **Simple Data Model:** One record per combination eliminates complexity
- **Atomic Operations:** Each operation is clear and predictable
- **Efficient Queries:** Direct lookups without complex joins
- **Easy Testing:** Clear test scenarios for each operation

### For Users
- **Intuitive Interface:** Default and unique state and product credential.
- **Safe Operations:** Soft delete prevents accidental data loss

### For System
- **Data Integrity:** No duplicate or conflicting records
- **Performance:** Efficient bulk operations
- **Audit Trail:** Soft delete preserves history


1. Default column to add in carrier credentials login management.
    1. use this for the 1st time
    2. use state when state is in applicable
    3. otherwise use default if no applicable state or product is available.
2. 1st show ALL ⁠in Product and default username and password
3. after one record then show all product and states create record
4. allState checkbox
5. allProduct checkbox

Add All choice option from the frontend.


Credentials

- default - > for all states and products
- selected state/ product -> unique credential

- if adding same (state/product) give error.
- create new API for this.



- if delete default, give Error.

- if delete selected, delete only that credential.

- if edit default, edit only that credential, also warn that this will is a default one.


- if edit selected, edit only that credential.
- soft delete older Id and save new one.


- When there is at least one remove the ALL.
- otherwise keep ALL.
- save garrna vhanda akk choti validate if state/product combo is already available.
- Login Set make an API.
- 1st Add Default login, remove the Select LOB also.

quoting login cred update after saved.
maybe call the carrier API?

delete garrda record uddxa from the list which I don't want to.

highlight during edit.
