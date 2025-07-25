# Credential Management System - Technical Design Document

## Overview
This document outlines the design for managing agent carrier credentials with state and product combinations in the Enigma system. The design ensures data integrity, user-friendly operations, and efficient backend processing.

## Data Model

### Core Principle
- **One record per (Agent, Carrier, State, Product) combination**
- Each credential record is atomic and unique
- Soft delete approach for data preservation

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
}
```

## Operations

### 1. Save Operation
**Purpose:** Create new credentials for selected state/product combinations

**Process:**
1. For each (state, product) combination in user selection:
   - Check if existing active record exists
   - If exists: Soft delete the existing record
   - Create new record with provided credentials
2. Use bulk DML for efficiency

**Example:**
```
User Input: States [CA, NY], Products [Auto, Home], Username: "user1"
Creates: 4 records
- (CA, Auto, user1)
- (CA, Home, user1) 
- (NY, Auto, user1)
- (NY, Home, user1)
```

### 2. Get Operation
**Purpose:** Retrieve and display credentials in consolidated view

**Process:**
1. Query all active records for agent/carrier
2. Group by (Username, Password, SubCode)
3. Consolidate states and products for each group
4. Return summarized list

**Example Output:**
```
Username: user1@domain.com
States: CA, NY, TX
Products: Auto, Home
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
**Purpose:** Remove credentials for selected state/product combinations

**Process:**
1. Soft delete all records matching selected combinations
2. Bulk operation for efficiency

## Edge Cases & Validation

### Input Validation
- **Required Fields:** Agent, Carrier, State, Product, Username, Password
- **State Format:** Valid state codes (CA, NY, TX, etc.)
- **Product Format:** Valid product types (Auto, Home, etc.)
- **No Duplicates:** Prevent duplicate (Agent, Carrier, State, Product) combinations

### Business Rules
- **Uniqueness:** Only one active credential per (Agent, Carrier, State, Product)
- **Soft Delete:** Preserve history, enable recovery if needed
- **Bulk Operations:** Support multiple state/product combinations in single operation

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
    public List<String> states;
    public List<String> policyTypes;
    public String username;
    public String password;
    public String subcode;
    public List<String> recordIds;
}
```

## UI/UX Flow

### Add New Credentials
1. User selects carrier
2. User selects multiple states and products
3. User enters username, password, subcode
4. System creates records for all combinations
5. Table refreshes with consolidated view

### Edit Credentials
1. User clicks "Edit" on summary row
2. Form populates with current values
3. User modifies states, products, or credentials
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
- **Intuitive Interface:** Bulk operations for multiple states/products
- **Clear Feedback:** Consolidated view shows what's covered
- **Flexible Editing:** Add/remove states/products as needed
- **Safe Operations:** Soft delete prevents accidental data loss

### For System
- **Data Integrity:** No duplicate or conflicting records
- **Performance:** Efficient bulk operations
- **Scalability:** Handles large numbers of state/product combinations
- **Audit Trail:** Soft delete preserves history

## Implementation Notes

### Database Considerations
- Add indexes on (Agent__c, Carrier_Code__c, State__c, Policy_Type__c)
- Consider field-level security for sensitive data
- Implement proper encryption for password fields

### Testing Strategy
- Unit tests for each operation
- Integration tests for bulk operations
- Edge case testing for state/product combinations
- Performance testing for large datasets

### Migration Considerations
- Plan for existing data migration if needed
- Consider data cleanup for any existing duplicates
- Validate business rules with stakeholders

## Why This Design Works & How It Removes Complexity

### Simplicity and Predictability
- **Atomic Records:** By enforcing one record per (Agent, Carrier, State, Product) combination, every credential is atomic and unambiguous. There is never a need to merge, split, or patch records based on overlapping states or products.
- **No Overlaps or Duplicates:** The uniqueness constraint ensures that each combination is represented only once, eliminating the risk of partial overlaps, duplicate credentials, or ambiguous matches.
- **Clear Operations:** All CRUD operations (create, read, update, delete) are straightforward and operate on well-defined, non-overlapping records.

### User Experience
- **Bulk Actions, Simple Data:** Users can select multiple states and products in the UI, but the backend transparently expands these into individual records. This allows for efficient bulk management without introducing backend complexity.
- **Consolidated View:** The system groups credentials by username/password/subcode for display, providing a clear, summarized view while maintaining atomicity in storage.
- **Intuitive Editing:** Editing, adding, or removing states/products is always a matter of creating or soft-deleting specific records, with no risk of unintended side effects on other combinations.

### Developer and System Benefits
- **No Complex Logic:** There is no need for backend logic to handle partial overlaps, merging, or splitting of state/product lists. Each operation is a simple insert, update, or soft delete.
- **Efficient Queries:** Direct lookups and bulk operations are possible without complex joins or filtering logic.
- **Easy Testing and Maintenance:** The atomic model makes it easy to write unit and integration tests, and to reason about the effects of any operation.
- **Auditability:** Soft deletes preserve history and support audit requirements without complicating active data management.

### Comparison to Alternative Approaches
- **Previous/Alternative Models:** Allowing multiple states/products per record or permitting overlapping combinations introduces ambiguity, requires complex patching/merging logic, and makes both UI and backend code harder to maintain and test.
- **This Model:** Eliminates all such ambiguity and complexity, providing a robust, scalable, and maintainable solution that is easy for both users and developers to understand and operate.

---

**In summary, this design works because it enforces atomicity, clarity, and predictability at every level, while still supporting efficient bulk operations and a user-friendly interface.**